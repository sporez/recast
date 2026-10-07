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
            self.credits = Self.knownFor(cast: castCredits, crew: crewCredits, department: person.knownForDepartment)
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }

    /// What a person is recognised for: their most-voted credits in the department they're
    /// known for (Acting uses cast credits), leaving out talk and news shows and appearances
    /// as themselves. Falls back to all credits when that department has none.
    nonisolated static func knownFor(cast: [PersonCreditItem], crew: [PersonCreditItem],
                                     department: String?, limit: Int = 10) -> [PersonCreditItem] {
        let department = department ?? "Acting"
        let pool = department == "Acting" ? cast : crew.filter { $0.department == department }
        let ranked = (pool.isEmpty ? cast + crew : pool)
            .filter { $0.isValid && !$0.isSelfAppearance && !$0.isTalkOrNews }
            .sorted { ($0.voteCount, $0.popularity) > ($1.voteCount, $1.popularity) }

        var seen = Set<String>()
        return Array(ranked.filter { seen.insert($0.creditKey).inserted }.prefix(limit))
    }
}
