import CryptoKit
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
        case .paged(let base, _):
            return ttl(for: base)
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
        case .movieDetails, .tvDetails, .tvSeasonDetails, .personDetails, .collection,
             .movieDetailsInEnglish, .tvDetailsInEnglish:
            return detailsTTL
        case .similarMovies, .similarTV, .movieRecommendations, .tvRecommendations:
            return discoverTTL
        case .watchProviders:
            return detailsTTL
        case .personCombinedCredits:
            return detailsTTL
        case .search, .searchMovies, .searchTV, .searchPeople:
            return searchTTL
        case .configuration, .movieGenres, .tvGenres:
            return 259200 // 3 days
        // User-specific data
        case .accountFavoriteMovies, .accountFavoriteTV, .accountWatchlistMovies, .accountWatchlistTV,
             .accountLists, .v4AccountLists, .v4ListDetails, .v3ListDetails, .v4Favorites, .v4Watchlist:
            return userTTL
        // Actions/Updates (Never cache)
        case .v3AddToList, .markFavorite, .addToWatchlist,
             .rateMovie, .rateTV, .accountStatesMovie, .accountStatesTV,
             .v4UpdateItems, .v4RemoveItems, .v4ListItemStatus, .v4CreateList, .v4DeleteList, .v4UpdateList, .authentication:
            return 0
        }
    }
}

// MARK: - Cache Scope

/// Groups cached endpoints so related entries can be invalidated together.
/// Each scope is stored in its own subdirectory on disk.
enum CacheScope: String, CaseIterable, Sendable {
    /// Account-specific data (favorites, watchlists, lists)
    case user
    /// Discover feeds (trending, popular, now playing, etc.)
    case discover
    /// Everything else: details, credits, search, configuration
    case content
}

