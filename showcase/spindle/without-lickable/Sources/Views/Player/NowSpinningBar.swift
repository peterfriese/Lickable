import SwiftUI

struct NowSpinningBar: View {
    @Bindable var store: SpindleStore
    let onTapBar: () -> Void

    var body: some View {
        if let record = store.nowSpinningRecord {
            barContent(record: record)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
                .padding(.top, 4)
        }
    }

    private func barContent(record: VinylRecord) -> some View {
        HStack(spacing: 12) {
            // Tappable artwork + track info opens the Now Spinning & Queue sheet
            Button(action: onTapBar) {
                HStack(spacing: 11) {
                    ZStack(alignment: .bottomTrailing) {
                        AlbumArtworkView(record: record, cornerRadius: 8)
                            .frame(width: 44, height: 44)

                        if store.isPlaying {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 10, height: 10)
                                .overlay {
                                    Circle()
                                        .strokeBorder(Color(.systemBackground), lineWidth: 1.5)
                                }
                                .offset(x: 2, y: 2)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(store.currentTrack?.title ?? record.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                        }

                        HStack(spacing: 4) {
                            if let side = store.currentTrack?.side {
                                Text(side.rawValue)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                Text("·")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Text("\(record.title) — \(record.artist)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Now Spinning: \(store.currentTrack?.title ?? record.title) by \(record.artist). Open queue.")

            // Compact Transport Controls
            HStack(spacing: 4) {
                Button {
                    store.togglePlayPause()
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.body.weight(.semibold))
                        .frame(width: 38, height: 38)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .accessibilityLabel(store.isPlaying ? "Pause" : "Play")

                Button {
                    store.nextTrack()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 36, height: 38)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
                .accessibilityLabel("Next Track")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) {
            GeometryReader { geo in
                Capsule()
                    .fill(Color.accentColor.opacity(0.75))
                    .frame(width: max(0, geo.size.width * store.currentTrackProgress), height: 2.5)
                    .animation(.linear(duration: 0.25), value: store.currentTrackProgress)
            }
            .frame(height: 2.5)
            .padding(.horizontal, 18)
            .padding(.bottom, 1)
            .allowsHitTesting(false)
        }
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
    }
}
