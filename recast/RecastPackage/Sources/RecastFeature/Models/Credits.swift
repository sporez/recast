import Foundation

struct Credits: Codable, Sendable {
    let cast: [CastMember]
    let crew: [CrewMember]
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
}
