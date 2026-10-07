import SwiftUI

struct VideoGalleryView: View {
    let videos: [Video]
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Videos")
                .font(.headline)
                .padding(.horizontal)
                .accessibilityAddTraits(.isHeader)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(videos) { video in
                        Button {
                            // Opens in the YouTube app when it's installed, otherwise Safari
                            if let url = video.youtubeURL {
                                openURL(url)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ZStack {
                                    CachedAsyncImage(url: video.thumbnailURL) { image in
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                    }
                                    .frame(width: 200, height: 113) // 16:9 ratio
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        Image(systemName: "play.circle.fill")
                                            .font(.system(size: 40))
                                            .foregroundStyle(.white)
                                            .shadow(radius: 4)
                                    )
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(video.name)
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                        .foregroundStyle(.primary)
                                    
                                    Text(video.type)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(width: 200, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(video.name), \(video.type)")
                        .accessibilityHint("Plays on YouTube")
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
