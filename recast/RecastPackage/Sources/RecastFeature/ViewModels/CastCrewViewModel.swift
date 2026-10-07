import Foundation
import Observation

/// Loads a title's full credits for the Cast & Crew screen. Reuses the title's details
/// request, which is normally already cached from the title page.
@MainActor
@Observable
final class CastCrewViewModel {
    let source: CreditSource
    private(set) var sections: [CreditSection] = []
    private(set) var isLoading = false
    private(set) var error: String?

    @ObservationIgnored private let client: any TMDBClient

    init(source: CreditSource, client: any TMDBClient = TMDBService.shared) {
        self.source = source
        self.client = client
    }

    func load() async {
        guard sections.isEmpty else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            let credits: Credits?
            if source.type == .tv {
                let bundle: TVDetailsBundle = try await client.fetch(.tvDetails(source.id))
                credits = bundle.credits
            } else {
                let bundle: MovieDetailsBundle = try await client.fetch(.movieDetails(source.id))
                credits = bundle.credits
            }
            sections = CastCrewSections.build(cast: credits?.cast ?? [], crew: credits?.crew ?? [])
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }
}
