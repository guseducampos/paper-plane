import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            if let first = [1, 2].first {
                let next = first + 1
                Text("\(next)")
            }
        }
    }
}
