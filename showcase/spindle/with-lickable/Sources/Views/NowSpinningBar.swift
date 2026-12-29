import SwiftUI

struct NowSpinningBar: View {
    @Bindable var store: LibraryStore
    let onOpenQueue: () -> Void

    var body: some View {
        if let record = store.nowSpinningRecord {
            let track = store.currentTrack

            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Button(action: onOpenQueue) {
                        HStack(spacing: 10) {
                            VinylSleeveArtwork(
                                record: record,
                                cornerRadius: 6,
                                showTypography: false
                            )
                            .frame(width: 40, height: 40)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(track?.title ?? record.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1...2)

                                Text("\(record.title) · \(record.artist)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1...2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(minHeight: 56)
                    }
                    .buttonStyle(.plain)
                    .contentShape(.capsule)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Now spinning: \(track?.title ?? record.title) from \(record.title) by \(record.artist)")
                    .accessibilityHint("Opens Now Spinning and listening queue")

                    Button {
                        store.togglePlayPause()
                    } label: {
                        Label(
                            store.isPlaying ? "Pause" : "Play",
                            systemImage: store.isPlaying ? "pause.fill" : "play.fill"
                        )
                        .labelStyle(.iconOnly)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .contentShape(.circle)
                    .glassEffect(.regular.interactive(), in: .circle)

                    Button {
                        store.nextTrack()
                    } label: {
                        Label("Next Track", systemImage: "forward.end.fill")
                            .labelStyle(.iconOnly)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .contentShape(.circle)
                    .glassEffect(.regular.interactive(), in: .circle)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
    }
}
