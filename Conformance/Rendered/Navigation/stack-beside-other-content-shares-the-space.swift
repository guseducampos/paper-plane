import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            NavigationStack {
                Text("Top")
            }
            Text("Bottom")
        }
        .frame(width: 200, height: 300)
        .background(Color.yellow)
    }
}
