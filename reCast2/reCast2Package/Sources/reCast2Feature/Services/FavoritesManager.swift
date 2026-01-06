import Foundation
import SwiftUI
import Combine

struct FavoriteItem: Codable, Identifiable, Hashable {
    let id: Int
    let type: MediaType
    let title: String
    let posterPath: String?
    let voteAverage: Double
    let releaseDate: String?
    
    // Composite ID for Hashable/Identifiable uniqueness across types
    var uid: String { "\(type.rawValue)-\(id)" }
}

@MainActor
class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()
    
    @Published private(set) var favorites: [FavoriteItem] = []
    
    private let key = "favorites_list"
    
    private init() {
        load()
    }
    
    func toggle(_ item: FavoriteItem) {
        if isFavorite(id: item.id, type: item.type) {
            remove(id: item.id, type: item.type)
        } else {
            add(item)
        }
    }
    
    func add(_ item: FavoriteItem) {
        guard !isFavorite(id: item.id, type: item.type) else { return }
        favorites.append(item)
        save()
    }
    
    func remove(id: Int, type: MediaType) {
        favorites.removeAll { $0.id == id && $0.type == type }
        save()
    }
    
    func isFavorite(id: Int, type: MediaType) -> Bool {
        return favorites.contains { $0.id == id && $0.type == type }
    }
    
    private func save() {
        if let encoded = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([FavoriteItem].self, from: data) {
            favorites = decoded
        }
    }
}
