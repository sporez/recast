import Foundation
@testable import RecastFeature

struct StubError: Error, LocalizedError {
    var errorDescription: String? { "stub failure" }
}

/// Test double that answers each request with JSON from a handler and records calls.
final class StubTMDBClient: TMDBClient, @unchecked Sendable {
    typealias Handler = @Sendable (_ method: String, _ endpoint: TMDBEndpoint) async throws -> String

    private let handler: Handler
    private let lock = NSLock()
    private var recordedCalls: [(method: String, endpoint: TMDBEndpoint)] = []
    private var recordedInvalidations = 0

    init(handler: @escaping Handler) {
        self.handler = handler
    }

    var calls: [(method: String, endpoint: TMDBEndpoint)] {
        lock.withLock { recordedCalls }
    }

    func calls(_ method: String) -> [TMDBEndpoint] {
        calls.filter { $0.method == method }.map(\.endpoint)
    }

    var invalidations: Int {
        lock.withLock { recordedInvalidations }
    }

    private func respond<T: Decodable>(_ method: String, _ endpoint: TMDBEndpoint) async throws -> T {
        lock.withLock { recordedCalls.append((method, endpoint)) }
        let json = try await handler(method, endpoint)
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func fetch<T: Codable & Sendable>(_ endpoint: TMDBEndpoint, bypassCache: Bool) async throws -> T {
        try await respond("GET", endpoint)
    }

    func post<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        try await respond("POST", endpoint)
    }

    func delete<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        try await respond("DELETE", endpoint)
    }

    func delete<T: Codable & Sendable>(endpoint: TMDBEndpoint) async throws -> T {
        try await respond("DELETE", endpoint)
    }

    func put<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        try await respond("PUT", endpoint)
    }

    /// Recorded as "VALIDATE"; the handler gets the credential in the method name
    /// ("VALIDATE key:<k>" or "VALIDATE token:<t>") and throws to reject it.
    func validateCredentials(apiKey: String, readToken: String) async throws {
        let label = apiKey.isEmpty ? "VALIDATE token:\(readToken)" : "VALIDATE key:\(apiKey)"
        lock.withLock { recordedCalls.append(("VALIDATE", .authentication)) }
        _ = try await handler(label, .authentication)
    }

    func invalidateUserCache() async {
        lock.withLock { recordedInvalidations += 1 }
    }
}

enum JSON {
    static let ok = #"{"status_code": 1, "status_message": "Success."}"#

    static func page(_ items: [String], page: Int = 1, totalPages: Int = 1) -> String {
        #"{"page": \#(page), "total_pages": \#(totalPages), "total_results": \#(items.count), "results": [\#(items.joined(separator: ","))]}"#
    }

    static func movie(_ id: Int, title: String = "Movie", poster: String? = "/p.jpg") -> String {
        let posterJSON = poster.map { "\"\($0)\"" } ?? "null"
        return #"{"id": \#(id), "title": "\#(title)", "poster_path": \#(posterJSON), "vote_average": 7.0}"#
    }

    static func show(_ id: Int, name: String = "Show", poster: String? = "/p.jpg") -> String {
        let posterJSON = poster.map { "\"\($0)\"" } ?? "null"
        return #"{"id": \#(id), "name": "\#(name)", "poster_path": \#(posterJSON), "vote_average": 7.0}"#
    }
}
