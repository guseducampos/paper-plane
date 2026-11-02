import SwiftUI

struct ContentView: View {
    @State private var count = 0
    let _count = 1

    var body: some View {
        Text("\(count)")
    }
}
