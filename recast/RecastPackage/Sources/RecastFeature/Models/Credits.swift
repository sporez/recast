import Foundation

struct Credits: Codable, Sendable {
    let cast: [CastMember]
    let crew: [CrewMember]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cast = try c.decodeIfPresent(LossyArray<CastMember>.self, forKey: .cast)?.elements ?? []
        crew = try c.decodeIfPresent(LossyArray<CrewMember>.self, forKey: .crew)?.elements ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case cast, crew
    }
}

struct CastMember: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let character: String?
    let roles: [Role]?
    let totalEpisodeCount: Int?
    let profilePath: String?
    let order: Int?
    
    var displayRole: String {
        if let character = character, !character.isEmpty {
            return character
        }
        if let roles = roles, let firstRole = roles.first {
            return firstRole.character
        }
        return ""
    }
    
    var episodeCount: Int {
        if let count = totalEpisodeCount {
            return count
        }
        if let roles = roles {
            return roles.reduce(0) { $0 + $1.episodeCount }
        }
        return 0
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, character, roles, order
        case profilePath = "profile_path"
        case totalEpisodeCount = "total_episode_count"
    }
}

struct Role: Codable, Sendable {
    let creditId: String
    let character: String
    let episodeCount: Int
    
    enum CodingKeys: String, CodingKey {
        case creditId = "credit_id"
        case character
        case episodeCount = "episode_count"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creditId = try c.decodeIfPresent(String.self, forKey: .creditId) ?? ""
        character = try c.decodeIfPresent(String.self, forKey: .character) ?? ""
        episodeCount = try c.decodeIfPresent(Int.self, forKey: .episodeCount) ?? 0
    }
}

struct CrewMember: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let job: String?
    let jobs: [Job]?
    let department: String
    let profilePath: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, job, jobs, department
        case profilePath = "profile_path"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        job = try c.decodeIfPresent(String.self, forKey: .job)
        jobs = try c.decodeIfPresent([Job].self, forKey: .jobs)
        department = try c.decodeIfPresent(String.self, forKey: .department) ?? ""
        profilePath = try c.decodeIfPresent(String.self, forKey: .profilePath)
    }
}

extension [CrewMember] {
    /// Everyone credited as Director, in credit order (co-directed films have several).
    var directors: [CrewMember] {
        filter { $0.job == "Director" }
    }
}

struct Job: Codable, Sendable {
    let creditId: String
    let job: String
    let episodeCount: Int
    
    enum CodingKeys: String, CodingKey {
        case creditId = "credit_id"
        case job
        case episodeCount = "episode_count"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        creditId = try c.decodeIfPresent(String.self, forKey: .creditId) ?? ""
        job = try c.decodeIfPresent(String.self, forKey: .job) ?? ""
        episodeCount = try c.decodeIfPresent(Int.self, forKey: .episodeCount) ?? 0
    }
}
