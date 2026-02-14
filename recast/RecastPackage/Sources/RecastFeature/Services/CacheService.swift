import Foundation

// MARK: - Cache Configuration

struct CacheConfiguration: Codable, Sendable {
    var trendingTTL: TimeInterval = 3600 // 1 hour
    var popularTTL: TimeInterval = 21600 // 6 hours
    var discoverTTL: TimeInterval = 7200 // 2 hours
    var detailsTTL: TimeInterval = 86400 // 24 hours
    var searchTTL: TimeInterval = 900 // 15 minutes
    var userTTL: TimeInterval = 300 // 5 minutes

    var maxMemoryCacheSize: Int = 50 * 1024 * 1024 // 50MB
    var maxDiskCacheSize: Int = 200 * 1024 * 1024 // 200MB

    static let key = "cache_configuration"

    static func load() -> CacheConfiguration {
        guard let data = UserDefaults.standard.data(forKey: key),
              let config = try? JSONDecoder().decode(CacheConfiguration.self, from: data) else {
            return CacheConfiguration()
        }
        return config
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: CacheConfiguration.key)
        }
    }

    func ttl(for endpoint: TMDBEndpoint) -> TimeInterval {
        switch endpoint {
        case .trendingMovies, .trendingTV:
            return trendingTTL
        case .popularMovies, .popularTV:
            return popularTTL
        case .topRatedMovies, .topRatedTV:
            return popularTTL
        case .discoverMovies, .discoverTV:
            return discoverTTL
        case .nowPlayingMovies, .upcomingMovies, .onTheAirTV, .airingTodayTV:
            return discoverTTL
        case .movieDetails, .tvDetails, .tvSeasonDetails, .personDetails:
            return detailsTTL
        case .movieCredits, .tvCredits, .tvAggregateCredits, .tvExternalIds:
            return detailsTTL
        case .movieVideos, .tvVideos:
            return detailsTTL
        case .similarMovies, .similarTV, .movieRecommendations, .tvRecommendations:
            return discoverTTL
        case .watchProviders:
            return detailsTTL
        case .personCombinedCredits:
            return detailsTTL
        case .search:
            return searchTTL
        case .configuration:
            return 259200 // 3 days
        // User-specific data
        case .accountFavoriteMovies, .accountFavoriteTV, .accountWatchlistMovies, .accountWatchlistTV,
             .accountLists, .v4AccountLists, .v4ListDetails, .v3ListDetails, .v4Favorites, .v4Watchlist:
            return userTTL
        // Actions/Updates (Never cache)
        case .v3AddToList, .markFavorite, .addToWatchlist,
             .rateMovie, .rateTV, .accountStatesMovie, .accountStatesTV,
             .v4UpdateItems, .v4RemoveItems, .v4ListItemStatus, .v4CreateList, .v4DeleteList:
            return 0
        }
    }
}

// MARK: - Cache Entry

private struct CacheEntry: Codable {
    let data: Data
    let timestamp: Date
    let ttl: TimeInterval

    var isExpired: Bool {
        Date().timeIntervalSince(timestamp) > ttl
    }
}

// MARK: - Cache Service

