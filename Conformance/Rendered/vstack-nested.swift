import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Top")
            VStack {
                Text("Inner one")
                VStack() {
                    Text("Deep")
                }
                Text("Inner two")
            }
            Text("Bottom")
        }
    }
}
