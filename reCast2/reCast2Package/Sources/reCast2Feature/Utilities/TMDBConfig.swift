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
    
    static let imageBaseURL = "https://image.tmdb.org/t/p/"
    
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
