import SwiftUI

struct TransferRow: Identifiable {
    let id: UUID
    let merchant: String
    let amount: String
}

struct OnlineBankingView: View {
    let transfers: [TransferRow]
    let isOffline: Bool

    var body: some View {
        NavigationStack {
            List(transfers) { transfer in
                HStack(alignment: .firstTextBaseline) {
                    Text(transfer.merchant)
                        .font(.body)
                    Spacer()
                    Text(transfer.amount)
                        .font(.body)
                        .monospacedDigit()
                }
            }
            .listStyle(.insetGrouped)
            .toolbar {
                if isOffline {
                    ToolbarItem(placement: .status) {
                        Text("Offline")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Transfer", systemImage: "plus.circle.fill") {}
                }
            }
        }
    }
}

struct IOS18CompatibleCurve: Animatable {
    var animatableData: AnimatablePair<CGFloat, CGFloat>
}
