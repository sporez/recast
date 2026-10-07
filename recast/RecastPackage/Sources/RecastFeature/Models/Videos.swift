import Foundation

struct VideoResponse: Codable, Sendable {
    /// Absent when the videos come appended to a details response
    let id: Int?
    let results: [Video]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(Int.self, forKey: .id)
        results = try c.decodeIfPresent(LossyArray<Video>.self, forKey: .results)?.elements ?? []
    }
}

struct Video: Codable, Identifiable, Sendable {
    let id: String
    let key: String
    let name: String
    let site: String
    let type: String
    let official: Bool // Keep as Bool, but if it fails frequently we can make it optional. 
                       // Actually, let's make it Bool? for safety.
    let publishedAt: String?
    
    var isOfficial: Bool {
        return official
    }
    
    var youtubeURL: URL? {
        guard site == "YouTube" else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(key)")
    }
    
    var thumbnailURL: URL? {
        guard site == "YouTube" else { return nil }
        return URL(string: "https://img.youtube.com/vi/\(key)/mqdefault.jpg")
    }
    
    enum CodingKeys: String, CodingKey {
        case id, key, name, site, type, official
        case publishedAt = "published_at"
    }
    
    // Custom decoding to handle missing 'official' key if necessary
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        key = try container.decode(String.self, forKey: .key)
        name = try container.decode(String.self, forKey: .name)
        site = try container.decode(String.self, forKey: .site)
        type = try container.decode(String.self, forKey: .type)
        official = try container.decodeIfPresent(Bool.self, forKey: .official) ?? false
        publishedAt = try container.decodeIfPresent(String.self, forKey: .publishedAt)
    }
    
    // Memberwise init for testing if needed, or to satisfy compiler if strict
    init(id: String, key: String, name: String, site: String, type: String, official: Bool, publishedAt: String?) {
        self.id = id
        self.key = key
        self.name = name
        self.site = site
        self.type = type
        self.official = official
        self.publishedAt = publishedAt
    }
}

extension Video {
    /// YouTube videos ordered for display: trailers, then teasers, official first,
    /// newest first within each group.
    static func sortedForDisplay(_ videos: [Video]) -> [Video] {
        func score(_ video: Video) -> Int {
            var score = 0
            if video.type == "Trailer" { score += 10 }
            if video.type == "Teaser" { score += 5 }
            if video.official { score += 2 }
            return score
        }

        return videos
            .filter { $0.site == "YouTube" }
            .sorted { v1, v2 in
                let s1 = score(v1), s2 = score(v2)
                if s1 != s2 { return s1 > s2 }
                if let d1 = v1.publishedAt, let d2 = v2.publishedAt {
                    return d1 > d2
                }
                return v1.name < v2.name
            }
    }
}
