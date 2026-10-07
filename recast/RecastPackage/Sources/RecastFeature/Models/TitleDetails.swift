import Foundation

/// A movie's details with the sections appended by `append_to_response`. Each appended
/// section is optional and decoded on its own, so one malformed section can't blank the page.
struct MovieDetailsBundle: Codable, Sendable {
    let movie: Movie
    let credits: Credits?
    let videos: VideoResponse?
    let recommendations: TMDBResponse<Movie>?
    let similar: TMDBResponse<Movie>?
    let watchProviders: WatchProviderResponse?
    let externalIds: ExternalIds?
    let releaseDates: ReleaseDatesResponse?

    enum CodingKeys: String, CodingKey {
        case credits, videos, recommendations, similar
        case releaseDates = "release_dates"
        case watchProviders = "watch/providers"
        case externalIds = "external_ids"
    }

    init(from decoder: Decoder) throws {
        movie = try Movie(from: decoder)
        let c = try decoder.container(keyedBy: CodingKeys.self)
        releaseDates = try? c.decodeIfPresent(ReleaseDatesResponse.self, forKey: .releaseDates)
        credits = try? c.decodeIfPresent(Credits.self, forKey: .credits)
        videos = try? c.decodeIfPresent(VideoResponse.self, forKey: .videos)
        recommendations = try? c.decodeIfPresent(TMDBResponse<Movie>.self, forKey: .recommendations)
        similar = try? c.decodeIfPresent(TMDBResponse<Movie>.self, forKey: .similar)
        watchProviders = try? c.decodeIfPresent(WatchProviderResponse.self, forKey: .watchProviders)
        externalIds = try? c.decodeIfPresent(ExternalIds.self, forKey: .externalIds)
    }

    /// Writes the details and appended sections back in TMDB's shape, for the response cache.
    func encode(to encoder: Encoder) throws {
        try movie.encode(to: encoder)
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(releaseDates, forKey: .releaseDates)
        try c.encodeIfPresent(credits, forKey: .credits)
        try c.encodeIfPresent(videos, forKey: .videos)
        try c.encodeIfPresent(recommendations, forKey: .recommendations)
        try c.encodeIfPresent(similar, forKey: .similar)
        try c.encodeIfPresent(watchProviders, forKey: .watchProviders)
        try c.encodeIfPresent(externalIds, forKey: .externalIds)
    }
}

/// A TV show's details with the sections appended by `append_to_response`.
struct TVDetailsBundle: Codable, Sendable {
    let show: TVShow
    let credits: Credits?
    let videos: VideoResponse?
    let recommendations: TMDBResponse<TVShow>?
    let similar: TMDBResponse<TVShow>?
    let watchProviders: WatchProviderResponse?
    let externalIds: ExternalIds?
    let contentRatings: ContentRatingsResponse?

    enum CodingKeys: String, CodingKey {
        case videos, recommendations, similar
        case contentRatings = "content_ratings"
        case credits = "aggregate_credits"
        case watchProviders = "watch/providers"
        case externalIds = "external_ids"
    }

    init(from decoder: Decoder) throws {
        show = try TVShow(from: decoder)
        let c = try decoder.container(keyedBy: CodingKeys.self)
        contentRatings = try? c.decodeIfPresent(ContentRatingsResponse.self, forKey: .contentRatings)
        credits = try? c.decodeIfPresent(Credits.self, forKey: .credits)
        videos = try? c.decodeIfPresent(VideoResponse.self, forKey: .videos)
        recommendations = try? c.decodeIfPresent(TMDBResponse<TVShow>.self, forKey: .recommendations)
        similar = try? c.decodeIfPresent(TMDBResponse<TVShow>.self, forKey: .similar)
        watchProviders = try? c.decodeIfPresent(WatchProviderResponse.self, forKey: .watchProviders)
        externalIds = try? c.decodeIfPresent(ExternalIds.self, forKey: .externalIds)
    }

    func encode(to encoder: Encoder) throws {
        try show.encode(to: encoder)
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(contentRatings, forKey: .contentRatings)
        try c.encodeIfPresent(credits, forKey: .credits)
        try c.encodeIfPresent(videos, forKey: .videos)
        try c.encodeIfPresent(recommendations, forKey: .recommendations)
        try c.encodeIfPresent(similar, forKey: .similar)
        try c.encodeIfPresent(watchProviders, forKey: .watchProviders)
        try c.encodeIfPresent(externalIds, forKey: .externalIds)
    }
}
