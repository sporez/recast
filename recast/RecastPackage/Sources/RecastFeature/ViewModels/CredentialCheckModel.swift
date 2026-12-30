import Foundation
import Observation

/// Checks the API key and read token with TMDB as they're entered during setup.
@MainActor
@Observable
final class CredentialCheckModel {
    enum Status: Equatable {
        case empty
        case checking
        case valid
        case rejected
        /// TMDB couldn't be reached to check; the key may still be fine
        case unchecked(String)
    }

    private(set) var apiKeyStatus: Status = .empty
    private(set) var tokenStatus: Status = .empty

    /// TMDB rejected the API key or the read token as currently entered
    var hasRejectedCredential: Bool {
        apiKeyStatus == .rejected || tokenStatus == .rejected
    }

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let debounce: Duration

    init(client: any TMDBClient = TMDBService.shared, debounce: Duration = .milliseconds(600)) {
        self.client = client
        self.debounce = debounce
    }

    /// Call from `.task(id:)` keyed on both values so typing cancels the previous check.
    func check(apiKey: String, token: String) async {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        apiKeyStatus = key.isEmpty ? .empty : .checking
        tokenStatus = token.isEmpty ? .empty : .checking
        guard !key.isEmpty || !token.isEmpty else { return }

        do {
            try await Task.sleep(for: debounce)
        } catch {
            return
        }
        if !key.isEmpty {
            apiKeyStatus = await status(apiKey: key, token: "")
        }
        if !token.isEmpty {
            tokenStatus = await status(apiKey: "", token: token)
        }
    }

    private func status(apiKey: String, token: String) async -> Status {
        do {
            try await client.validateCredentials(apiKey: apiKey, readToken: token)
            return .valid
        } catch TMDBError.http(status: 401, message: _) {
            return .rejected
        } catch {
            return error.isCancellation ? .checking : .unchecked(error.localizedDescription)
        }
    }
}
