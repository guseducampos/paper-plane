import SwiftUI

struct ContentView: View {
    @State private var count = 0

    mutating func make() -> () -> Void {
        return { count += 1 }
    }

    var body: some View {
        Text("\(count)")
    }
}
