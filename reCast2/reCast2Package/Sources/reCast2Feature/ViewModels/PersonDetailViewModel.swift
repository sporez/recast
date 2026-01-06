import Foundation
import Combine

@MainActor
class PersonDetailViewModel: ObservableObject {
    @Published var person: Person?
    @Published var credits: [PersonCreditItem] = []
    @Published var isLoading = false
    @Published var error: String?
    
    let id: Int
    
    init(id: Int) {
        self.id = id
    }
    
    func load() async {
        isLoading = true
        error = nil
        
        do {
            async let personResp: Person = TMDBService.shared.fetch(.personDetails(id))
            async let creditsResp: PersonCombinedCredits = TMDBService.shared.fetch(.personCombinedCredits(id))
            
            let (person, creditsData) = try await (personResp, creditsResp)
            
            self.person = person
            
            // Sort credits by popularity or date (using vote count/average as proxy for significance, or just popularity if available - though we only have voteAverage in minimal model)
            // Let's sort by release date descending
            let sortedCredits = creditsData.cast
                .filter { $0.isValid }
                .sorted { item1, item2 in
                    let date1 = item1.releaseDateOrFirstAirDate ?? "0000-00-00"
                    let date2 = item2.releaseDateOrFirstAirDate ?? "0000-00-00"
                    return date1 > date2
                }
            
            // Remove duplicates (sometimes same movie appears multiple times for different roles)
            // We'll just keep the first occurrence
            var seen = Set<String>()
            var uniqueCredits: [PersonCreditItem] = []
            for credit in sortedCredits {
                let key = "\(credit.type.rawValue)-\(credit.id)"
                if !seen.contains(key) {
                    seen.insert(key)
                    uniqueCredits.append(credit)
                }
            }
            
            self.credits = uniqueCredits
            
        } catch {
            self.error = error.localizedDescription
        }
        
        isLoading = false
    }
}
