import Foundation
import AuthenticationServices
import Observation
import SwiftUI

// MARK: - Auth Models

public struct TMDBUser: Codable, Identifiable {
    public let id: Int
    public let name: String
    public let username: String
    public let avatar: Avatar
    
    public struct Avatar: Codable {
        public let tmdb: TMDBAvatarPath
    }
    
    public struct TMDBAvatarPath: Codable {
        public let avatarPath: String?
        
        enum CodingKeys: String, CodingKey {
            case avatarPath = "avatar_path"
        }
    }
    
    public var avatarUrl: URL? {
        TMDBConfig.imageURL(path: avatar.tmdb.avatarPath, size: .w185)
    }
}

// MARK: - Auth Manager

@MainActor
@Observable
public final class AuthManager: NSObject {
    public static let shared = AuthManager()
    
    public var isAuthenticated: Bool = false
    public var currentUser: TMDBUser?
    public var errorMessage: String?
    public var hasV4WriteAccess: Bool = false

    @ObservationIgnored private let keychain = KeychainHelper()
    @ObservationIgnored private let sessionKey = "tmdb_session_id"
    @ObservationIgnored private let v4AccessTokenKey = "tmdb_v4_access_token"
    @ObservationIgnored private let v4AccountIdKey = "tmdb_v4_account_id"
    @ObservationIgnored private let redirectScheme = "recast"
    /// Profile cached so account features (ids, lists) work when launching offline
    @ObservationIgnored private let cachedUserKey = "tmdb_current_user"
    /// Retained while the web sign-in sheet is on screen
    @ObservationIgnored private var webAuthSession: ASWebAuthenticationSession?

    /// Returns the authorized v4 access token (with write permissions) if available
    public var authorizedV4AccessToken: String? {
        keychain.read(service: v4AccessTokenKey, account: "tmdb")
    }

    /// Returns the v4 account ID (different from v3 user ID)
    public var v4AccountId: String? {
        keychain.read(service: v4AccountIdKey, account: "tmdb")
    }
    
    public var sessionId: String? {
        keychain.read(service: sessionKey, account: "tmdb")
    }
    
    override private init() {
        super.init()
        checkLoginStatus()
    }
    
    private func checkLoginStatus() {
        if let sessionId = keychain.read(service: sessionKey, account: "tmdb"), !sessionId.isEmpty {
            isAuthenticated = true
            if let data = UserDefaults.standard.data(forKey: cachedUserKey) {
                currentUser = try? JSONDecoder().decode(TMDBUser.self, from: data)
            }
            Task {
                await fetchUserDetails()
            }
        } else {
            isAuthenticated = false
            currentUser = nil
        }

        // Check for v4 write access (need both token AND account ID)
        let v4Token = keychain.read(service: v4AccessTokenKey, account: "tmdb")
        let v4AccountId = keychain.read(service: v4AccountIdKey, account: "tmdb")
        hasV4WriteAccess = !(v4Token?.isEmpty ?? true) && !(v4AccountId?.isEmpty ?? true)
    }
    
    // MARK: - Authentication Flow
    
