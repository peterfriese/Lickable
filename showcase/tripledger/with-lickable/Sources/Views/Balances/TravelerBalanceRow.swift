import SwiftUI

struct TravelerBalanceRow: View {
    let balance: TravelerBalance
    let maxAbsoluteNetCents: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var avatarSize: CGFloat = 34

    private var netColor: Color {
        if balance.netBalanceCents > 0 {
            Color("BalancePositive")
        } else if balance.netBalanceCents < 0 {
            Color("BalanceNegative")
        } else {
            Color("BalanceNeutral")
        }
    }

    private var statusPhrase: String {
        if balance.netBalanceCents > 0 {
            "Owed \(CurrencyFormatting.formatEUR(cents: balance.netBalanceCents))"
        } else if balance.netBalanceCents < 0 {
            "Owes \(CurrencyFormatting.formatEUR(cents: abs(balance.netBalanceCents)))"
        } else {
            "Settled"
        }
    }

    private var accessibilitySummary: String {
        let name = balance.traveler.displayNameWithYou
        let paid = CurrencyFormatting.formatEUR(cents: balance.paidCents)
        let share = CurrencyFormatting.formatEUR(cents: balance.fairShareCents)
        return "\(name). \(statusPhrase). Paid \(paid), fair share \(share)."
    }

    var body: some View {
        let headerLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Text(balance.traveler.initials)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(netColor)
                    .frame(width: avatarSize, height: avatarSize)
                    .background(netColor.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)

                headerLayout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(balance.traveler.displayNameWithYou)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(statusPhrase)
                            .font(.footnote)
                            .foregroundStyle(netColor)
                    }

                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: 8)
                    }

                    Text(CurrencyFormatting.formatSignedEUR(cents: balance.netBalanceCents))
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(netColor)
                        .contentTransition(.numericText())
                }
            }

            ProportionalBalanceBar(
                netCents: balance.netBalanceCents,
                maxAbsoluteCents: maxAbsoluteNetCents
            )

            HStack(alignment: .firstTextBaseline) {
                Text("Paid \(CurrencyFormatting.formatEUR(cents: balance.paidCents))")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())

                Spacer(minLength: 8)

                Text("Fair share \(CurrencyFormatting.formatEUR(cents: balance.fairShareCents))")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }

            if balance.settledOutCents > 0 || balance.settledInCents > 0 {
                let settlementDetail: String = {
                    if balance.settledOutCents > 0 && balance.settledInCents > 0 {
                        return "Settled \(CurrencyFormatting.formatEUR(cents: balance.settledOutCents)) out · \(CurrencyFormatting.formatEUR(cents: balance.settledInCents)) in"
                    } else if balance.settledOutCents > 0 {
                        return "Settled \(CurrencyFormatting.formatEUR(cents: balance.settledOutCents)) paid"
                    } else {
                        return "Settled \(CurrencyFormatting.formatEUR(cents: balance.settledInCents)) received"
                    }
                }()

                Text(settlementDetail)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}
