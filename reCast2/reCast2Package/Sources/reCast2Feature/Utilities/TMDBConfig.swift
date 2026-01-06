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
    
    static let imageBaseURL = "https://image.tmdb.org/t/p/"
    
    // Helper to get image URL with size
    static func imageURL(path: String?, size: ImageSize = .w500) -> URL? {
        guard let path = path else { return nil }
        return URL(string: "\(imageBaseURL)\(size.rawValue)\(path)")
    }
    
    enum ImageSize: String {
        case w92, w154, w185, w342, w500, w780, original
    }
}