actor CacheService {
    static let shared = CacheService()

    private var memoryCache: [String: CacheEntry] = [:]
    private var configuration: CacheConfiguration
    private let diskCacheURL: URL
    private var cacheStats = CacheStats()

    struct CacheStats: Sendable {
        var hits: Int = 0
        var misses: Int = 0
        var diskWrites: Int = 0
        var diskReads: Int = 0

        var hitRate: Double {
            let total = hits + misses
            return total > 0 ? Double(hits) / Double(total) : 0
        }
    }

    private init() {
        self.configuration = CacheConfiguration.load()

        // Create cache directory
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.diskCacheURL = cacheDir.appendingPathComponent("TMDBCache", isDirectory: true)

        // Create directory if needed
        try? FileManager.default.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)

        // Clean up expired entries on init
        Task {
            await cleanupExpiredEntries()
        }
    }

    // MARK: - Cache Operations

    func get<T: Codable & Sendable>(_ endpoint: TMDBEndpoint) async -> T? {
        let key = cacheKey(for: endpoint)
        let ttl = configuration.ttl(for: endpoint)

        // Don't cache if TTL is 0
        guard ttl > 0 else { return nil }

        // Check memory cache first
        if let entry = memoryCache[key], !entry.isExpired {
            if let decoded = try? JSONDecoder().decode(T.self, from: entry.data) {
                cacheStats.hits += 1
                return decoded
            }
        }

        // Check disk cache
        let fileURL = diskCacheURL.appendingPathComponent(key)
        if let data = try? Data(contentsOf: fileURL),
           let entry = try? JSONDecoder().decode(CacheEntry.self, from: data),
           !entry.isExpired {
            if let decoded = try? JSONDecoder().decode(T.self, from: entry.data) {
                // Restore to memory cache
                memoryCache[key] = entry
                cacheStats.diskReads += 1
                cacheStats.hits += 1
                return decoded
            }
        }

        cacheStats.misses += 1
        return nil
    }

    func set<T: Codable & Sendable>(_ value: T, for endpoint: TMDBEndpoint) async {
        let key = cacheKey(for: endpoint)
        let ttl = configuration.ttl(for: endpoint)

        // Don't cache if TTL is 0
        guard ttl > 0 else { return }

        guard let data = try? JSONEncoder().encode(value) else { return }

        let entry = CacheEntry(data: data, timestamp: Date(), ttl: ttl)

        // Store in memory
        memoryCache[key] = entry

        // Store on disk asynchronously
        Task.detached(priority: .utility) { [diskCacheURL] in
            let fileURL = diskCacheURL.appendingPathComponent(key)
            if let entryData = try? JSONEncoder().encode(entry) {
                try? entryData.write(to: fileURL)
            }
        }
        cacheStats.diskWrites += 1

        // Check memory cache size
        await enforceMemoryLimit()
    }

    // MARK: - Cache Invalidation

    func invalidate(_ endpoint: TMDBEndpoint) async {
        let key = cacheKey(for: endpoint)
        memoryCache.removeValue(forKey: key)

        let fileURL = diskCacheURL.appendingPathComponent(key)
        try? FileManager.default.removeItem(at: fileURL)
    }

    func invalidatePattern(_ pattern: String) async {
        // Invalidate all keys matching pattern (e.g., "account" for all account endpoints)
        let matchingKeys = memoryCache.keys.filter { $0.contains(pattern) }
        for key in matchingKeys {
            memoryCache.removeValue(forKey: key)
            let fileURL = diskCacheURL.appendingPathComponent(key)
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    func invalidateAll() async {
        memoryCache.removeAll()
        try? FileManager.default.removeItem(at: diskCacheURL)
        try? FileManager.default.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)
        cacheStats = CacheStats()
    }

    // MARK: - Cache Management

    func updateConfiguration(_ config: CacheConfiguration) async {
        self.configuration = config
        config.save()
    }

    func getConfiguration() -> CacheConfiguration {
        configuration
    }

    func getStats() -> CacheStats {
        cacheStats
    }

    func getCacheSize() async -> (memory: Int, disk: Int) {
        let memorySize = memoryCache.values.reduce(0) { $0 + $1.data.count }
        let diskSize = await getDiskCacheSize()
        return (memorySize, diskSize)
    }

    // MARK: - Private Helpers

    private func cacheKey(for endpoint: TMDBEndpoint) -> String {
        // Create a unique key based on endpoint path and query items
        var key = endpoint.path
        if !endpoint.queryItems.isEmpty {
            let queryString = endpoint.queryItems
                .sorted { $0.name < $1.name }
                .map { "\($0.name)=\($0.value ?? "")" }
                .joined(separator: "&")
            key += "?\(queryString)"
        }
        // Hash for cleaner filenames
        return key.data(using: .utf8)!.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
    }

    private func enforceMemoryLimit() async {
        let currentSize = memoryCache.values.reduce(0) { $0 + $1.data.count }

        if currentSize > configuration.maxMemoryCacheSize {
            // Remove oldest entries until we're under the limit
            let sorted = memoryCache.sorted { $0.value.timestamp < $1.value.timestamp }
            var removed = 0

            for (key, entry) in sorted {
                memoryCache.removeValue(forKey: key)
                removed += entry.data.count

                if currentSize - removed <= configuration.maxMemoryCacheSize {
                    break
                }
            }
        }
    }

    private func cleanupExpiredEntries() async {
        // Clean memory cache
        let expiredKeys = memoryCache.filter { $0.value.isExpired }.map { $0.key }
        for key in expiredKeys {
            memoryCache.removeValue(forKey: key)
        }

        // Clean disk cache
        guard let files = try? FileManager.default.contentsOfDirectory(at: diskCacheURL, includingPropertiesForKeys: nil) else {
            return
        }

        for file in files {
            if let data = try? Data(contentsOf: file),
               let entry = try? JSONDecoder().decode(CacheEntry.self, from: data),
               entry.isExpired {
                try? FileManager.default.removeItem(at: file)
            }
        }

        // Enforce disk size limit
        await enforceDiskLimit()
    }

    private func enforceDiskLimit() async {
        let diskSize = await getDiskCacheSize()

        if diskSize > configuration.maxDiskCacheSize {
            guard let files = try? FileManager.default.contentsOfDirectory(at: diskCacheURL, includingPropertiesForKeys: [.contentModificationDateKey]) else {
                return
            }

            // Sort by modification date (oldest first)
            let sortedFiles = files.sorted { file1, file2 in
                let date1 = (try? file1.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                let date2 = (try? file2.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                return date1 < date2
            }

            var currentSize = diskSize
            for file in sortedFiles {
                guard currentSize > configuration.maxDiskCacheSize else { break }

                if let fileSize = try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int {
                    try? FileManager.default.removeItem(at: file)
                    currentSize -= fileSize
                }
            }
        }
    }

    private func getDiskCacheSize() async -> Int {
        guard let files = try? FileManager.default.contentsOfDirectory(at: diskCacheURL, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }

        return files.reduce(0) { total, file in
            let fileSize = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            return total + fileSize
        }
    }
}
