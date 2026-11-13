import SwiftUI

struct ContentView: View {
    @ViewBuilder
    func level(_ n: Int) -> some View {
        if n > 0 {
            VStack {
                Text("\(n)")
                level(n - 1)
            }
        }
    }
    var body: some View {
        level(3)
    }
}
