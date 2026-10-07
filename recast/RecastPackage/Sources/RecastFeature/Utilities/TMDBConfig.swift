import Foundation
import Synchronization

struct TMDBConfig {
    // Credentials are entered by the user in Settings and stored in the Keychain.
    private static let keyStorageKey = "tmdb_api_key"
    private static let v4TokenKey = "tmdb_v4_token"
    private static let keychain = KeychainHelper()
    private static let keychainAccount = "tmdb"
    /// Avoids a Keychain round trip on every request
    private static let credentialCache = Mutex<[String: String]>([:])

    static var apiKey: String {
        get { uiTestAPIKey ?? credential(for: keyStorageKey) }
        set { setCredential(newValue, for: keyStorageKey) }
    }

    static var v4AccessToken: String {
        get { credential(for: v4TokenKey) }
        set { setCredential(newValue, for: v4TokenKey) }
    }

    private static func credential(for key: String) -> String {
        if let cached = credentialCache.withLock({ $0[key] }) {
            return cached
        }

        var value = keychain.read(service: key, account: keychainAccount) ?? ""

        // One-time move from UserDefaults, where earlier versions stored credentials
        if value.isEmpty, let legacy = legacyCredential(for: key, in: .standard, domainName: Bundle.main.bundleIdentifier) {
            value = legacy
            if keychain.save(legacy, service: key, account: keychainAccount) {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }

        // Don't remember "missing": the read may have failed transiently (e.g. before first unlock)
        if !value.isEmpty {
            credentialCache.withLock { $0[key] = value }
        }
        return value
    }

    /// A credential saved by an earlier version in UserDefaults, if any. Only the app's own
    /// saved domain counts: a `-tmdb_api_key` launch argument would otherwise be copied into
    /// the Keychain for good.
    static func legacyCredential(for key: String, in defaults: UserDefaults, domainName: String?) -> String? {
        guard let domainName,
              let legacy = defaults.persistentDomain(forName: domainName)?[key] as? String,
              !legacy.isEmpty else { return nil }
        return legacy
    }

    /// UI tests pass `-uitest-api-key <value>` to skip setup. It is used for that launch only
    /// and never saved.
    private static var uiTestAPIKey: String? {
        #if DEBUG
        let value = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["uitest-api-key"] as? String
        return value?.isEmpty == false ? value : nil
        #else
        return nil
        #endif
    }

    private static func setCredential(_ value: String, for key: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            keychain.delete(service: key, account: keychainAccount)
            UserDefaults.standard.removeObject(forKey: key)
        } else if keychain.save(trimmed, service: key, account: keychainAccount) {
            UserDefaults.standard.removeObject(forKey: key)
        } else {
            // Better than losing what the user typed; it moves to the Keychain on a later launch
            UserDefaults.standard.set(trimmed, forKey: key)
        }
        credentialCache.withLock { $0[key] = trimmed }
    }

    /// Either credential is enough to browse: the read token works for v3 requests too.
    static var hasCredentials: Bool {
        hasCredentials(apiKey: apiKey, readToken: v4AccessToken)
    }

    static func hasCredentials(apiKey: String, readToken: String) -> Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !readToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Where to get a free API key and read access token.
    static let apiSettingsURL = URL(string: "https://www.themoviedb.org/settings/api")!

    static let apiBaseURL = "https://api.themoviedb.org"
    
    private static let imageBaseURLStorageKey = "tmdb_image_base_url"
    static var dynamicImageBaseURL: String? {
        get {
            UserDefaults.standard.string(forKey: imageBaseURLStorageKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: imageBaseURLStorageKey)
        }
    }
    
    static var imageBaseURL: String {
        // 1. Prefer dynamically fetched configuration
        if let dynamic = dynamicImageBaseURL, !dynamic.isEmpty {
            return dynamic
        }
        
        // 2. Fallback logic
        return "https://image.tmdb.org/t/p/"
    }

    // Helper to get image URL with size
    static func imageURL(path: String?, size: ImageSize = .w500) -> URL? {
        guard let path = path, !path.isEmpty else { return nil }
        let pathWithSlash = path.hasPrefix("/") ? path : "/\(path)"
        return URL(string: "\(imageBaseURL)\(size.rawValue)\(pathWithSlash)")
    }
    
    /// Public TMDB page for sharing.
    static func webURL(for type: MediaType, id: Int) -> URL {
        let path = type == .tv ? "tv" : "movie"
        return URL(string: "https://www.themoviedb.org/\(path)/\(id)")!
    }

    enum ImageSize: String {
        case w92, w154, w185, w342, w500, w780, w1280, original
    }
}
