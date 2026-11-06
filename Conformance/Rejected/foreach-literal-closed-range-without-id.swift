import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(0...2) { index in
                Text("\(index)")
            }
        }
    }
}
