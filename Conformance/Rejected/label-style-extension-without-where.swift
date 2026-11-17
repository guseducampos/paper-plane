import SwiftUI

struct PlainStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.title
    }
}

extension LabelStyle {
    static var plainTitle: PlainStyle { PlainStyle() }
}

struct ContentView: View {
    var body: some View {
        Label("A", systemImage: "star").labelStyle(PlainStyle())
    }
}
