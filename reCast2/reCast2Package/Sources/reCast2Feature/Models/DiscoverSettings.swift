import Foundation

extension Notification.Name {
    static let discoverSettingsChanged = Notification.Name("discoverSettingsChanged")
}

// MARK: - Date Range Configuration

enum DateRangeType: String, Codable, CaseIterable {
    case past7Days = "past7"
    case past14Days = "past14"
    case past30Days = "past30"
    case past60Days = "past60"
    case past90Days = "past90"
    case next7Days = "next7"
    case next14Days = "next14"
    case next30Days = "next30"
    case next60Days = "next60"
    case next90Days = "next90"

    var displayName: String {
        switch self {
        case .past7Days: return "Last 7 days"
        case .past14Days: return "Last 14 days"
        case .past30Days: return "Last 30 days"
        case .past60Days: return "Last 60 days"
        case .past90Days: return "Last 90 days"
        case .next7Days: return "Next 7 days"
        case .next14Days: return "Next 14 days"
        case .next30Days: return "Next 30 days"
        case .next60Days: return "Next 60 days"
        case .next90Days: return "Next 90 days"
        }
    }

    var dateRange: (gte: String, lte: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = Date()
        let calendar = Calendar.current

        switch self {
        case .past7Days:
            let past = calendar.date(byAdding: .day, value: -7, to: today)!
            return (formatter.string(from: past), formatter.string(from: today))
        case .past14Days:
            let past = calendar.date(byAdding: .day, value: -14, to: today)!
            return (formatter.string(from: past), formatter.string(from: today))
        case .past30Days:
            let past = calendar.date(byAdding: .day, value: -30, to: today)!
            return (formatter.string(from: past), formatter.string(from: today))
        case .past60Days:
            let past = calendar.date(byAdding: .day, value: -60, to: today)!
            return (formatter.string(from: past), formatter.string(from: today))
        case .past90Days:
            let past = calendar.date(byAdding: .day, value: -90, to: today)!
            return (formatter.string(from: past), formatter.string(from: today))
        case .next7Days:
            let future = calendar.date(byAdding: .day, value: 7, to: today)!
            return (formatter.string(from: today), formatter.string(from: future))
        case .next14Days:
            let future = calendar.date(byAdding: .day, value: 14, to: today)!
            return (formatter.string(from: today), formatter.string(from: future))
        case .next30Days:
            let future = calendar.date(byAdding: .day, value: 30, to: today)!
            return (formatter.string(from: today), formatter.string(from: future))
        case .next60Days:
            let future = calendar.date(byAdding: .day, value: 60, to: today)!
            return (formatter.string(from: today), formatter.string(from: future))
        case .next90Days:
            let future = calendar.date(byAdding: .day, value: 90, to: today)!
            return (formatter.string(from: today), formatter.string(from: future))
        }
    }

    static var pastOptions: [DateRangeType] {
        [.past7Days, .past14Days, .past30Days, .past60Days, .past90Days]
    }

    static var futureOptions: [DateRangeType] {
        [.next7Days, .next14Days, .next30Days, .next60Days, .next90Days]
    }
}

// MARK: - Discovery List Definition

struct DiscoverListDefinition: Codable, Equatable, Identifiable, Hashable {
    let id: String
    let title: String
    let endpointName: String
    let type: MediaType
    let showRating: Bool
    let showSubtitle: Bool
    let dateConfigType: DateConfigType?

    enum DateConfigType: String, Codable, Hashable {
        case pastDays   // For "recent" lists - shows past date options
        case futureDays // For "upcoming" lists - shows future date options
    }

    var isDateConfigurable: Bool {
        dateConfigType != nil
    }

