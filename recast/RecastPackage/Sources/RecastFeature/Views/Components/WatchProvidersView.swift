import SwiftUI

struct WatchProvidersView: View {
    let id: Int
    let type: MediaType
    let title: String
    let posterPath: String?
    @Environment(\.dismiss) var dismiss
    @State private var viewModel: WatchProvidersViewModel
    
    /// Providers already loaded with the title's details, so the sheet doesn't fetch again
    init(id: Int, type: MediaType, title: String, posterPath: String?, preloaded: WatchProviderResponse? = nil) {
        self.id = id
        self.type = type
        self.title = title
        self.posterPath = posterPath
        _viewModel = State(initialValue: WatchProvidersViewModel(id: id, type: type, preloaded: preloaded))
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
                    } else if let error = viewModel.error {
                        ContentUnavailableView {
                            Label("Couldn't Load Providers", systemImage: "exclamationmark.triangle")
                        } description: {
                            Text(error)
                        } actions: {
                            Button("Try Again") {
                                Task { await viewModel.load() }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else if viewModel.isUnavailableInRegion {
                        ContentUnavailableView("No Providers Found", systemImage: "tv.slash", description: Text("We couldn't find any watch providers for this title in your region (\(viewModel.region))."))
                    }
                }
            }
            .navigationTitle("Watch Providers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
        .presentationDragIndicator(.visible)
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
@Observable
final class WatchProvidersViewModel {
    private(set) var providerResult: WatchProviderResult?
    private(set) var isLoading = false
    private(set) var error: String?
    /// The load succeeded but TMDB has no providers for the user's region
    private(set) var isUnavailableInRegion = false

    let region: String
    @ObservationIgnored private let id: Int
    @ObservationIgnored private let type: MediaType
    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let preloaded: WatchProviderResponse?

    init(id: Int, type: MediaType, region: String = WatchProvidersViewModel.currentRegion,
         preloaded: WatchProviderResponse? = nil, client: any TMDBClient = TMDBService.shared) {
        self.id = id
        self.type = type
        self.region = region
        self.preloaded = preloaded
        self.client = client
    }

    /// Providers are listed per country; use the device's region (US if it has none).
    nonisolated static var currentRegion: String {
        Locale.current.region?.identifier ?? "US"
    }

    func load() async {
        if let preloaded {
            providerResult = preloaded.results[region]
            isUnavailableInRegion = providerResult == nil
            return
        }
        isLoading = true
        error = nil
        isUnavailableInRegion = false
        defer { isLoading = false }

        do {
            let response: WatchProviderResponse = try await client.fetch(.watchProviders(id: id, type: type))
            providerResult = response.results[region]
            isUnavailableInRegion = providerResult == nil
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }
}
