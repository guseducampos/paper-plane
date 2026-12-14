import SwiftUI
import DesignKit

struct ContentView: View {
    @State private var enabled = true

    var body: some View {
        VStack(alignment: .leading, spacing: DKSpacing.medium) {
            HStack {
                DKBadge("New")
                DKBadge("Sale", tone: .alert)
            }
            DKCard(title: "Order") {
                Text(DKPrice(cents: 4599).formatted)
                Text(dkGreeting(for: "Ana"))
                    .foregroundStyle(Color.dkAccent)
            }
            DKToggleRow("Notifications", isOn: $enabled)
            Text("Styled")
                .dkCardStyle()
            DKCounter()
        }
        .padding()
    }
}
