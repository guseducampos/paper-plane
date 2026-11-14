import SwiftUI

struct ContentView: View {
    var a: some View { Text("a") }
    var b: some View { Text("b") }
    func row(_ n: Int) -> some View { Text("\(n)") }
    var body: some View { row([a, b].count) }
}
