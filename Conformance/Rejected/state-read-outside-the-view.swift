import SwiftUI

struct Reader {
    func read(_ view: ContentView) -> Int { view.count }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
    }
}
