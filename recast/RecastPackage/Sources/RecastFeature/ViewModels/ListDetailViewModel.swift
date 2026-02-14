import SwiftUI
import Combine

@MainActor
class ListDetailViewModel: ObservableObject {
    @Published var items: [TMDBListItem] = []
    @Published var isLoading = false
    @Published var error: String?
    
    let listId: Int
    
    init(listId: Int) {
        self.listId = listId
    }
    
    func load() async {
        isLoading = true
        do {
            let response: TMDBListDetail = try await TMDBService.shared.fetch(.v4ListDetails(listId: listId))
            self.items = response.results
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }
}
