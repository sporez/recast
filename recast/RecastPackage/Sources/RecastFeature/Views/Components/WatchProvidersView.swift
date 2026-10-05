import SwiftUI

struct WatchProvidersView: View {
    let id: Int
    let type: MediaType
    let title: String
    let posterPath: String?
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: WatchProvidersViewModel
    
    init(id: Int, type: MediaType, title: String, posterPath: String?) {
        self.id = id
        self.type = type
        self.title = title
        self.posterPath = posterPath
        _viewModel = StateObject(wrappedValue: WatchProvidersViewModel(id: id, type: type))
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header visual
                    if let posterPath {
                         HStack(spacing: 16) {
                            CachedAsyncImage(url: TMDBConfig.imageURL(path: posterPath, size: .w154)) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                Rectangle().fill(.gray.opacity(0.3))
                            }
                            .frame(width: 80, height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .shadow(radius: 4)
                             
                             VStack(alignment: .leading, spacing: 4) {
                                 Text("Where to watch")
                                     .font(.subheadline)
                                     .foregroundStyle(.secondary)
                                 Text(title)
                                     .font(.title3.bold())
                             }
                             Spacer()
                        }
                        .padding(.horizontal)
                        .padding(.top)
                    }
                    
                    if viewModel.isLoading {
                        ProgressView()
                            .padding(.top, 40)
                    } else if let result = viewModel.providerResult {
                        VStack(spacing: 32) {
                            ProviderSection(title: "Stream", providers: result.flatrate)
                            ProviderSection(title: "Rent", providers: result.rent)
                            ProviderSection(title: "Buy", providers: result.buy)
                            ProviderSection(title: "Free", providers: result.free)
                            ProviderSection(title: "Ads", providers: result.ads)
                            
                            if let link = result.link, let url = URL(string: link) {
                                Link("Data provided by JustWatch", destination: url)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.top)
                            }
                        }
                        .padding(.horizontal)
                    } else if viewModel.error != nil {
                        ContentUnavailableView("No Providers Found", systemImage: "tv.slash", description: Text("We couldn't find any watch providers for this title in your region."))
                    }
                }
            }
            .navigationTitle("Watch Providers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }
}

struct ProviderSection: View {
    let title: String
    let providers: [WatchProvider]?
    
    var body: some View {
        if let providers = providers, !providers.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60, maximum: 70), spacing: 16, alignment: .top)], spacing: 24) {
                    ForEach(providers) { provider in
                        VStack(spacing: 4) {
                            CachedAsyncImage(url: TMDBConfig.imageURL(path: provider.logoPath, size: .w92)) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                Color.gray.opacity(0.1)
                            }
                            .frame(width: 50, height: 50)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.gray.opacity(0.2), lineWidth: 1))
                            
                            Text(provider.providerName)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(width: 60, alignment: .top)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(provider.providerName)
                    }
                }
            }
        }
    }
}

@MainActor
class WatchProvidersViewModel: ObservableObject {
    @Published var providerResult: WatchProviderResult?
    @Published var isLoading = false
    @Published var error: String?
    
    private let id: Int
    private let type: MediaType
    
    init(id: Int, type: MediaType) {
        self.id = id
        self.type = type
    }
    
    func load() async {
        isLoading = true
        error = nil
        
        do {
            let response: WatchProviderResponse = try await TMDBService.shared.fetch(.watchProviders(id: id, type: type))
            // Default to US for now, could be dynamic later
            if let usResult = response.results["US"] {
                self.providerResult = usResult
            } else {
                 // Fallback or empty
                 self.error = "No providers for US"
            }
        } catch {
            self.error = error.localizedDescription
        }
        
        isLoading = false
    }
}