    /// Signs in. With a read access token, one TMDB approval page grants both the account
    /// session (favorites, watchlist, ratings) and list access; without one, it's the
    /// classic sign-in and lists can be authorized later.
    public func login() {
        Task {
            do {
                if TMDBConfig.v4AccessToken.isEmpty {
                    try await signInWithoutListAccess()
                } else {
                    do {
                        try await signInWithListAccess()
                    } catch AuthError.v4Unavailable {
                        // A mistyped or revoked read token: fall back to the classic sign-in
                        try await signInWithoutListAccess()
                    }
                }
                isAuthenticated = true
                await fetchUserDetails()
            } catch {
                Log.auth.error("Login error: \(error.localizedDescription)")
                if !Self.isUserCancellation(error) {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    /// v3 sign-in: request token, TMDB approval page, session.
    private func signInWithoutListAccess() async throws {
        let requestToken = try await createRequestToken()
        let authURL = URL(string: "https://www.themoviedb.org/authenticate/\(requestToken)?redirect_to=\(redirectScheme)://auth")!
        let callbackURL = try await authenticate(url: authURL, callbackURLScheme: redirectScheme)
        guard callbackURL.absoluteString.starts(with: "\(redirectScheme)://auth") else {
            throw AuthError.invalidCallback
        }
        let sessionId = try await createSessionId(requestToken: requestToken)
        keychain.save(sessionId, service: sessionKey, account: "tmdb")
    }

    /// v4 sign-in: one approval page gives a list-access token, which TMDB converts into a
    /// v3 session for everything else.
    private func signInWithListAccess() async throws {
        let requestToken: String
        do {
            requestToken = try await createV4RequestToken()
        } catch {
            throw AuthError.v4Unavailable
        }
        let authURL = URL(string: "https://www.themoviedb.org/auth/access?request_token=\(requestToken)")!
        let callbackURL = try await authenticate(url: authURL, callbackURLScheme: redirectScheme)
        guard callbackURL.absoluteString.starts(with: "\(redirectScheme)://") else {
            throw AuthError.invalidCallback
        }
        let (accessToken, accountId) = try await createV4AccessToken(requestToken: requestToken)
        guard let accountId, !accountId.isEmpty else {
            throw AuthError.apiError("TMDB did not return an account ID")
        }
        let sessionId = try await convertToSession(accessToken: accessToken)
        keychain.save(accessToken, service: v4AccessTokenKey, account: "tmdb")
        keychain.save(accountId, service: v4AccountIdKey, account: "tmdb")
        keychain.save(sessionId, service: sessionKey, account: "tmdb")
        hasV4WriteAccess = true
    }

    nonisolated static let convertSessionPath = "/authentication/session/convert/4"

    /// Turns a v4 access token into a v3 session id.
    private func convertToSession(accessToken: String) async throws -> String {
        let (data, response) = try await send(path: Self.convertSessionPath, method: "POST",
                                              json: ["access_token": accessToken])
        guard (200...299).contains(response.statusCode) else {
            throw AuthError.apiError(apiErrorMessage(data, status: response.statusCode))
        }
        let sessionResponse = try JSONDecoder().decode(SessionIdResponse.self, from: data)
        guard let sessionId = sessionResponse.sessionId else {
            throw AuthError.apiError("Failed to create a session")
        }
        return sessionId
    }

    public func logout() {
        let sessionId = self.sessionId
        let v4Token = authorizedV4AccessToken
        keychain.delete(service: sessionKey, account: "tmdb")
        keychain.delete(service: v4AccessTokenKey, account: "tmdb")
        keychain.delete(service: v4AccountIdKey, account: "tmdb")
        isAuthenticated = false
        hasV4WriteAccess = false
        currentUser = nil
        UserDefaults.standard.removeObject(forKey: cachedUserKey)
        Task {
            // Clear local data first; the revoke can take a while (or fail) when offline
            await TMDBService.shared.invalidateUserCache()
            await revokeOnServer(sessionId: sessionId, v4Token: v4Token)
        }
    }

    /// Clears only v4 credentials (called when v4 token expires)
    public func clearV4Credentials() {
        keychain.delete(service: v4AccessTokenKey, account: "tmdb")
        keychain.delete(service: v4AccountIdKey, account: "tmdb")
        hasV4WriteAccess = false
    }

    // MARK: - v4 Authorization Flow (for write access to lists)

    /// Authorizes v4 access token with write permissions for custom lists
    public func authorizeV4WriteAccess() {
        Task {
            do {
                // Step 1: Create v4 Request Token
                let requestToken = try await createV4RequestToken()

                // Step 2: Have user approve at TMDB
                let authURL = URL(string: "https://www.themoviedb.org/auth/access?request_token=\(requestToken)")!

                let callbackURL = try await authenticate(url: authURL, callbackURLScheme: redirectScheme)

                // Verify callback
                guard callbackURL.absoluteString.starts(with: "\(redirectScheme)://") else {
                    throw AuthError.invalidCallback
                }

                // Step 3: Exchange for v4 Access Token with write permissions
                let (accessToken, accountId) = try await createV4AccessToken(requestToken: requestToken)

                // Step 4: Save to Keychain
                guard let accountId, !accountId.isEmpty else {
                    throw AuthError.apiError("TMDB did not return an account ID")
                }
                keychain.save(accessToken, service: v4AccessTokenKey, account: "tmdb")
                keychain.save(accountId, service: v4AccountIdKey, account: "tmdb")

                hasV4WriteAccess = true

            } catch {
                Log.auth.error("v4 Authorization error: \(error.localizedDescription)")
                if !Self.isUserCancellation(error) {
                    errorMessage = "Failed to authorize list access: \(error.localizedDescription)"
                }
            }
        }
    }

    private func createV4RequestToken() async throws -> String {
        guard !TMDBConfig.v4AccessToken.isEmpty else {
            throw AuthError.apiError("Enter your TMDB access token (v4) under API Configuration in Account first")
        }

        let (data, response) = try await send(path: "/4/auth/request_token", method: "POST",
                                              json: ["redirect_to": "\(redirectScheme)://v4auth"])
        guard (200...299).contains(response.statusCode) else {
            Log.auth.error("v4 request token failed: HTTP \(response.statusCode)")
            throw AuthError.apiError("Failed to create v4 request token")
        }

        let tokenResponse = try JSONDecoder().decode(V4RequestTokenResponse.self, from: data)
        guard tokenResponse.success, let token = tokenResponse.requestToken else {
            throw AuthError.apiError("Failed to create v4 request token")
        }
        return token
    }

    private func createV4AccessToken(requestToken: String) async throws -> (accessToken: String, accountId: String?) {
        let (data, response) = try await send(path: "/4/auth/access_token", method: "POST",
                                              json: ["request_token": requestToken])
        guard (200...299).contains(response.statusCode) else {
            Log.auth.error("v4 access token failed: HTTP \(response.statusCode)")
            throw AuthError.apiError("Failed to create v4 access token")
        }

        let tokenResponse = try JSONDecoder().decode(V4AccessTokenResponse.self, from: data)
        guard tokenResponse.success, let accessToken = tokenResponse.accessToken else {
            throw AuthError.apiError("Failed to obtain v4 access token")
        }
        return (accessToken, tokenResponse.accountId)
    }
    
    // MARK: - API Calls

    /// Sends an auth request with the app-level credentials (never the user's write token).
    private func send(path: String, queryItems: [URLQueryItem] = [], method: String = "GET",
                      json: [String: String]? = nil) async throws -> (Data, HTTPURLResponse) {
        let credentials = TMDBCredentials(apiKey: TMDBConfig.apiKey, readToken: TMDBConfig.v4AccessToken, authorizedToken: nil)
        let body = try json.map { try JSONSerialization.data(withJSONObject: $0) }
        let (request, _) = try TMDBService.makeRequest(path: path, queryItems: queryItems, method: method,
                                                       body: body, credentials: credentials)
        let (data, response) = try await TMDBService.apiSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.apiError("Invalid response from TMDB")
        }
        return (data, httpResponse)
    }

    private func apiErrorMessage(_ data: Data, status: Int) -> String {
        (try? JSONDecoder().decode(TMDBErrorResponse.self, from: data))?.statusMessage ?? "API Error \(status)"
    }

    /// Best-effort revocation so a signed-out session can't be reused.
    private func revokeOnServer(sessionId: String?, v4Token: String?) async {
        if let sessionId, !sessionId.isEmpty {
            _ = try? await send(path: "/authentication/session", method: "DELETE", json: ["session_id": sessionId])
        }
        if let v4Token, !v4Token.isEmpty {
            _ = try? await send(path: "/4/auth/access_token", method: "DELETE", json: ["access_token": v4Token])
        }
    }
    
    public func fetchUserDetails() async {
        guard let sessionId = keychain.read(service: sessionKey, account: "tmdb") else { return }
        
        do {
            let (data, response) = try await send(path: "/account", queryItems: [URLQueryItem(name: "session_id", value: sessionId)])
            
            if !(200...299).contains(response.statusCode) {
                Log.auth.error("Fetch user failed: HTTP \(response.statusCode)")
                
                // Only a rejected session should sign the user out. An invalid API key
                // (e.g. a typo in Settings) also returns 401 but leaves the session valid.
                if let status = try? JSONDecoder().decode(TMDBErrorResponse.self, from: data),
                   let code = status.statusCode,
                   Self.invalidSessionStatusCodes.contains(code) {
                    logout()
                }
                return
            }
            
            let user = try JSONDecoder().decode(TMDBUser.self, from: data)
            self.currentUser = user
            UserDefaults.standard.set(data, forKey: cachedUserKey)
        } catch {
            Log.auth.error("Error fetching user details: \(error.localizedDescription)")
        }
    }
    
    /// Closing the sign-in sheet isn't an error worth reporting
    private static func isUserCancellation(_ error: Error) -> Bool {
        (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin
    }

    /// TMDB status codes meaning the session itself was rejected:
    /// 3 = authentication failed, 17 = session denied.
    static let invalidSessionStatusCodes: Set<Int> = [3, 17]

    private func createRequestToken() async throws -> String {
        let (data, response) = try await send(path: "/authentication/token/new")
        guard (200...299).contains(response.statusCode) else {
            throw AuthError.apiError(apiErrorMessage(data, status: response.statusCode))
        }
        
        let tokenResponse = try JSONDecoder().decode(RequestTokenResponse.self, from: data)
        guard tokenResponse.success, let token = tokenResponse.requestToken else {
            throw AuthError.apiError("Failed to create request token (success=false)")
        }
        return token
    }
    
    private func createSessionId(requestToken: String) async throws -> String {
        let (data, response) = try await send(path: "/authentication/session/new", method: "POST",
                                              json: ["request_token": requestToken])
        guard (200...299).contains(response.statusCode) else {
            throw AuthError.apiError(apiErrorMessage(data, status: response.statusCode))
        }
        
        let sessionResponse = try JSONDecoder().decode(SessionIdResponse.self, from: data)
        guard let sessionId = sessionResponse.sessionId else {
            throw AuthError.apiError("Failed to create session ID")
        }
        return sessionId
    }
    
    // MARK: - ASWebAuthenticationSession Helper
    
    private func authenticate(url: URL, callbackURLScheme: String) async throws -> URL {
        return try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callback: .customScheme(callbackURLScheme)) { [weak self] callbackURL, error in
                Task { @MainActor in self?.webAuthSession = nil }
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let callbackURL = callbackURL else {
                    continuation.resume(throwing: AuthError.invalidCallback)
                    return
                }
                continuation.resume(returning: callbackURL)
            }

            session.presentationContextProvider = self
            webAuthSession = session
            if !session.start() {
                webAuthSession = nil
                continuation.resume(throwing: AuthError.couldNotStartSignIn)
            }
        }
    }
}

// MARK: - ASWebAuthenticationPresentationContextProviding

extension AuthManager: ASWebAuthenticationPresentationContextProviding {
    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        if let window = scene?.keyWindow ?? scene?.windows.first {
            return window
        }
        guard let scene else {
            // Sign-in only starts from a tap in an on-screen window, so a scene always exists
            preconditionFailure("Sign-in needs a connected window scene")
        }
        return ASPresentationAnchor(windowScene: scene)
    }
}

// MARK: - Helper Structs

enum AuthError: Error, LocalizedError {
    /// The read access token couldn't start a v4 sign-in
    case v4Unavailable
    case invalidURL
    case invalidCallback
    case couldNotStartSignIn
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidCallback: return "Authentication was canceled or failed"
        case .couldNotStartSignIn: return "Couldn't open the TMDB sign-in page. Please try again."
        case .apiError(let msg): return msg
        case .v4Unavailable: return "TMDB didn't accept your read access token for sign-in."
        }
    }
}

struct RequestTokenResponse: Codable {
    let success: Bool
    let expiresAt: String?
    let requestToken: String?
    
    enum CodingKeys: String, CodingKey {
        case success
        case expiresAt = "expires_at"
        case requestToken = "request_token"
    }
}

struct SessionIdResponse: Codable {
    let success: Bool?
    let sessionId: String?
    
    enum CodingKeys: String, CodingKey {
        case success
        case sessionId = "session_id"
    }
}

struct TMDBErrorResponse: Codable {
    let statusCode: Int?
    let statusMessage: String?
    let success: Bool?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case statusMessage = "status_message"
        case success
    }
}

struct V4RequestTokenResponse: Codable {
    let success: Bool
    let requestToken: String?

    enum CodingKeys: String, CodingKey {
        case success
        case requestToken = "request_token"
    }
}

struct V4AccessTokenResponse: Codable {
    let success: Bool
    let accessToken: String?
    let accountId: String?

    enum CodingKeys: String, CodingKey {
        case success
        case accessToken = "access_token"
        case accountId = "account_id"
    }
}
