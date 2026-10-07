import Foundation
import Testing
@testable import RecastFeature

@Suite("TMDB request building")
struct RequestBuilderTests {
    private func credentials(apiKey: String = "", read: String = "", authorized: String? = nil) -> TMDBCredentials {
        TMDBCredentials(apiKey: apiKey, readToken: read, authorizedToken: authorized)
    }

    @Test func v3PrefersBearerAndKeepsKeyOutOfURL() throws {
        let (request, usedAuthorized) = try TMDBService.makeRequest(
            path: "/movie/1", credentials: credentials(apiKey: "KEY", read: "READ", authorized: "WRITE"))
        let url = try #require(request.url)
        #expect(url.absoluteString == "https://api.themoviedb.org/3/movie/1")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer READ")
        #expect(!usedAuthorized)
    }

    @Test func v3FallsBackToApiKeyQuery() throws {
        let (request, _) = try TMDBService.makeRequest(
            path: "/search/multi", queryItems: [URLQueryItem(name: "query", value: "a b")],
            credentials: credentials(apiKey: "KEY"))
        let components = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(components.queryItems?.first { $0.name == "api_key" }?.value == "KEY")
        #expect(components.queryItems?.first { $0.name == "query" }?.value == "a b")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func v4UsesAuthorizedTokenWhenAvailable() throws {
        let (request, usedAuthorized) = try TMDBService.makeRequest(
            path: "/4/list/5", method: "DELETE", body: Data("{}".utf8),
            credentials: credentials(apiKey: "KEY", read: "READ", authorized: "WRITE"))
        #expect(request.url?.absoluteString == "https://api.themoviedb.org/4/list/5")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer WRITE")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.httpMethod == "DELETE")
        #expect(usedAuthorized)
    }

    @Test func v4FallsBackToReadToken() throws {
        let (request, usedAuthorized) = try TMDBService.makeRequest(
            path: "/4/list/5", credentials: credentials(read: "READ"))
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer READ")
        #expect(!usedAuthorized)
    }

    @Test func missingCredentialsThrow() {
        #expect(throws: TMDBError.missingApiKey) {
            try TMDBService.makeRequest(path: "/movie/1", credentials: credentials())
        }
        // An API key alone can't authenticate v4 endpoints
        #expect(throws: TMDBError.missingApiKey) {
            try TMDBService.makeRequest(path: "/4/list/1", credentials: credentials(apiKey: "KEY"))
        }
    }

    @Test func retryDelayHonorsRetryAfterWithCap() throws {
        let url = URL(string: "https://api.themoviedb.org")!
        let withHeader = try #require(HTTPURLResponse(url: url, statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "30"]))
        let without = try #require(HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: nil))
        #expect(TMDBService.retryDelay(for: withHeader, attempt: 1) == .seconds(5))
        #expect(TMDBService.retryDelay(for: without, attempt: 1) == .milliseconds(500))
        #expect(TMDBService.retryDelay(for: without, attempt: 2) == .milliseconds(1000))
    }

    @Test func httpErrorsHaveUserFacingMessages() {
        #expect(TMDBError.http(status: 401, message: "Invalid API key").errorDescription?.contains("Account") == true)
        #expect(TMDBError.http(status: 503, message: nil).errorDescription?.contains("try again") == true)
        #expect(TMDBError.http(status: 422, message: "Bad field").errorDescription == "Bad field")
    }
}

@Suite("Single sign-in")
struct SingleSignInTests {
    @Test("Converting a v4 token to a session posts to TMDB with the read token, not in the URL")
    func convertRequest() throws {
        let body = try JSONSerialization.data(withJSONObject: ["access_token": "user-token"])
        let (request, usedAuthorizedToken) = try TMDBService.makeRequest(
            path: AuthManager.convertSessionPath, method: "POST", body: body,
            credentials: TMDBCredentials(apiKey: "", readToken: "read-token", authorizedToken: nil))
        #expect(request.url?.path == "/3/authentication/session/convert/4")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer read-token")
        #expect(request.url?.query?.contains("user-token") != true)
        #expect(!usedAuthorizedToken)
    }
}
