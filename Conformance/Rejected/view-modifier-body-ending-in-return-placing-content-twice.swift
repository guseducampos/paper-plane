import SwiftUI

struct Doubled: ViewModifier {
    func body(content: Content) -> some View {
        let copy = content
        let flag = true
        return VStack {
            if flag {
                copy
            }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Twice").modifier(Doubled())
    }
}
