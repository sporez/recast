import Foundation

struct ExternalIds: Codable, Sendable {
    let imdbId: String?
    let wikidataId: String?
    let facebookId: String?
    let instagramId: String?
    let twitterId: String?
    
    enum CodingKeys: String, CodingKey {
        case imdbId = "imdb_id"
        case wikidataId = "wikidata_id"
        case facebookId = "facebook_id"
        case instagramId = "instagram_id"
        case twitterId = "twitter_id"
    }
}
