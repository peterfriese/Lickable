import SwiftUI

struct TransferItem: Identifiable {
    let id = UUID()
    let recipient: String
    let amount: String
    let status: String
}

struct BalanceHeroCard: View {
    let balanceText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Available Balance")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(balanceText)
                .font(.largeTitle.weight(.bold))
        }
        .accessibilityElement(children: .combine)
    }
}

struct ContentView: View {
    @State private var isOffline = true
    @State private var showTransferSheet = false
    @State private var recipient = ""
    @State private var amount = ""
    @State private var showCancelConfirm = false
    @State private var transfers: [TransferItem] = [
        TransferItem(recipient: "Northwind Utilities", amount: "-$124.50", status: "Settled"),
        TransferItem(recipient: "Payroll Deposit", amount: "+$3,420.00", status: "Settled"),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BalanceHeroCard(balanceText: "$4,812.40")
                }

                Section("Recent Transfers") {
                    ForEach(transfers) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.recipient)
                                    .font(.system(size: 15, weight: .medium))
                                Text(item.status)
                                    .font(.caption)
                                    .foregroundStyle(Color("StatusBadge"))
                            }
                            Spacer()
                            Text(item.amount)
                                .font(.body)
                            Button {
                                showCancelConfirm = true
                            } label: {
                                Image(systemName: "trash")
                            }
                            .frame(width: 28, height: 28)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("PulsePay")
            .toolbar {
                // Legitimate online-required offline indicator — MUST be preserved!
                if isOffline {
                    ToolbarItem(placement: .topBarLeading) {
                        Label("Offline", systemImage: "wifi.slash")
                            .font(.footnote)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Send") {
                        showTransferSheet = true
                    }
                }
            }
            .confirmationDialog("Remove transfer?", isPresented: $showCancelConfirm) {
                Button("OK") {}
                Button("Remove") {}
            }
            .sheet(isPresented: $showTransferSheet) {
                Form {
                    TextField("Recipient", text: $recipient)
                    TextField("Amount", text: $amount)
                }
                .safeAreaInset(edge: .bottom) {
                    Button("Send Money") {
                        showTransferSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") {}
                    }
                }
            }
        }
    }
}
