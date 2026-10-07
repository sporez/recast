import Foundation
import Testing
@testable import RecastFeature

private func isolatedDefaults() -> UserDefaults {
    let name = "SettingsTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Suite("Settings persistence")
struct SettingsTests {
    @Test func spoilerSettingsKeepValuesWhenKeysAreMissing() {
        let defaults = isolatedDefaults()
        defaults.set(Data(#"{"hideSummaries": true}"#.utf8), forKey: SpoilerSettings.key)

        let settings = SpoilerSettings.load(from: defaults)
        #expect(settings.hideSummaries)
        #expect(!settings.hideCharacterNames)
    }

    @Test func spoilerSettingsRoundTrip() {
        let defaults = isolatedDefaults()
        var settings = SpoilerSettings()
        settings.hideEpisodeTitles = true
        settings.save(to: defaults)
        #expect(SpoilerSettings.load(from: defaults) == settings)
    }

    @Test func discoverSettingsDefaultWhenEmpty() {
        let settings = DiscoverSettings.load(from: isolatedDefaults())
        #expect(settings.enabledListIds.contains("trending-movies"))
        #expect(settings.orderedListIds.count == DiscoverListDefinition.allLists.count)
    }

    @Test func unknownDateRangeDropsOnlyThatEntry() {
        let defaults = isolatedDefaults()
        defaults.set(Data("""
        {"orderedListIds": ["popular-tv", "recent-movies"], "enabledListIds": ["popular-tv"],
         "dateRangeSettings": {"recent-movies": "past45", "upcoming-movies": "next14"}}
        """.utf8), forKey: DiscoverSettings.key)

        let settings = DiscoverSettings.load(from: defaults)
        #expect(settings.enabledListIds == ["popular-tv"])
        #expect(settings.dateRangeSettings["upcoming-movies"] == .next14Days)
        // Unknown value replaced by the default rather than wiping everything
        #expect(settings.dateRangeSettings["recent-movies"] == .past30Days)
    }

    @Test func removedListsArePrunedAndNewOnesAppended() {
        let defaults = isolatedDefaults()
        defaults.set(Data("""
        {"orderedListIds": ["retired-list", "popular-tv", "custom-12"], "enabledListIds": ["retired-list", "popular-tv"],
         "dateRangeSettings": {}}
        """.utf8), forKey: DiscoverSettings.key)

        let settings = DiscoverSettings.load(from: defaults)
        #expect(!settings.orderedListIds.contains("retired-list"))
        #expect(!settings.enabledListIds.contains("retired-list"))
        #expect(settings.orderedListIds.prefix(2) == ["popular-tv", "custom-12"])
        #expect(Set(settings.orderedListIds).isSuperset(of: DiscoverListDefinition.allLists.map(\.id)))
    }

    @Test func unreadableSettingsAreBackedUp() {
        let defaults = isolatedDefaults()
        let garbage = Data("not json".utf8)
        defaults.set(garbage, forKey: DiscoverSettings.key)

        _ = DiscoverSettings.load(from: defaults)
        #expect(defaults.data(forKey: DiscoverSettings.backupKey) == garbage)
    }

    @Test func migratesV3ListIds() {
        let defaults = isolatedDefaults()
        defaults.set(Data("""
        {"orderedListIds": ["on-the-air-tv", "airing-today-tv", "popular-movies"],
         "enabledListIds": ["airing-today-tv"]}
        """.utf8), forKey: "discover_settings_v3")

        let settings = DiscoverSettings.load(from: defaults)
        #expect(settings.orderedListIds.prefix(2) == ["recent-tv", "popular-movies"])
        #expect(settings.enabledListIds == ["recent-tv"])
        #expect(defaults.data(forKey: "discover_settings_v3") == nil)
        #expect(defaults.data(forKey: DiscoverSettings.key) != nil)
    }

    @Test func syncCustomListsAddsAndRemoves() {
        var settings = DiscoverSettings.defaultSettings()
        settings.customListIds = [1, 2]
        settings.enabledCustomListIds = [1, 2]
        settings.orderedListIds += ["custom-1", "custom-2"]

        let list3 = TMDBList(id: 3, name: "New", description: "", posterPath: nil, backdropPath: nil,
                             itemCount: 0, averageRating: nil, runtime: nil, isPublic: false)
        let list1 = TMDBList(id: 1, name: "Old", description: "", posterPath: nil, backdropPath: nil,
                             itemCount: 0, averageRating: nil, runtime: nil, isPublic: false)
        settings.syncCustomLists(with: [list1, list3])

        #expect(settings.customListIds == [1, 3])
        #expect(settings.enabledCustomListIds == [1])
        #expect(settings.orderedListIds.contains("custom-3"))
        #expect(!settings.orderedListIds.contains("custom-2"))
    }
}

@MainActor
@Suite("SettingsStore")
struct SettingsStoreTests {
    @Test func changesPersistAutomatically() {
        let name = "SettingsStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }

        let store = SettingsStore(defaults: defaults)
        store.spoilers.hideSummaries = true
        store.discover.toggle("top-rated-movies")

        let reloaded = SettingsStore(defaults: defaults)
        #expect(reloaded.spoilers.hideSummaries)
        #expect(reloaded.discover.isEnabled("top-rated-movies") == store.discover.isEnabled("top-rated-movies"))
        #expect(reloaded.discover == store.discover)
    }
}

@Suite("About")
struct AboutTests {
    @Test func versionIncludesBuild() {
        #expect(AppVersion.text(["CFBundleShortVersionString": "1.0", "CFBundleVersion": "12"]) == "1.0 (12)")
        #expect(AppVersion.text(["CFBundleShortVersionString": "1.0"]) == "1.0")
        #expect(AppVersion.text(nil) == "?")
    }
}
