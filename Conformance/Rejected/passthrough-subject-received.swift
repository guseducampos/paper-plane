import SwiftUI

struct ContentView: View {
    @State private var count = 0
    let subject = PassthroughSubject<Int, Never>()

    var body: some View {
        Text("\(count)")
            .onReceive(subject) { count = $0 }
    }
}
