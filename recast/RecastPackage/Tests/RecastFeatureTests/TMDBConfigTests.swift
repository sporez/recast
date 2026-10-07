import Foundation
import Testing
@testable import RecastFeature

@Suite("TMDBConfig legacy credentials", .serialized)
struct TMDBConfigTests {
    private let suiteName = "TMDBConfigTests.\(UUID().uuidString)"

    @Test("A key saved by an earlier version is migrated")
    func savedLegacyKeyIsFound() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("saved-key", forKey: "tmdb_api_key")

        #expect(TMDBConfig.legacyCredential(for: "tmdb_api_key", in: defaults, domainName: suiteName) == "saved-key")
    }

    @Test("A launch argument is not treated as a saved key, so it never reaches the Keychain")
    func launchArgumentIsIgnored() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            defaults.removeVolatileDomain(forName: UserDefaults.argumentDomain)
        }
        // `-tmdb_api_key value` on the command line lands in the argument domain
        defaults.setVolatileDomain(["tmdb_api_key": "ui-test-placeholder"], forName: UserDefaults.argumentDomain)

        #expect(TMDBConfig.legacyCredential(for: "tmdb_api_key", in: defaults, domainName: suiteName) == nil)
    }

    @Test("Nothing saved means nothing to migrate")
    func emptyDefaults() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(TMDBConfig.legacyCredential(for: "tmdb_api_key", in: defaults, domainName: suiteName) == nil)
    }
}
