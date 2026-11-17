import SwiftUI

extension View {
    func tagged(_ number: Int) -> some View {
        overlay(Text("\(number)"))
    }

    func tagged(_ label: String) -> some View {
        overlay(Text(label))
    }

    func tagged(_ name: String) -> some View {
        overlay(Text(name).bold())
    }
}

struct ContentView: View {
    var body: some View {
        Color.blue.tagged(1)
    }
}
