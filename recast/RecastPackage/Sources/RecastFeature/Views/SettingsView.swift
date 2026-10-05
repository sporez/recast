import SwiftUI

struct SettingsView: View {
    @AppStorage("isCompactMode") private var isCompactMode = false
    @State private var discoverSettings: DiscoverSettings = DiscoverSettings.load()
    @State private var customLists: [TMDBList] = []
    @State private var isLoadingCustomLists = false
    @State private var customListsError: String?
    @StateObject private var authManager = AuthManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var showAdvancedSettings = false
    @State private var cacheConfig = CacheConfiguration.load()
    @State private var cacheSize: (memory: Int, disk: Int) = (0, 0)
    @State private var cacheStats = CacheService.CacheStats()
    @State private var showClearCacheAlert = false
    @State private var reorderTrigger = 0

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
                        get: { discoverSettings.showMovieDates },
                        set: { discoverSettings.showMovieDates = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Dates on TV Shows", isOn: Binding(
                        get: { discoverSettings.showTVDates },
                        set: { discoverSettings.showTVDates = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Ratings on Movies", isOn: Binding(
                        get: { discoverSettings.showMovieRatings },
                        set: { discoverSettings.showMovieRatings = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Ratings on TV Shows", isOn: Binding(
                        get: { discoverSettings.showTVRatings },
                        set: { discoverSettings.showTVRatings = $0; discoverSettings.save() }
                    ))
                } header: {
                    Text("Display Options")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Upcoming Popularity Threshold")
                            Spacer()
                            Text("\(Int(discoverSettings.upcomingPopularityThreshold))")
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(
                            value: Binding(
                                get: { discoverSettings.upcomingPopularityThreshold },
                                set: { discoverSettings.upcomingPopularityThreshold = $0; discoverSettings.save() }
                            ),
                            in: 0...100,
                            step: 1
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
                    Button {
                        showAdvancedSettings.toggle()
                    } label: {
                        HStack {
                            Text("Advanced")
                            Spacer()
                            Image(systemName: showAdvancedSettings ? "chevron.down" : "chevron.right")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    .foregroundStyle(.primary)

                    if showAdvancedSettings {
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
                                        }
                                    }

                                    ForEach(discoverSettings.allItemsOrdered(customLists: customLists)) { item in

                                        switch item {

                                        case .standard(let def):

                                            DiscoverListRow(

                                                list: def,

                                                isEnabled: discoverSettings.isEnabled(def.id),

                                                dateRange: discoverSettings.dateRange(for: def.id),

                                                onToggle: {

                                                    discoverSettings.toggle(def.id)

                                                    discoverSettings.save()

                                                },

                                                onDateRangeChange: { newRange in

                                                    discoverSettings.setDateRange(newRange, for: def.id)

                                                    discoverSettings.save()

                                                }

                                            )

                                        case .custom(let list):

                                            CustomListRow(

                                                list: list,

                                                isEnabled: discoverSettings.isCustomListEnabled(list.id),

                                                onToggle: {

                                                    discoverSettings.toggleCustomList(list.id)

                                                    discoverSettings.save()

                                                }

                                            )

                                        }

                                    }

                                    .onMove { from, to in
                                        discoverSettings.move(fromOffsets: from, toOffset: to)
                                        discoverSettings.save()
                                        reorderTrigger += 1
                                    }
                                    .sensoryFeedback(.impact(weight: .medium), trigger: reorderTrigger)

                                } header: {

                                    Text("Lists")

                                } footer: {

                                    Text("Toggle lists on/off, drag to reorder, and tap the calendar icon to adjust date ranges.")

                                }

                                .environment(\.editMode, .constant(.active))

                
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

    private func loadCustomLists() async {
        guard let v4AccountId = authManager.v4AccountId else { return }
        isLoadingCustomLists = true
        customListsError = nil

        do {
            let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))

            // Sync with settings (handles deleted lists, adds new ones)
            discoverSettings.syncCustomLists(with: response.results)
            discoverSettings.save()

            // Order lists according to settings
            let orderedIds = discoverSettings.customListIds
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
                Text("\(list.itemCount) items")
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
                        .foregroundStyle(.blue)
                        .font(.body)
                }
                .buttonStyle(.plain)
            }

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
        }
    }
}
