import SwiftUI

/// Signature Moment #2: Trip Spend & Standing Overview anchored at the top of the Kyoto ledger.
struct TripSummaryCard: View {
    let travelerCount: Int
    let totalSpendCents: Int
    let currentUserBalance: TravelerBalance
    let sortedBalances: [TravelerBalance]
    let maxAbsoluteNetCents: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var standingText: String {
        let net = currentUserBalance.netBalanceCents
        if net > 0 {
            return "You are owed \(CurrencyFormatting.formatEUR(cents: net))"
        } else if net < 0 {
            return "You owe \(CurrencyFormatting.formatEUR(cents: abs(net)))"
        } else {
            return "You are all settled up"
        }
    }

    private var standingColor: Color {
        let net = currentUserBalance.netBalanceCents
        if net > 0 {
            return Color("BalancePositive")
        } else if net < 0 {
            return Color("BalanceNegative")
        } else {
            return Color("BalanceNeutral")
        }
    }

    var body: some View {
        let metricsLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(travelerCount) travelers · EUR")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(standingText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(standingColor)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)

            metricsLayout {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total Trip Spend")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(CurrencyFormatting.formatEUR(cents: totalSpendCents))
                        .font(.title.bold())
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .combine)

                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 8)
                }

                VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    Text("Your Share (\(currentUserBalance.traveler.name))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(CurrencyFormatting.formatEUR(cents: currentUserBalance.fairShareCents))
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .combine)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(sortedBalances) { balance in
                    CompactStandingRow(
                        balance: balance,
                        maxAbsoluteNetCents: maxAbsoluteNetCents
                    )
                }
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }
}

private struct CompactStandingRow: View {
    let balance: TravelerBalance
    let maxAbsoluteNetCents: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var balanceColor: Color {
        if balance.netBalanceCents > 0 {
            Color("BalancePositive")
        } else if balance.netBalanceCents < 0 {
            Color("BalanceNegative")
        } else {
            Color("BalanceNeutral")
        }
    }

    private var accessibilityDescription: String {
        let name = balance.traveler.displayNameWithYou
        if balance.netBalanceCents > 0 {
            return "\(name), owed \(CurrencyFormatting.formatEUR(cents: balance.netBalanceCents))"
        } else if balance.netBalanceCents < 0 {
            return "\(name), owes \(CurrencyFormatting.formatEUR(cents: abs(balance.netBalanceCents)))"
        } else {
            return "\(name), settled"
        }
    }

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            Text(balance.traveler.name)
                .font(.subheadline.weight(balance.traveler.isCurrentUser ? .semibold : .regular))
                .foregroundStyle(.primary)
                .frame(minWidth: 52, alignment: .leading)

            ProportionalBalanceBar(
                netCents: balance.netBalanceCents,
                maxAbsoluteCents: maxAbsoluteNetCents,
                compact: true
            )

            Text(CurrencyFormatting.formatSignedEUR(cents: balance.netBalanceCents))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(balanceColor)
                .contentTransition(.numericText())
                .frame(minWidth: 76, alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }
}