extension TMDBEndpoint {
    var cacheScope: CacheScope {
        switch self {
        case .paged(let base, _):
            return base.cacheScope
        case .accountFavoriteMovies, .accountFavoriteTV, .accountWatchlistMovies, .accountWatchlistTV,
             .accountLists, .v4AccountLists, .v4ListDetails, .v3ListDetails, .v4Favorites, .v4Watchlist,
             .v3AddToList, .markFavorite, .addToWatchlist, .rateMovie, .rateTV,
             .accountStatesMovie, .accountStatesTV,
             .v4UpdateItems, .v4RemoveItems, .v4ListItemStatus, .v4CreateList, .v4DeleteList, .v4UpdateList:
            return .user
        case .trendingMovies, .trendingTV, .popularMovies, .popularTV, .topRatedMovies, .topRatedTV,
             .nowPlayingMovies, .upcomingMovies, .onTheAirTV, .airingTodayTV, .discoverMovies, .discoverTV:
            return .discover
        default:
            return .content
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

private struct MemoryEntry {
    let entry: CacheEntry
    let scope: CacheScope
    var lastAccess = Date()
}

// MARK: - Cache Service

actor CacheService {
    static let shared = CacheService()

    private var memoryCache: [String: MemoryEntry] = [:]
    private var configuration: CacheConfiguration
    private let diskCacheURL: URL
    private var cacheStats = CacheStats()
    private var writesSinceDiskCheck = 0

    /// Expired entries are kept this long so they can be shown when offline.
    static let staleRetention: TimeInterval = 7 * 24 * 3600
    private static let diskCheckInterval = 25

    // Binary plists store Data natively; JSON would base64 it (~33% larger)
    private static let diskEncoder: PropertyListEncoder = {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return encoder
    }()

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
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.init(directory: cacheDir.appendingPathComponent("TMDBCache", isDirectory: true),
                  configuration: CacheConfiguration.load())
    }

    init(directory: URL, configuration: CacheConfiguration) {
        self.configuration = configuration
        self.diskCacheURL = directory

        // Entries from before scoped storage used base64 filenames at the top level; drop them.
        if let legacyFiles = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey]) {
            for file in legacyFiles where (try? file.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory != true {
                try? FileManager.default.removeItem(at: file)
            }
        }
        for scope in CacheScope.allCases {
            try? FileManager.default.createDirectory(at: directory.appendingPathComponent(scope.rawValue, isDirectory: true),
                                                     withIntermediateDirectories: true)
        }

        Task {
            await cleanupExpiredEntries()
        }
    }

    // MARK: - Cache Operations

    /// - Parameter allowExpired: Return an entry past its TTL (used as an offline fallback).
    func get<T: Codable & Sendable>(_ endpoint: TMDBEndpoint, allowExpired: Bool = false) async -> T? {
        let key = Self.cacheKey(for: endpoint)
        let ttl = configuration.ttl(for: endpoint)

        // Don't cache if TTL is 0
        guard ttl > 0 else { return nil }

        // Check memory cache first
        if var cached = memoryCache[key], allowExpired || !cached.entry.isExpired {
            if let decoded = try? JSONDecoder().decode(T.self, from: cached.entry.data) {
                cached.lastAccess = Date()
                memoryCache[key] = cached
                cacheStats.hits += 1
                return decoded
            }
        }

        // Check disk cache
        let fileURL = fileURL(forKey: key, scope: endpoint.cacheScope)
        if let entry = readEntry(at: fileURL), allowExpired || !entry.isExpired {
            if let decoded = try? JSONDecoder().decode(T.self, from: entry.data) {
                // Restore to memory cache
                memoryCache[key] = MemoryEntry(entry: entry, scope: endpoint.cacheScope)
                cacheStats.diskReads += 1
                cacheStats.hits += 1
                return decoded
            }
        }

        cacheStats.misses += 1
        return nil
    }

    func set<T: Codable & Sendable>(_ value: T, for endpoint: TMDBEndpoint) async {
        let key = Self.cacheKey(for: endpoint)
        let ttl = configuration.ttl(for: endpoint)

        // Don't cache if TTL is 0
        guard ttl > 0 else { return }

        guard let data = try? JSONEncoder().encode(value) else { return }

        let entry = CacheEntry(data: data, timestamp: Date(), ttl: ttl)
        memoryCache[key] = MemoryEntry(entry: entry, scope: endpoint.cacheScope)

        // Written on the actor so a later invalidate can't be overtaken by a pending write
        if let entryData = try? Self.diskEncoder.encode(entry),
           (try? entryData.write(to: fileURL(forKey: key, scope: endpoint.cacheScope), options: .atomic)) != nil {
            cacheStats.diskWrites += 1
            writesSinceDiskCheck += 1
        }

        enforceMemoryLimit()
        if writesSinceDiskCheck >= Self.diskCheckInterval {
            writesSinceDiskCheck = 0
            await enforceDiskLimit()
        }
    }

    // MARK: - Cache Invalidation

    func invalidate(_ endpoint: TMDBEndpoint) async {
        let key = Self.cacheKey(for: endpoint)
        memoryCache.removeValue(forKey: key)
        try? FileManager.default.removeItem(at: fileURL(forKey: key, scope: endpoint.cacheScope))
    }

    func invalidate(scope: CacheScope) async {
        memoryCache = memoryCache.filter { $0.value.scope != scope }
        let directory = diskCacheURL.appendingPathComponent(scope.rawValue, isDirectory: true)
        try? FileManager.default.removeItem(at: directory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func invalidateAll() async {
        for scope in CacheScope.allCases {
            await invalidate(scope: scope)
        }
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
        let memorySize = memoryCache.values.reduce(0) { $0 + $1.entry.data.count }
        let diskSize = await getDiskCacheSize()
        return (memorySize, diskSize)
    }

    // MARK: - Private Helpers

    /// Readable key identifying an endpoint's response. Credentials are excluded so they never reach disk.
    static func cacheKey(for endpoint: TMDBEndpoint) -> String {
        var key = endpoint.path
        // Language and region are part of the key, so changing them doesn't serve old copies
        let queryItems = (endpoint.queryItems + endpoint.localeQueryItems).filter { !excludedQueryNames.contains($0.name) }
        if !queryItems.isEmpty {
            let queryString = queryItems
                .sorted { $0.name < $1.name }
                .map { "\($0.name)=\($0.value ?? "")" }
                .joined(separator: "&")
            key += "?\(queryString)"
        }
        return key
    }

    private static let excludedQueryNames: Set<String> = ["api_key", "session_id"]

    /// Hashed so arbitrarily long keys (e.g. search queries) stay within filename limits.
    static func fileName(forKey key: String) -> String {
        SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func fileURL(forKey key: String, scope: CacheScope) -> URL {
        diskCacheURL
            .appendingPathComponent(scope.rawValue, isDirectory: true)
            .appendingPathComponent(Self.fileName(forKey: key))
    }

    /// Reads a disk entry, deleting files that can't be decoded (e.g. an older format).
    private func readEntry(at fileURL: URL) -> CacheEntry? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        guard let entry = try? PropertyListDecoder().decode(CacheEntry.self, from: data) else {
            try? FileManager.default.removeItem(at: fileURL)
            return nil
        }
        return entry
    }

    private func cacheFiles(includingPropertiesForKeys keys: [URLResourceKey]) -> [URL] {
        CacheScope.allCases.flatMap { scope in
            (try? FileManager.default.contentsOfDirectory(
                at: diskCacheURL.appendingPathComponent(scope.rawValue, isDirectory: true),
                includingPropertiesForKeys: keys)) ?? []
        }
    }

    private func enforceMemoryLimit() {
        let currentSize = memoryCache.values.reduce(0) { $0 + $1.entry.data.count }

        if currentSize > configuration.maxMemoryCacheSize {
            // Remove least recently used entries until we're under the limit
            let sorted = memoryCache.sorted { $0.value.lastAccess < $1.value.lastAccess }
            var removed = 0

            for (key, cached) in sorted {
                memoryCache.removeValue(forKey: key)
                removed += cached.entry.data.count

                if currentSize - removed <= configuration.maxMemoryCacheSize {
                    break
                }
            }
        }
    }

    private func cleanupExpiredEntries() async {
        // Clean memory cache
        let expiredKeys = memoryCache.filter { isPastRetention($0.value.entry) }.map { $0.key }
        for key in expiredKeys {
            memoryCache.removeValue(forKey: key)
        }

        // Clean disk cache
        for file in cacheFiles(includingPropertiesForKeys: []) {
            if let entry = readEntry(at: file), isPastRetention(entry) {
                try? FileManager.default.removeItem(at: file)
            }
        }

        // Enforce disk size limit
        await enforceDiskLimit()
    }

    private func isPastRetention(_ entry: CacheEntry) -> Bool {
        Date().timeIntervalSince(entry.timestamp) > entry.ttl + Self.staleRetention
    }

    private func enforceDiskLimit() async {
        let diskSize = await getDiskCacheSize()

        if diskSize > configuration.maxDiskCacheSize {
            let files = cacheFiles(includingPropertiesForKeys: [.contentModificationDateKey])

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
        cacheFiles(includingPropertiesForKeys: [.fileSizeKey]).reduce(0) { total, file in
            let fileSize = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            return total + fileSize
        }
    }
}
