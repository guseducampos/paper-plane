import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(0.5..<2.5, id: \.self) { value in
                Text("\(value)")
            }
        }
    }
}
