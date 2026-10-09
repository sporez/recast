import SwiftUI

struct SettingsView: View {
    @AppStorage("isCompactMode") private var isCompactMode = false
    private var store = SettingsStore.shared
    @State private var customLists: [TMDBList] = []
    @State private var isLoadingCustomLists = false
    @State private var customListsError: String?
    private var authManager = AuthManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var showAdvancedSettings = false
    @State private var cacheConfig = CacheConfiguration.load()
    @State private var cacheSize: (memory: Int, disk: Int) = (0, 0)
    @State private var cacheStats = CacheService.CacheStats()
    @State private var showClearCacheAlert = false
    @State private var reorderTrigger = 0
    @State private var safariURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Compact View", isOn: $isCompactMode)
                } header: {
                    Text("Appearance")
                }

                Section {
                    Toggle("Show Dates on Movies", isOn: Binding(
                        get: { store.discover.showMovieDates },
                        set: { store.discover.showMovieDates = $0 }
                    ))
                    Toggle("Show Dates on TV Shows", isOn: Binding(
                        get: { store.discover.showTVDates },
                        set: { store.discover.showTVDates = $0 }
                    ))
                    Toggle("Show Ratings on Movies", isOn: Binding(
                        get: { store.discover.showMovieRatings },
                        set: { store.discover.showMovieRatings = $0 }
                    ))
                    Toggle("Show Ratings on TV Shows", isOn: Binding(
                        get: { store.discover.showTVRatings },
                        set: { store.discover.showTVRatings = $0 }
                    ))
                } header: {
                    Text("Display Options")
                }

                Section {
                    Toggle("Hide cast character names", isOn: spoilerBinding(\.hideCharacterNames))
                    Toggle("Hide cast episode counts", isOn: spoilerBinding(\.hideEpisodeCounts))
                    Toggle("Hide episode titles", isOn: spoilerBinding(\.hideEpisodeTitles))
                    Toggle("Hide episode thumbnails", isOn: spoilerBinding(\.hideEpisodeThumbnails))
                    Toggle("Hide summaries", isOn: spoilerBinding(\.hideSummaries))
                } header: {
                    Text("Spoilers")
                } footer: {
                    Text("Applies to every movie and show. Tap any hidden detail to reveal just that one.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Upcoming Popularity Threshold")
                            Spacer()
                            Text("\(Int(store.discover.upcomingPopularityThreshold))")
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(
                            value: Binding(
                                get: { store.discover.upcomingPopularityThreshold },
                                // Snap to whole numbers without `step:`, which makes iOS 26 draw a tick per value
                                set: { store.discover.upcomingPopularityThreshold = $0.rounded() }
                            ),
                            in: 0...100
                        ) {
                            Text("Popularity Threshold")
                        } minimumValueLabel: {
                            Text("0")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } maximumValueLabel: {
                            Text("100")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Content Filtering")
                } footer: {
                    Text("Filter out obscure upcoming movies and TV shows. Higher values show only more popular content.")
                }

                Section {
                    DisclosureGroup("Advanced", isExpanded: $showAdvancedSettings) {
                        // Cache Stats
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Cache Performance")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack {
                                Text("Hit Rate")
                                Spacer()
                                Text("\(Int(cacheStats.hitRate * 100))%")
                                    .foregroundStyle(.secondary)
                            }

                            HStack {
                                Text("Memory")
                                Spacer()
                                Text(ByteCountFormatter.string(fromByteCount: Int64(cacheSize.memory), countStyle: .memory))
                                    .foregroundStyle(.secondary)
                            }

                            HStack {
                                Text("Disk")
                                Spacer()
                                Text(ByteCountFormatter.string(fromByteCount: Int64(cacheSize.disk), countStyle: .file))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .font(.subheadline)

                        // Cache TTL Settings
                        Group {
                            TimeIntervalPicker(
                                title: "Trending Lists",
                                value: Binding(
                                    get: { cacheConfig.trendingTTL },
                                    set: { cacheConfig.trendingTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Popular Lists",
                                value: Binding(
                                    get: { cacheConfig.popularTTL },
                                    set: { cacheConfig.popularTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Discover Lists",
                                value: Binding(
                                    get: { cacheConfig.discoverTTL },
                                    set: { cacheConfig.discoverTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Details",
                                value: Binding(
                                    get: { cacheConfig.detailsTTL },
                                    set: { cacheConfig.detailsTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Search",
                                value: Binding(
                                    get: { cacheConfig.searchTTL },
                                    set: { cacheConfig.searchTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "User Lists",
                                value: Binding(
                                    get: { cacheConfig.userTTL },
                                    set: { cacheConfig.userTTL = $0; saveCacheConfig() }
                                )
                            )
                        }

                        Button(role: .destructive) {
                            showClearCacheAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Clear All Cache")
                            }
                        }
                    }
                    .tint(.primary)
                }

                                Section {
                                    if let customListsError {
                                        HStack {
                                            Label("Couldn't load your custom lists. \(customListsError)", systemImage: "exclamationmark.triangle")
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                            Spacer()
                                            Button("Retry") {
                                                Task { await loadCustomLists() }
                                            }
                                            .font(.footnote.bold())
                                            .foregroundStyle(.primary)
                                        }
                                    }

                                    ForEach(store.discover.allItemsOrdered(customLists: customLists)) { item in

                                        switch item {

                                        case .standard(let def):

                                            DiscoverListRow(

                                                list: def,

                                                isEnabled: store.discover.isEnabled(def.id),

                                                dateRange: store.discover.dateRange(for: def.id),

                                                onToggle: {

                                                    store.discover.toggle(def.id)


                                                },

                                                onDateRangeChange: { newRange in

                                                    store.discover.setDateRange(newRange, for: def.id)


                                                }

                                            )

                                        case .custom(let list):

                                            CustomListRow(

                                                list: list,

                                                isEnabled: store.discover.isCustomListEnabled(list.id),

                                                onToggle: {

                                                    store.discover.toggleCustomList(list.id)


                                                }

                                            )

                                        }

                                    }

                                    .onMove { from, to in
                                        store.discover.move(fromOffsets: from, toOffset: to)
                                        reorderTrigger += 1
                                    }
                                    .sensoryFeedback(.impact(weight: .medium), trigger: reorderTrigger)

                                } header: {

                                    Text("Lists")

                                } footer: {

                                    Text("Toggle lists on/off, drag to reorder, and tap the calendar icon to adjust date ranges.")

                                }

                                .environment(\.editMode, .constant(.active))

                AboutSection(safariURL: $safariURL)

                
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadCustomLists()
                await loadCacheStats()
            }
            .safariSheet(url: $safariURL)
            .alert("Clear Cache", isPresented: $showClearCacheAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) {
                    Task {
                        await TMDBService.shared.clearAllCache()
                        await loadCacheStats()
                    }
                }
            } message: {
                Text("This will clear all cached API responses and images. The app will reload data from TMDB.")
            }
        }
    }

    private func spoilerBinding(_ keyPath: WritableKeyPath<SpoilerSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.spoilers[keyPath: keyPath] },
            set: { store.spoilers[keyPath: keyPath] = $0 }
        )
    }

    private func loadCustomLists() async {
        guard let v4AccountId = authManager.v4AccountId else { return }
        isLoadingCustomLists = true
        customListsError = nil

        do {
            let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))

            // Sync with settings (handles deleted lists, adds new ones)
            store.discover.syncCustomLists(with: response.results)

            // Order lists according to settings
            let orderedIds = store.discover.customListIds
            customLists = orderedIds.compactMap { id in
                response.results.first { $0.id == id }
            }
        } catch {
            Log.data.error("Failed to load custom lists: \(error.localizedDescription)")
            customListsError = error.localizedDescription
        }

        isLoadingCustomLists = false
    }

    private func loadCacheStats() async {
        cacheSize = await CacheService.shared.getCacheSize()
        cacheStats = await CacheService.shared.getStats()
    }

    private func saveCacheConfig() {
        Task {
            await CacheService.shared.updateConfiguration(cacheConfig)
        }
    }
}

struct TimeIntervalPicker: View {
    let title: String
    @Binding var value: TimeInterval

    private let options: [(label: String, value: TimeInterval)] = [
        ("15 min", 900),
        ("30 min", 1800),
        ("1 hour", 3600),
        ("2 hours", 7200),
        ("6 hours", 21600),
        ("12 hours", 43200),
        ("24 hours", 86400)
    ]

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Menu {
                ForEach(options, id: \.value) { option in
                    Button {
                        value = option.value
                    } label: {
                        HStack {
                            Text(option.label)
                            if value == option.value {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Text(formatTimeInterval(value))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func formatTimeInterval(_ interval: TimeInterval) -> String {
        if let match = options.first(where: { $0.value == interval }) {
            return match.label
        }
        return "\(Int(interval / 60)) min"
    }
}

struct CustomListRow: View {
    let list: TMDBList
    let isEnabled: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack {
            Button {
                onToggle()
            } label: {
                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isEnabled ? .blue : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .foregroundStyle(isEnabled ? .primary : .secondary)
                Text(MediaFormat.itemCount(list.itemCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
        }
    }
}

struct DiscoverListRow: View {
    let list: DiscoverListDefinition
    let isEnabled: Bool
    let dateRange: DateRangeType?
    let onToggle: () -> Void
    let onDateRangeChange: (DateRangeType) -> Void

    var body: some View {
        HStack {
            Button {
                onToggle()
            } label: {
                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isEnabled ? .blue : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(list.title)
                    .foregroundStyle(isEnabled ? .primary : .secondary)

                if list.isDateConfigurable, let range = dateRange {
                    Text(range.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if list.isDateConfigurable {
                Menu {
                    let options = list.dateConfigType == .pastDays
                        ? DateRangeType.pastOptions
                        : DateRangeType.futureOptions
                    ForEach(options, id: \.self) { option in
                        Button {
                            onDateRangeChange(option)
                        } label: {
                            HStack {
                                Text(option.displayName)
                                if option == dateRange {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "calendar")
                        .foregroundStyle(.secondary)
                        .font(.body)
                }
                .buttonStyle(.plain)
            }

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
        }
    }
}

/// Version, where the data comes from (TMDB's required notice) and how keys are kept.
private struct AboutSection: View {
    @Binding var safariURL: URL?

    var body: some View {
        Section {
            LabeledContent("Version", value: AppVersion.text(Bundle.main.infoDictionary))
            linkRow("The Movie Database (TMDB)", url: AppVersion.tmdbURL)
            linkRow("Streaming availability by JustWatch", url: AppVersion.justWatchURL)
            Label("Your TMDB keys and sign-in stay in this device's Keychain. Recast has no analytics or tracking.",
                  systemImage: "lock.fill")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } header: {
            Text("About")
        } footer: {
            Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
        }
    }

    private func linkRow(_ title: String, url: URL) -> some View {
        Button {
            safariURL = url
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .tint(.primary)
        .accessibilityAddTraits(.isLink)
    }
}

enum AppVersion {
    static let tmdbURL = URL(string: "https://www.themoviedb.org")!
    static let justWatchURL = URL(string: "https://www.justwatch.com")!

    /// "1.0 (12)" from the app's Info.plist.
    static func text(_ info: [String: Any]?) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        guard let build = info?["CFBundleVersion"] as? String, !build.isEmpty else { return version }
        return "\(version) (\(build))"
    }
}
