import Foundation

/// The API surface view models depend on. `TMDBService` is the live implementation;
/// tests supply stubs.
protocol TMDBClient: Sendable {
    func fetch<T: Codable & Sendable>(_ endpoint: TMDBEndpoint, bypassCache: Bool) async throws -> T
    func post<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T
    func delete<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T
    func delete<T: Codable & Sendable>(endpoint: TMDBEndpoint) async throws -> T
    func put<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T
    func validateCredentials(apiKey: String, readToken: String) async throws
    func invalidateUserCache() async
}

extension TMDBClient {
    func fetch<T: Codable & Sendable>(_ endpoint: TMDBEndpoint) async throws -> T {
        try await fetch(endpoint, bypassCache: false)
    }
}

extension TMDBService: TMDBClient {}

extension Error {
    /// True when TMDB rejected the API key or none is set, so the fix is in Account.
    var isCredentialProblem: Bool {
        switch self as? TMDBError {
        case .missingApiKey, .http(status: 401, message: _):
            return true
        default:
            return false
        }
    }

    /// True for task cancellation and cancelled URL loads, which shouldn't be shown to the user.
    var isCancellation: Bool {
        if self is CancellationError { return true }
        if let urlError = self as? URLError, urlError.code == .cancelled { return true }
        return false
    }
}

extension TMDBEndpoint {
    /// TMDB caps paginated results at page 500.
    static let maxPage = 500

    /// The same endpoint at a given results page.
    func page(_ number: Int) -> TMDBEndpoint {
        if case .paged(let base, _) = self {
            return base.page(number)
        }
        return number <= 1 ? self : .paged(self, page: number)
    }
}
