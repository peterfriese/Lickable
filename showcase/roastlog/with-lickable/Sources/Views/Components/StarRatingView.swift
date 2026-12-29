import SwiftUI

struct StarRatingDisplay: View {
    let rating: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.footnote)
                    .foregroundStyle(star <= rating ? Color("RoastGold") : Color(.tertiaryLabel))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating) out of 5 stars")
    }
}

struct InteractiveStarRatingControl: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { star in
                Button {
                    rating = star
                } label: {
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(.title3)
                        .foregroundStyle(star <= rating ? Color("RoastGold") : Color(.tertiaryLabel))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .contentShape(Rectangle())
                .buttonStyle(.plain)
                .accessibilityLabel("Rate \(star) out of 5 stars")
                .accessibilityAddTraits(star == rating ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: rating)
    }
}
