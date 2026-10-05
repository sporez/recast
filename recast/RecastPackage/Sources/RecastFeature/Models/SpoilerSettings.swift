import Foundation

struct SpoilerSettings: Codable, Equatable {
    var hideCharacterNames: Bool = false
    var hideEpisodeCounts: Bool = false
    var hideEpisodeTitles: Bool = false
    var hideEpisodeThumbnails: Bool = false
    var hideSummaries: Bool = false
    
    init() {}

    // Missing keys fall back to defaults so adding a setting never resets the others
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hideCharacterNames = try c.decodeIfPresent(Bool.self, forKey: .hideCharacterNames) ?? false
        hideEpisodeCounts = try c.decodeIfPresent(Bool.self, forKey: .hideEpisodeCounts) ?? false
        hideEpisodeTitles = try c.decodeIfPresent(Bool.self, forKey: .hideEpisodeTitles) ?? false
        hideEpisodeThumbnails = try c.decodeIfPresent(Bool.self, forKey: .hideEpisodeThumbnails) ?? false
        hideSummaries = try c.decodeIfPresent(Bool.self, forKey: .hideSummaries) ?? false
    }

    // MARK: - Persistence
    
    static let key = "global_spoiler_settings"
    
    static func load(from defaults: UserDefaults = .standard) -> SpoilerSettings {
        guard let data = defaults.data(forKey: key) else {
            return SpoilerSettings()
        }
        
        do {
            return try JSONDecoder().decode(SpoilerSettings.self, from: data)
        } catch {
            Log.settings.error("Failed to decode global spoiler settings: \(error.localizedDescription)")
            return SpoilerSettings()
        }
    }
    
    func save(to defaults: UserDefaults = .standard) {
        do {
            let data = try JSONEncoder().encode(self)
            defaults.set(data, forKey: SpoilerSettings.key)
        } catch {
            Log.settings.error("Failed to encode global spoiler settings: \(error.localizedDescription)")
        }
    }
}
