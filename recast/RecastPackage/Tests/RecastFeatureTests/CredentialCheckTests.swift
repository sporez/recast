import Foundation
import Testing
@testable import RecastFeature

@MainActor
@Suite("Credential checks")
struct CredentialCheckTests {
    private func client(validKey: String = "good-key", validToken: String = "good-token") -> StubTMDBClient {
        StubTMDBClient { method, _ in
            if method == "VALIDATE key:\(validKey)" || method == "VALIDATE token:\(validToken)" { return "" }
            if method.hasPrefix("VALIDATE") { throw TMDBError.http(status: 401, message: nil) }
            return ""
        }
    }

    @Test func eachCredentialIsCheckedOnItsOwn() async {
        let model = CredentialCheckModel(client: client(), debounce: .zero)
        await model.check(apiKey: " good-key ", token: "wrong-token")
        #expect(model.apiKeyStatus == .valid)
        #expect(model.tokenStatus == .rejected)
    }

    @Test("A pasted working key clears the rejected-key notice")
    func workingKeyIsNotRejected() async {
        let model = CredentialCheckModel(client: client(), debounce: .zero)
        await model.check(apiKey: "bad-key", token: "")
        #expect(model.hasRejectedCredential)
        await model.check(apiKey: "good-key", token: "")
        #expect(!model.hasRejectedCredential)
    }

    @Test func emptyFieldsAreNotChecked() async {
        let stub = client()
        let model = CredentialCheckModel(client: stub, debounce: .zero)
        await model.check(apiKey: "", token: "  ")
        #expect(model.apiKeyStatus == .empty)
        #expect(model.tokenStatus == .empty)
        #expect(stub.calls.isEmpty)
    }

    @Test("Offline, a key isn't called wrong")
    func unreachableIsNotRejected() async {
        let model = CredentialCheckModel(client: StubTMDBClient { _, _ in throw URLError(.notConnectedToInternet) }, debounce: .zero)
        await model.check(apiKey: "some-key", token: "")
        guard case .unchecked = model.apiKeyStatus else {
            Issue.record("Expected unchecked, got \(model.apiKeyStatus)")
            return
        }
    }

    @Test("Setup can finish with either credential")
    func eitherCredentialIsEnough() {
        #expect(TMDBConfig.hasCredentials(apiKey: "", readToken: "token"))
        #expect(TMDBConfig.hasCredentials(apiKey: "key", readToken: ""))
        #expect(!TMDBConfig.hasCredentials(apiKey: " ", readToken: ""))
    }
}
