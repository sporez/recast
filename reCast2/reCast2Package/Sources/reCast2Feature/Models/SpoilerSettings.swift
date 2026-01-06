import Foundation

struct SpoilerSettings: Codable, Equatable {
    var hideCharacterNames: Bool = false
    var hideEpisodeCounts: Bool = false
    var hideEpisodeTitles: Bool = false
    var hideEpisodeThumbnails: Bool = false
    var hideSummaries: Bool = false
    
    // MARK: - Persistence
    
    private static let key = "global_spoiler_settings"
    
    static func load() -> SpoilerSettings {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return SpoilerSettings()
        }
        
        do {
            return try JSONDecoder().decode(SpoilerSettings.self, from: data)
        } catch {
            print("Failed to decode global spoiler settings: \(error)")
            return SpoilerSettings()
        }
    }
    
    func save() {
        do {
            let data = try JSONEncoder().encode(self)
            UserDefaults.standard.set(data, forKey: SpoilerSettings.key)
            UserDefaults.standard.synchronize() 
        } catch {
            print("Failed to encode global spoiler settings: \(error)")
        }
    }
}
