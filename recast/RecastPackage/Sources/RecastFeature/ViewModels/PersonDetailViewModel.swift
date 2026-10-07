import Foundation
import Observation

extension PersonCreditItem {
    /// A person can be credited on a movie and a TV show with the same numeric id
    var creditKey: String {
        "\(type.rawValue)-\(id)"
    }
}

@MainActor
@Observable
final class PersonDetailViewModel {
    let id: Int
    private(set) var person: Person?
    private(set) var credits: [PersonCreditItem] = []
    /// Acting credits
    private(set) var castCredits: [PersonCreditItem] = []
    /// Directing, writing, production and other crew credits
    private(set) var crewCredits: [PersonCreditItem] = []
    private(set) var isLoading = false
    private(set) var error: String?

    @ObservationIgnored private let client: any TMDBClient

    init(id: Int, client: any TMDBClient = TMDBService.shared) {
        self.id = id
        self.client = client
    }

    func load() async {
        guard person == nil else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        // The filmography is optional; the page can show without it
        async let personResponse: Person = client.fetch(.personDetails(id))
        async let creditsResponse: PersonCombinedCredits? = try? client.fetch(.personCombinedCredits(id))

        do {
            let person = try await personResponse
            let creditsData = await creditsResponse
            self.person = person
            self.castCredits = (creditsData?.cast ?? []).filter(\.isValid)
            self.crewCredits = (creditsData?.crew ?? []).filter(\.isValid)
            self.credits = Self.knownFor(creditsData?.cast ?? [])
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }

    /// Valid credits, newest first, with repeat roles in the same title collapsed.
    nonisolated static func knownFor(_ cast: [PersonCreditItem]) -> [PersonCreditItem] {
        let sorted = cast
            .filter { $0.isValid }
            .sorted { ($0.releaseDateOrFirstAirDate ?? "") > ($1.releaseDateOrFirstAirDate ?? "") }

        var seen = Set<String>()
        return sorted.filter { seen.insert($0.creditKey).inserted }
    }
}
