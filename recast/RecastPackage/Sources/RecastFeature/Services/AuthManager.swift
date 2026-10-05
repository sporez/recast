import Foundation
import AuthenticationServices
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
        guard let path = avatar.tmdb.avatarPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w200\(path)")
    }
}

// MARK: - Auth Manager

@MainActor
public class AuthManager: NSObject, ObservableObject {
    public static let shared = AuthManager()
    
    private var apiKey: String {
        TMDBConfig.apiKey
    }
    
    @Published public var isAuthenticated: Bool = false
    @Published public var currentUser: TMDBUser?
    @Published public var errorMessage: String?
    @Published public var hasV4WriteAccess: Bool = false

    private let keychain = KeychainHelper()
    private let sessionKey = "tmdb_session_id"
    private let v4AccessTokenKey = "tmdb_v4_access_token"
    private let v4AccountIdKey = "tmdb_v4_account_id"
    private let redirectScheme = "recast"
    /// Retained while the web sign-in sheet is on screen
    private var webAuthSession: ASWebAuthenticationSession?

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
    
    public func login() {
        Task {
            do {
                // Step 1: Create Request Token
                let requestToken = try await createRequestToken()
                
                // Step 2: Authenticate via Web Session
                let authURL = URL(string: "https://www.themoviedb.org/authenticate/\(requestToken)?redirect_to=\(redirectScheme)://auth")!
                
                let callbackURL = try await authenticate(url: authURL, callbackURLScheme: redirectScheme)
                
                // Verify we got a callback (though ASWebAuthenticationSession handles this mostly)
                guard callbackURL.absoluteString.starts(with: "\(redirectScheme)://auth") else {
                    throw AuthError.invalidCallback
                }
                
                // Step 3: Create Session ID
                let sessionId = try await createSessionId(requestToken: requestToken)
                
                // Step 4: Save to Keychain
                keychain.save(sessionId, service: sessionKey, account: "tmdb")
                
                isAuthenticated = true
                await fetchUserDetails()
                
            } catch {
                print("Login error: \(error)")
                errorMessage = error.localizedDescription
            }
        }
    }
    
    public func logout() {
        keychain.delete(service: sessionKey, account: "tmdb")
        keychain.delete(service: v4AccessTokenKey, account: "tmdb")
        keychain.delete(service: v4AccountIdKey, account: "tmdb")
        isAuthenticated = false
        hasV4WriteAccess = false
        currentUser = nil
        Task {
            await TMDBService.shared.invalidateUserCache()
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
                print("v4 Authorization error: \(error)")
                errorMessage = "Failed to authorize list access: \(error.localizedDescription)"
            }
        }
    }

    private func createV4RequestToken() async throws -> String {
        guard !TMDBConfig.v4AccessToken.isEmpty else {
            throw AuthError.apiError("Please enter your v4 Read Access Token in Settings first")
        }

        let url = URL(string: "https://api.themoviedb.org/4/auth/request_token")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(TMDBConfig.v4AccessToken)", forHTTPHeaderField: "Authorization")

        // Body with redirect_to
        let body = ["redirect_to": "\(redirectScheme)://v4auth"]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                print("v4 request token error: \(str)")
            }
            throw AuthError.apiError("Failed to create v4 request token")
        }

        let tokenResponse = try JSONDecoder().decode(V4RequestTokenResponse.self, from: data)

        guard tokenResponse.success, let token = tokenResponse.requestToken else {
            throw AuthError.apiError("Failed to create v4 request token")
        }

        return token
    }

    private func createV4AccessToken(requestToken: String) async throws -> (accessToken: String, accountId: String?) {
        let url = URL(string: "https://api.themoviedb.org/4/auth/access_token")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(TMDBConfig.v4AccessToken)", forHTTPHeaderField: "Authorization")

        let body = ["request_token": requestToken]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                print("v4 access token error: \(str)")
            }
            throw AuthError.apiError("Failed to create v4 access token")
        }

        let tokenResponse = try JSONDecoder().decode(V4AccessTokenResponse.self, from: data)

        guard tokenResponse.success, let accessToken = tokenResponse.accessToken else {
            throw AuthError.apiError("Failed to obtain v4 access token")
        }

        return (accessToken, tokenResponse.accountId)
    }
    
    // MARK: - API Calls
    
    public func fetchUserDetails() async {
        guard let sessionId = keychain.read(service: sessionKey, account: "tmdb") else { return }
        
        let urlString = "https://api.themoviedb.org/3/account?api_key=\(apiKey)&session_id=\(sessionId)"
        guard let url = URL(string: urlString) else { return }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
                print("Fetch user error: Status \(httpResponse.statusCode)")
                if let str = String(data: data, encoding: .utf8) { print("Body: \(str)") }
                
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
        } catch {
            print("Error fetching user details: \(error)")
        }
    }
    
    /// TMDB status codes meaning the session itself was rejected:
    /// 3 = authentication failed, 17 = session denied.
    static let invalidSessionStatusCodes: Set<Int> = [3, 17]

    private func createRequestToken() async throws -> String {
        let urlString = "https://api.themoviedb.org/3/authentication/token/new?api_key=\(apiKey)"
        guard let url = URL(string: urlString) else { throw AuthError.invalidURL }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
            // Try to decode error message
            if let apiError = try? JSONDecoder().decode(TMDBErrorResponse.self, from: data) {
                throw AuthError.apiError(apiError.statusMessage ?? "API Error \(httpResponse.statusCode)")
            }
            throw AuthError.apiError("HTTP \(httpResponse.statusCode)")
        }
        
        let tokenResponse = try JSONDecoder().decode(RequestTokenResponse.self, from: data)
        
        guard tokenResponse.success, let token = tokenResponse.requestToken else {
            throw AuthError.apiError("Failed to create request token (success=false)")
        }
        return token
    }
    
    private func createSessionId(requestToken: String) async throws -> String {
        let urlString = "https://api.themoviedb.org/3/authentication/session/new?api_key=\(apiKey)"
        guard let url = URL(string: urlString) else { throw AuthError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["request_token": requestToken]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
             if let apiError = try? JSONDecoder().decode(TMDBErrorResponse.self, from: data) {
                throw AuthError.apiError(apiError.statusMessage ?? "API Error \(httpResponse.statusCode)")
            }
            throw AuthError.apiError("HTTP \(httpResponse.statusCode)")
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
        return ASPresentationAnchor()
    }
}

// MARK: - Helper Structs

enum AuthError: Error, LocalizedError {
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

// MARK: - Keychain Helper

class KeychainHelper {
    func save(_ data: String, service: String, account: String) {
        let query = [
            kSecValueData: data.data(using: .utf8)!,
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ] as [CFString : Any]
        
        // Add or update
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status == errSecDuplicateItem {
            let query = [
                kSecAttrService: service,
                kSecAttrAccount: account,
                kSecClass: kSecClassGenericPassword,
            ] as [CFString : Any]
            
            let attributesToUpdate = [kSecValueData: data.data(using: .utf8)!] as [CFString : Any]
            
            SecItemUpdate(query as CFDictionary, attributesToUpdate as CFDictionary)
        }
    }
    
    func read(service: String, account: String) -> String? {
        let query = [
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecClass: kSecClassGenericPassword,
            kSecReturnData: true
        ] as [CFString : Any]
        
        var item: CFTypeRef?
        SecItemCopyMatching(query as CFDictionary, &item)
        
        guard let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    func delete(service: String, account: String) {
        let query = [
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecClass: kSecClassGenericPassword
        ] as [CFString : Any]
        
        SecItemDelete(query as CFDictionary)
    }
}
