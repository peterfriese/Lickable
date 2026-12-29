import SwiftUI

struct StarRatingView: View {
    let rating: Int
    var maxRating: Int = 5
    var font: Font = .caption

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(font)
                    .foregroundStyle(star <= rating ? RoastTheme.starGold : Color.secondary.opacity(0.35))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating) out of \(maxRating) stars")
    }
}

struct InteractiveStarRatingPicker: View {
    @Binding var rating: Int
    var maxRating: Int = 5
    var starSize: Font = .title2

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...maxRating, id: \.self) { star in
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        rating = star
                    }
                } label: {
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(starSize)
                        .foregroundStyle(star <= rating ? RoastTheme.starGold : Color.secondary.opacity(0.35))
                        .scaleEffect(star == rating ? 1.08 : 1.0)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Rate \(star) star\(star == 1 ? "" : "s")")
                .accessibilityAddTraits(star == rating ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: rating)
    }
}
