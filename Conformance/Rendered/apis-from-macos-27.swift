import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Container")
                .padding()
                .swipeActionsContainer()
            Text("Margins")
                .ignoresSafeArea(.container, edges: .top)
            ArrangementView {
                Text("Primary")
            } secondary: {
                Text("Secondary")
            }
            .frame(width: 200, height: 80)
        }
        .padding()
    }
}
