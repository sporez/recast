import Foundation

struct TMDBConfig {
    // In a real app, this should be obfuscated or fetched securely.
    // We will allow the user to input this in the Settings view.
    private static let keyStorageKey = "tmdb_api_key"
    
    static var apiKey: String {
        get {
            UserDefaults.standard.string(forKey: keyStorageKey) ?? ""
        }
        set {
            UserDefaults.standard.set(newValue, forKey: keyStorageKey)
        }
    }
    
    private static let v4TokenKey = "tmdb_v4_token"
    static var v4AccessToken: String {
        get {
            UserDefaults.standard.string(forKey: v4TokenKey) ?? ""
        }
        set {
            UserDefaults.standard.set(newValue, forKey: v4TokenKey)
        }
    }
    
    private static let baseURLStorageKey = "tmdb_api_base_url"
    static var apiBaseURL: String {
        get {
            UserDefaults.standard.string(forKey: baseURLStorageKey) ?? "https://api.themoviedb.org"
        }
        set {
            // Ensure no trailing slash
            let url = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalUrl = url.hasSuffix("/") ? String(url.dropLast()) : url
            UserDefaults.standard.set(finalUrl, forKey: baseURLStorageKey)
        }
    }
    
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
        let base = apiBaseURL
        if base.contains("themoviedb.org") {
            return "https://image.tmdb.org/t/p/"
        } else {
            // For custom proxies, assume they handle images at /t/p/
            return "\(base)/t/p/"
        }
    }
    
    // Helper to get image URL with size
    static func imageURL(path: String?, size: ImageSize = .w500) -> URL? {
        guard let path = path, !path.isEmpty else { return nil }
        let pathWithSlash = path.hasPrefix("/") ? path : "/\(path)"
        return URL(string: "\(imageBaseURL)\(size.rawValue)\(pathWithSlash)")
    }
    
    enum ImageSize: String {
        case w92, w154, w185, w342, w500, w780, original
    }
}
