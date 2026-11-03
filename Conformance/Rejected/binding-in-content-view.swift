import SwiftUI

struct ContentView: View {
    @Binding var value: Int

    var body: some View {
        Text("\(value)")
    }
}