    // Master list of all available discovery lists
    // Note: showRating is false for Discover page; CategoryView always shows ratings
    static let allLists: [DiscoverListDefinition] = [
        // Movies - show dates as subtitles, no ratings on discover
        DiscoverListDefinition(
            id: "trending-movies",
            title: "Trending Movies",
            endpointName: "trendingMovies",
            type: .movie,
            showRating: false,
            showSubtitle: true,
            dateConfigType: nil
        ),
        DiscoverListDefinition(
            id: "popular-movies",
            title: "Popular Movies",
            endpointName: "popularMovies",
            type: .movie,
            showRating: false,
            showSubtitle: true,
            dateConfigType: nil
        ),
        DiscoverListDefinition(
            id: "recent-movies",
            title: "Recent Movies",
            endpointName: "discoverMoviesRecent",
            type: .movie,
            showRating: false,
            showSubtitle: true,
            dateConfigType: .pastDays
        ),
        DiscoverListDefinition(
            id: "upcoming-movies",
            title: "Upcoming Movies",
            endpointName: "discoverMoviesUpcoming",
            type: .movie,
            showRating: false,
            showSubtitle: true,
            dateConfigType: .futureDays
        ),
        DiscoverListDefinition(
            id: "top-rated-movies",
            title: "Top Rated Movies",
            endpointName: "topRatedMovies",
            type: .movie,
            showRating: false,
            showSubtitle: true,
            dateConfigType: nil
        ),

        // TV Shows - no dates or ratings on discover
        DiscoverListDefinition(
            id: "trending-tv",
            title: "Trending TV Shows",
            endpointName: "trendingTV",
            type: .tv,
            showRating: false,
            showSubtitle: false,
            dateConfigType: nil
        ),
        DiscoverListDefinition(
            id: "popular-tv",
            title: "Popular TV Shows",
            endpointName: "popularTV",
            type: .tv,
            showRating: false,
            showSubtitle: false,
            dateConfigType: nil
        ),
        DiscoverListDefinition(
            id: "recent-tv",
            title: "Recent TV Shows",
            endpointName: "discoverTVRecent",
            type: .tv,
            showRating: false,
            showSubtitle: false,
            dateConfigType: .pastDays
        ),
        DiscoverListDefinition(
            id: "upcoming-tv",
            title: "Upcoming TV Shows",
            endpointName: "discoverTVUpcoming",
            type: .tv,
            showRating: false,
            showSubtitle: false,
            dateConfigType: .futureDays
        ),
        DiscoverListDefinition(
            id: "top-rated-tv",
            title: "Top Rated TV Shows",
            endpointName: "topRatedTV",
            type: .tv,
            showRating: false,
            showSubtitle: false,
            dateConfigType: nil
        ),

        // Account lists - combined movies + TV (requires authentication)
        DiscoverListDefinition(
            id: "my-favorites",
            title: "My Favorites",
            endpointName: "accountFavorites",
            type: .mixed,
            showRating: false,
            showSubtitle: true,
            dateConfigType: nil
        ),
        DiscoverListDefinition(
            id: "my-watchlist",
            title: "My Watchlist",
            endpointName: "accountWatchlist",
            type: .mixed,
            showRating: false,
            showSubtitle: true,
            dateConfigType: nil
        )
    ]

    static func find(byId id: String) -> DiscoverListDefinition? {
        allLists.first { $0.id == id }
    }
}

// MARK: - Unified Settings Item

/// Represents either a standard discover list or a custom user list in settings
enum SettingsListItem: Identifiable, Hashable {
    case standard(DiscoverListDefinition)
    case custom(TMDBList)

    var id: String {
        switch self {
        case .standard(let def): return def.id
        case .custom(let list): return "custom-\(list.id)"
        }
    }

    var title: String {
        switch self {
        case .standard(let def): return def.title
        case .custom(let list): return list.name
        }
    }

    var isDateConfigurable: Bool {
        switch self {
        case .standard(let def): return def.isDateConfigurable
        case .custom: return false
        }
    }

    var dateConfigType: DiscoverListDefinition.DateConfigType? {
        switch self {
        case .standard(let def): return def.dateConfigType
        case .custom: return nil
        }
    }

    var itemCount: Int? {
        switch self {
        case .standard: return nil
        case .custom(let list): return list.itemCount
        }
    }
}

// MARK: - User Settings

struct DiscoverSettings: Codable, Equatable {
    var orderedListIds: [String]
    var enabledListIds: Set<String>
    var dateRangeSettings: [String: DateRangeType] // listId -> date range

    // Display settings
    var showMovieDates: Bool
    var showTVDates: Bool
    var showMovieRatings: Bool
    var showTVRatings: Bool
    
    // Filter settings
    var upcomingPopularityThreshold: Double

    // Custom list tracking (user-created lists from TMDB)
    var customListIds: [Int]           // Order of custom lists
    var enabledCustomListIds: Set<Int> // Which custom lists are enabled

    private static let key = "discover_settings_v5"

    // Custom decoding to handle missing new properties from older saved data
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        orderedListIds = try container.decode([String].self, forKey: .orderedListIds)
        enabledListIds = try container.decode(Set<String>.self, forKey: .enabledListIds)
        dateRangeSettings = try container.decode([String: DateRangeType].self, forKey: .dateRangeSettings)

