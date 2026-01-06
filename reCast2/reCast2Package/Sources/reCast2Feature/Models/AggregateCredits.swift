import Foundation

struct AggregateCredits: Codable, Sendable {
    let cast: [AggregateCastMember]
    let crew: [AggregateCrewMember]
}

struct AggregateCastMember: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let roles: [AggregateRole]?
    let totalEpisodeCount: Int
    let profilePath: String?
    let order: Int
    
    // Helper to flatten character name
    var characterName: String {
        roles?.first?.character ?? ""
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, roles, order
        case totalEpisodeCount = "total_episode_count"
        case profilePath = "profile_path"
    }
}

struct AggregateRole: Codable, Sendable {
    let creditId: String
    let character: String
    let episodeCount: Int
    
    enum CodingKeys: String, CodingKey {
        case creditId = "credit_id"
        case character
        case episodeCount = "episode_count"
    }
}

struct AggregateCrewMember: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let jobs: [AggregateJob]?
    let totalEpisodeCount: Int
    let profilePath: String?
    
    var jobTitle: String {
        jobs?.first?.job ?? ""
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, jobs
        case totalEpisodeCount = "total_episode_count"
        case profilePath = "profile_path"
    }
}

struct AggregateJob: Codable, Sendable {
    let creditId: String
    let job: String
    let episodeCount: Int
    
    enum CodingKeys: String, CodingKey {
        case creditId = "credit_id"
        case job
        case episodeCount = "episode_count"
    }
}
