import SwiftUI

struct PersonDetailView: View {
    let id: Int
    /// The title this page was opened from, if any
    let context: CreditContext?
    @State private var viewModel: PersonDetailViewModel
    private var settings = SettingsStore.shared
    @State private var isBiographyExpanded = false
    /// The name moves into the bar once the header has scrolled away
    @State private var showsBarTitle = false
    
    init(id: Int, context: CreditContext? = nil) {
        self.id = id
        self.context = context
        _viewModel = State(initialValue: PersonDetailViewModel(id: id))
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let person = viewModel.person {
                    // Header
                    HStack(alignment: .top, spacing: 16) {
                        if let profilePath = person.profilePath, 
                           let url = TMDBConfig.imageURL(path: profilePath, size: .w500) {
                            CachedAsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Color.gray.opacity(0.3)
                            }
                            .frame(width: 120, height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(radius: 5)
                        } else {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 120, height: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.largeTitle)
                                        .foregroundStyle(.secondary)
                                )
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text(person.name)
                                .font(.title)
                                .fontWeight(.bold)
                            
                            if let lifespan = person.lifespanText() {
                                Text(lifespan)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if let place = person.placeOfBirth {
                                Text(place)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if let department = person.knownForDepartment {
                                Text(department)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.top)

                    if let context {
                        Label {
                            Text(context.summary(hidingCharacterNames: settings.spoilers.hideCharacterNames,
                                                 hidingEpisodeCounts: settings.spoilers.hideEpisodeCounts))
                        } icon: {
                            Image(systemName: context.titleType == .tv ? "tv" : "film")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.quaternary, in: Capsule())
                    }

                    // Biography
                    if let biography = person.biography, !biography.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Biography")
                                .font(.headline)
                            Text(biography)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                                .lineLimit(isBiographyExpanded ? nil : 4)
                            // Roughly four lines; shorter biographies show in full without a button
                            if biography.count > 280 {
                                Button(isBiographyExpanded ? "Less" : "More") {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isBiographyExpanded.toggle()
                                    }
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .accessibilityHint(isBiographyExpanded ? "Shows less of the biography" : "Shows the full biography")
                            }
                        }
                    }
                    
                    // Known For (Filmography)
                    if !viewModel.credits.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Known For")
                                .font(.headline)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 16) {
                                    ForEach(viewModel.credits, id: \.creditKey) { credit in
                                        NavigationLink(value: MediaDestination(
                                            id: credit.id, type: credit.type,
                                            preview: MediaPreview(title: credit.titleOrName, posterPath: credit.posterPath,
                                                                  backdropPath: credit.backdropPath, date: credit.releaseDateOrFirstAirDate))) {
                                            VStack(alignment: .leading, spacing: 8) {
                                                if let posterPath = credit.posterPath,
                                                   let url = TMDBConfig.imageURL(path: posterPath) {
                                                    CachedAsyncImage(url: url) { image in
                                                        image
                                                            .resizable()
                                                            .aspectRatio(contentMode: .fill)
                                                    } placeholder: {
                                                        Color.gray.opacity(0.3)
                                                    }
                                                    .frame(width: 100, height: 150)
                                                    .background(.quaternary)
                                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                                } else {
                                                    Rectangle()
                                                        .fill(Color.gray.opacity(0.3))
                                                        .frame(width: 100, height: 150)
                                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                                        .overlay(Image(systemName: "film").font(.largeTitle).foregroundStyle(.secondary))
                                                }
                                                
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(credit.titleOrName)
                                                        .font(.caption)
                                                        .fontWeight(.medium)
                                                        .lineLimit(2)
                                                        .multilineTextAlignment(.leading)
                                                    
                                                    if let character = credit.character, !character.isEmpty {
                                                        Text(character)
                                                            .font(.caption2)
                                                            .foregroundStyle(.secondary)
                                                            .lineLimit(1)
                                                    }
                                                }
                                                .frame(width: 100, alignment: .leading)
                                            }
                                            .accessibilityElement(children: .ignore)
                                            .accessibilityLabel([credit.titleOrName, credit.character.flatMap { $0.isEmpty ? nil : "as \($0)" }]
                                                .compactMap { $0 }.joined(separator: ", "))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal)
                            }
                            .padding(.horizontal, -16) // Expand scroll to edges
                        }
                    }
                    

                    FilmographyView(cast: viewModel.castCredits, crew: viewModel.crewCredits,
                                    knownForDepartment: person.knownForDepartment,
                                    spoilers: settings.spoilers)

                } else if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if let error = viewModel.error {
                    DetailLoadErrorView(message: error) {
                        Task { await viewModel.load() }
                    }
                }
            }
            .padding()
        }
        // The title names this page in the back-button history; the visible copy only
        // appears once the large name in the header has scrolled away
        .navigationTitle(viewModel.person?.name ?? "Person")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.person?.name ?? "")
                    .font(.headline)
                    .lineLimit(1)
                    .opacity(showsBarTitle ? 1 : 0)
                    .accessibilityHidden(!showsBarTitle)
            }
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > 170
        } action: { _, isPastHeader in
            withAnimation(.easeInOut(duration: 0.15)) {
                showsBarTitle = isPastHeader
            }
        }
        .task {
            await viewModel.load()
            if let person = viewModel.person {
                RecentHistoryStore.shared.recordView(RecentItem(kind: .person, itemID: person.id, title: person.name, imagePath: person.profilePath))
            }
        }
    }
}
