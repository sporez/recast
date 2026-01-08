import SwiftUI

struct VideoGalleryView: View {
    let videos: [Video]
    @Binding var selectedVideoURL: URL?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Videos")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(videos) { video in
                        Button {
                            selectedVideoURL = video.youtubeURL
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ZStack {
                                    AsyncImage(url: video.thumbnailURL) { phase in
                                        if let image = phase.image {
                                            image
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                        } else {
                                            Rectangle()
                                                .fill(Color.gray.opacity(0.3))
                                        }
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
                                        .foregroundStyle(.white)
                                    
                                    Text(video.type)
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.7))
                                }
                                .frame(width: 200, alignment: .leading)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
