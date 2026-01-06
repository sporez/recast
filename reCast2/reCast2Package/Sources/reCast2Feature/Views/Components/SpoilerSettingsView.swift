import SwiftUI

struct SpoilerSettingsView: View {
    let title: String // Kept for context or "Preview" but less critical now
    @Binding var settings: SpoilerSettings
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Prevent giving away spoilers by choosing to redact details.")
                                .foregroundStyle(.secondary)
                            Text("These settings apply to all movies and shows.")
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal)
                        .padding(.top)

                        VStack(spacing: 0) {
                            ToggleRow(text: "Hide cast character names", isOn: $settings.hideCharacterNames)
                            Divider()
                            ToggleRow(text: "Hide cast episode counts", isOn: $settings.hideEpisodeCounts)
                            Divider()
                            ToggleRow(text: "Hide episode titles", isOn: $settings.hideEpisodeTitles)
                            Divider()
                            ToggleRow(text: "Hide episode thumbnails", isOn: $settings.hideEpisodeThumbnails)
                            Divider()
                            ToggleRow(text: "Hide summaries", isOn: $settings.hideSummaries)
                        }
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)

                        VStack(alignment: .leading, spacing: 16) {
                            Text("Preview")
                                .font(.headline)
                                .padding(.horizontal)

                            VStack(alignment: .leading, spacing: 16) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("SUMMARY")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .fontWeight(.bold)
                                    
                                    if settings.hideSummaries {
                                        Text(redactedString(length: 45))
                                            .redacted(reason: .placeholder)
                                    } else {
                                        Text("Your favorite characters finally get married.")
                                    }
                                }
                                .padding(.top, 8)
                                
                                Divider()

                                HStack(spacing: 16) {
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .frame(width: 40, height: 40)
                                        .padding(12)
                                        .background(Color.gray.opacity(0.2))
                                        .clipShape(Circle())

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Johnny Appleseed")
                                            .font(.headline)
                                        
                                        if settings.hideCharacterNames {
                                            Text(redactedString(length: 8))
                                                .font(.subheadline)
                                                .redacted(reason: .placeholder)
                                        } else {
                                            Text("Botanist")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }

                                        if settings.hideEpisodeCounts {
                                             Text(redactedString(length: 10))
                                                .font(.caption)
                                                .redacted(reason: .placeholder)
                                        } else {
                                            Text("143 EPISODES")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }

                                Divider()
                                
                                HStack(spacing: 16) {
                                     Rectangle()
                                        .fill(settings.hideEpisodeThumbnails ? Color.primary.opacity(0.1) : Color.clear)
                                        .overlay {
                                            if !settings.hideEpisodeThumbnails {
                                                 Image(systemName: "tv")
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fit)
                                                    .frame(width: 30)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .frame(width: 80, height: 45)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary, lineWidth: 1))

                                    if settings.hideEpisodeTitles {
                                         Text(redactedString(length: 15))
                                            .font(.body)
                                            .redacted(reason: .placeholder)
                                    } else {
                                        Text("1 — Apple Keynote")
                                            .font(.body)
                                    }
                                }
                                .padding(.bottom, 8)
                            }
                            .padding()
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal)
                        }
                    }
                }
                .background(Color(UIColor.systemGroupedBackground))
            }
            .navigationTitle("Spoiler Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: settings) { _, newValue in
                newValue.save()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                     Button {
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                            .fontWeight(.bold)
                    }
                }
            }
        }
    }
    
    private func redactedString(length: Int) -> String {
        String(repeating: "x", count: length)
    }
}

struct ToggleRow: View {
    let text: String
    @Binding var isOn: Bool
    
    var body: some View {
        Toggle(text, isOn: $isOn)
            .padding()
    }
}
