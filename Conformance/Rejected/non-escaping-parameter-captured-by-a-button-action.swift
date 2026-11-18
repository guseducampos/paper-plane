import SwiftUI
struct ContentView: View {
    func row(_ tap: () -> Void) -> some View { Button("Tap") { tap() } }
    var body: some View { row { print("t") } }
}
