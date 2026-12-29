import SwiftUI
import UIKit

enum TripTheme {
    // Adaptive Light / Dark colors using UIColor dynamic providers for crisp contrast in both modes.
    static let brandAccent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.31, green: 0.53, blue: 0.92, alpha: 1.0)
            : UIColor(red: 0.16, green: 0.30, blue: 0.54, alpha: 1.0)
    })

    static let positive = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.25, green: 0.84, blue: 0.57, alpha: 1.0)
            : UIColor(red: 0.08, green: 0.50, blue: 0.29, alpha: 1.0)
    })

    static let negative = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.47, blue: 0.38, alpha: 1.0)
            : UIColor(red: 0.78, green: 0.22, blue: 0.14, alpha: 1.0)
    })

    static let settled = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.56, green: 0.64, blue: 0.74, alpha: 1.0)
            : UIColor(red: 0.36, green: 0.42, blue: 0.50, alpha: 1.0)
    })

    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let groupedBackground = Color(uiColor: .systemGroupedBackground)

    static func balanceColor(for cents: Int) -> Color {
        if cents > 0 { return positive }
        if cents < 0 { return negative }
        return settled
    }

    static func categoryColor(_ category: ExpenseCategory) -> Color {
        switch category {
        case .dining:
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.98, green: 0.62, blue: 0.28, alpha: 1)
                : UIColor(red: 0.80, green: 0.38, blue: 0.08, alpha: 1)
            })
        case .transit:
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.42, green: 0.68, blue: 0.98, alpha: 1)
                : UIColor(red: 0.15, green: 0.40, blue: 0.75, alpha: 1)
            })
        case .lodging:
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.76, green: 0.56, blue: 0.98, alpha: 1)
                : UIColor(red: 0.46, green: 0.25, blue: 0.68, alpha: 1)
            })
        case .activities:
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.28, green: 0.82, blue: 0.78, alpha: 1)
                : UIColor(red: 0.07, green: 0.50, blue: 0.48, alpha: 1)
            })
        case .groceries:
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.56, green: 0.84, blue: 0.42, alpha: 1)
                : UIColor(red: 0.24, green: 0.54, blue: 0.18, alpha: 1)
            })
        }
    }

    static func travelerColor(_ traveler: Traveler) -> Color {
        switch traveler.colorName {
        case "indigo":
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.48, green: 0.62, blue: 0.98, alpha: 1)
                : UIColor(red: 0.22, green: 0.35, blue: 0.68, alpha: 1)
            })
        case "teal":
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.26, green: 0.78, blue: 0.76, alpha: 1)
                : UIColor(red: 0.08, green: 0.48, blue: 0.48, alpha: 1)
            })
        case "plum":
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.86, green: 0.50, blue: 0.74, alpha: 1)
                : UIColor(red: 0.62, green: 0.22, blue: 0.46, alpha: 1)
            })
        case "amber":
            return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
                ? UIColor(red: 0.94, green: 0.68, blue: 0.30, alpha: 1)
                : UIColor(red: 0.72, green: 0.42, blue: 0.08, alpha: 1)
            })
        default:
            return brandAccent
        }
    }
}

// MARK: - Reusable Visual Components

struct TravelerAvatar: View {
    let traveler: Traveler
    var size: CGFloat = 32

    var body: some View {
        let tint = TripTheme.travelerColor(traveler)
        ZStack {
            Circle()
                .fill(tint.opacity(0.18))
            Circle()
                .strokeBorder(tint.opacity(0.35), lineWidth: 1)
            Text(traveler.initials)
                .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct CategoryIconBadge: View {
    let category: ExpenseCategory
    var size: CGFloat = 40

    var body: some View {
        let tint = TripTheme.categoryColor(category)
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(tint.opacity(0.14))
            Image(systemName: category.systemImage)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct UndoExpenseBanner: View {
    let expenseTitle: String
    let onUndo: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "trash")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text("Deleted \"\(expenseTitle)\"")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 4)

                Button("Undo", action: onUndo)
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.glassProminent)
                    .tint(TripTheme.brandAccent)
                    .buttonBorderShape(.capsule)
                    .accessibilityIdentifier("undoDeleteButton")

                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(6)
                }
                .accessibilityLabel("Dismiss undo banner")
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: .capsule)
        }
        .padding(.horizontal, 16)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("undoBanner")
    }
}
