import SwiftUI

struct Departure: Identifiable {
    let id: UUID
    let line: String
    let minutes: Int
}

struct LiveTransitView: View {
    let departures: [Departure]
    let connectionLost: Bool

    var body: some View {
        NavigationStack {
            List(departures) { departure in
                HStack(alignment: .firstTextBaseline) {
                    Text(departure.line)
                        .font(.headline)
                    Spacer()
                    Text("\(departure.minutes) min")
                        .font(.body)
                        .monospacedDigit()
                }
            }
            .listStyle(.insetGrouped)
            .toolbar {
                if connectionLost {
                    ToolbarItem(placement: .status) {
                        Text("Offline")
                    }
                }
            }
        }
    }
}
