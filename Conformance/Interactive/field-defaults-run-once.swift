import SwiftUI

func makeStep() -> Int {
    print("made")
    return 2
}

struct ContentView: View {
    private let step = makeStep()
    @State private var total = 0

    var body: some View {
        VStack {
            Text("\(total)")
            Button("Add") { total += step }
        }
    }
}