        // Decode new properties with defaults for backwards compatibility
        showMovieDates = try container.decodeIfPresent(Bool.self, forKey: .showMovieDates) ?? true
        showTVDates = try container.decodeIfPresent(Bool.self, forKey: .showTVDates) ?? false
        showMovieRatings = try container.decodeIfPresent(Bool.self, forKey: .showMovieRatings) ?? false
        showTVRatings = try container.decodeIfPresent(Bool.self, forKey: .showTVRatings) ?? false
        upcomingPopularityThreshold = try container.decodeIfPresent(Double.self, forKey: .upcomingPopularityThreshold) ?? 10.0
        customListIds = try container.decodeIfPresent([Int].self, forKey: .customListIds) ?? []
        enabledCustomListIds = try container.decodeIfPresent(Set<Int>.self, forKey: .enabledCustomListIds) ?? []
    }

    init(orderedListIds: [String], enabledListIds: Set<String>, dateRangeSettings: [String: DateRangeType],
         showMovieDates: Bool = true, showTVDates: Bool = false,
         showMovieRatings: Bool = false, showTVRatings: Bool = false,
         upcomingPopularityThreshold: Double = 10.0,
         customListIds: [Int] = [], enabledCustomListIds: Set<Int> = []) {
        self.orderedListIds = orderedListIds
        self.enabledListIds = enabledListIds
        self.dateRangeSettings = dateRangeSettings
        self.showMovieDates = showMovieDates
        self.showTVDates = showTVDates
        self.showMovieRatings = showMovieRatings
        self.showTVRatings = showTVRatings
        self.upcomingPopularityThreshold = upcomingPopularityThreshold
        self.customListIds = customListIds
        self.enabledCustomListIds = enabledCustomListIds
    }

    static func defaultSettings() -> DiscoverSettings {
        let allIds = DiscoverListDefinition.allLists.map { $0.id }
        let defaultEnabled: Set<String> = [
            "trending-movies",
            "trending-tv",
            "popular-movies",
            "popular-tv"
        ]
        // Default date ranges for configurable lists
        let defaultDateRanges: [String: DateRangeType] = [
            "recent-movies": .past30Days,
            "upcoming-movies": .next30Days,
            "recent-tv": .past30Days,
            "upcoming-tv": .next30Days
        ]
        return DiscoverSettings(
            orderedListIds: allIds,
            enabledListIds: defaultEnabled,
            dateRangeSettings: defaultDateRanges
        )
    }

    func allListsOrdered() -> [DiscoverListDefinition] {
        orderedListIds.compactMap { DiscoverListDefinition.find(byId: $0) }
    }

    func enabledLists() -> [DiscoverListDefinition] {
        orderedListIds
            .filter { enabledListIds.contains($0) }
            .compactMap { DiscoverListDefinition.find(byId: $0) }
    }

    func isEnabled(_ listId: String) -> Bool {
        enabledListIds.contains(listId)
    }

    func dateRange(for listId: String) -> DateRangeType? {
        dateRangeSettings[listId]
    }

    mutating func toggle(_ listId: String) {
        if enabledListIds.contains(listId) {
            enabledListIds.remove(listId)
        } else {
            enabledListIds.insert(listId)
        }
    }

    mutating func setDateRange(_ range: DateRangeType, for listId: String) {
        dateRangeSettings[listId] = range
    }

    mutating func move(fromOffsets: IndexSet, toOffset: Int) {
        orderedListIds.move(fromOffsets: fromOffsets, toOffset: toOffset)
    }

    // Custom list helpers
    func isCustomListEnabled(_ listId: Int) -> Bool {
        enabledCustomListIds.contains(listId)
    }

    mutating func toggleCustomList(_ listId: Int) {
        if enabledCustomListIds.contains(listId) {
            enabledCustomListIds.remove(listId)
        } else {
            enabledCustomListIds.insert(listId)
        }
    }

    mutating func moveCustomList(fromOffsets: IndexSet, toOffset: Int) {
        customListIds.move(fromOffsets: fromOffsets, toOffset: toOffset)
    }

    mutating func syncCustomLists(with fetchedLists: [TMDBList]) {
        let fetchedIds = Set(fetchedLists.map { $0.id })

        // Remove any custom list IDs that no longer exist from both tracking arrays
        customListIds.removeAll { !fetchedIds.contains($0) }
        enabledCustomListIds = enabledCustomListIds.intersection(fetchedIds)

        // Also remove deleted custom lists from the unified ordering
        orderedListIds.removeAll { id in
            if id.hasPrefix("custom-"), let listId = Int(id.dropFirst(7)) {
                return !fetchedIds.contains(listId)
            }
            return false
        }

        // Add any new custom lists (at the end of the unified order, disabled by default)
        for list in fetchedLists {
            let customId = "custom-\(list.id)"
            if !customListIds.contains(list.id) {
                customListIds.append(list.id)
            }
            if !orderedListIds.contains(customId) {
                orderedListIds.append(customId)
            }
        }
    }

    /// Returns all items (standard + custom) in their unified order
    func allItemsOrdered(customLists: [TMDBList]) -> [SettingsListItem] {
        orderedListIds.compactMap { id -> SettingsListItem? in
            if id.hasPrefix("custom-"), let listId = Int(id.dropFirst(7)) {
                if let list = customLists.first(where: { $0.id == listId }) {
                    return .custom(list)
                }
                return nil
            } else if let def = DiscoverListDefinition.find(byId: id) {
                return .standard(def)
            }
            return nil
        }
    }

    /// Check if any item (standard or custom) is enabled
    func isItemEnabled(_ item: SettingsListItem) -> Bool {
        switch item {
        case .standard(let def):
            return enabledListIds.contains(def.id)
        case .custom(let list):
            return enabledCustomListIds.contains(list.id)
        }
    }

    /// Toggle any item (standard or custom)
    mutating func toggleItem(_ item: SettingsListItem) {
        switch item {
        case .standard(let def):
            toggle(def.id)
        case .custom(let list):
            toggleCustomList(list.id)
        }
    }

    private static func migrateAndCleanup(_ settings: DiscoverSettings) -> DiscoverSettings {
        var settings = settings

        // Deduplicate ordered IDs (fix for migration bug)
        var seenIds = Set<String>()
        settings.orderedListIds = settings.orderedListIds.filter { id in
            if seenIds.contains(id) {
                return false
            }
            seenIds.insert(id)
            return true
        }

        // Add any new lists that don't exist yet
        let existingIds = Set(settings.orderedListIds)
        for listDef in DiscoverListDefinition.allLists {
            if !existingIds.contains(listDef.id) {
                settings.orderedListIds.append(listDef.id)
            }
            // Ensure date-configurable lists have a default
            if listDef.isDateConfigurable && settings.dateRangeSettings[listDef.id] == nil {
                let defaultRange: DateRangeType = listDef.dateConfigType == .pastDays ? .past30Days : .next30Days
                settings.dateRangeSettings[listDef.id] = defaultRange
            }
        }

        return settings
    }

    static func load() -> DiscoverSettings {
        // Try loading v5 first
        if let data = UserDefaults.standard.data(forKey: key) {
            do {
                var settings = try JSONDecoder().decode(DiscoverSettings.self, from: data)
                settings = migrateAndCleanup(settings)
                return settings
            } catch {
                print("Failed to decode discover settings v5: \(error)")
            }
        }

        // Try to migrate from v4
        if let v4Data = UserDefaults.standard.data(forKey: "discover_settings_v4") {
            do {
                var settings = try JSONDecoder().decode(DiscoverSettings.self, from: v4Data)
                settings = migrateAndCleanup(settings)
                // Clear old v4 data and save as v5
                UserDefaults.standard.removeObject(forKey: "discover_settings_v4")
                settings.save()
                return settings
            } catch {
                print("Failed to decode discover settings v4: \(error)")
            }
        }

        // Try to migrate from v3
        if let v3Data = UserDefaults.standard.data(forKey: "discover_settings_v3") {
            do {
                let v3 = try JSONDecoder().decode(LegacyV3Settings.self, from: v3Data)
                // Map old list IDs to new ones
                let idMapping: [String: String] = [
                    "now-playing-movies": "recent-movies",
                    "on-the-air-tv": "recent-tv",
                    "airing-today-tv": "recent-tv"
                ]
                // Map and deduplicate ordered IDs
                var seenIds = Set<String>()
                var mappedOrderedIds: [String] = []
                for oldId in v3.orderedListIds {
                    let newId = idMapping[oldId] ?? oldId
                    if !seenIds.contains(newId) {
                        seenIds.insert(newId)
                        mappedOrderedIds.append(newId)
                    }
                }
                let mappedEnabledIds = Set(v3.enabledListIds.map { idMapping[$0] ?? $0 })

                var settings = DiscoverSettings(
                    orderedListIds: mappedOrderedIds,
                    enabledListIds: mappedEnabledIds,
                    dateRangeSettings: [
                        "recent-movies": .past30Days,
                        "upcoming-movies": .next30Days,
                        "recent-tv": .past30Days,
                        "upcoming-tv": .next30Days
                    ]
                )
                settings = migrateAndCleanup(settings)
                // Clear the old v3 data to prevent re-migration
                UserDefaults.standard.removeObject(forKey: "discover_settings_v3")
                settings.save()
                return settings
            } catch {
                print("Failed to migrate v3 settings: \(error)")
            }
        }

        return defaultSettings()
    }

    func save() {
        do {
            let data = try JSONEncoder().encode(self)
            UserDefaults.standard.set(data, forKey: DiscoverSettings.key)
            UserDefaults.standard.synchronize()
            NotificationCenter.default.post(name: .discoverSettingsChanged, object: nil)
        } catch {
            print("Failed to encode discover settings: \(error)")
        }
    }
}

// MARK: - Legacy Settings

private struct LegacyV3Settings: Codable {
    var orderedListIds: [String]
    var enabledListIds: Set<String>
}
