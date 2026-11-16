import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            ContentUnavailableView {
                Label("No Trips", systemImage: "airplane")
            } description: {
                Text("Plan a trip to see it here.")
            } actions: {
                Button("Plan") { }
            }
            List {
                Section {
                    Text("Spaced one")
                        .listRowSeparator(.hidden)
                    Text("Spaced two")
                }
                Section {
                    Text("Next section")
                }
            }
            .listRowSpacing(10)
            .listSectionSpacing(.compact)
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                Text("Bottom inset")
                    .frame(maxWidth: .infinity)
                    .background(Color.yellow)
            }
        }
        .background(Color.mint.opacity(0.2).ignoresSafeArea())
    }
}
