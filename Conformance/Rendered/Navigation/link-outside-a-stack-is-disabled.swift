import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            NavigationLink("No stack") {
                Text("Never shown")
            }
            List {
                NavigationLink("Row without a stack") {
                    Text("Never shown")
                }
            }
            .frame(width: 260, height: 60)
        }
        .padding()
    }
}
