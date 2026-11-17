import SwiftUI

extension View {
    func rotation(_ angle: Angle, anchor: UnitPoint = .center) -> some View {
        opacity(0.3)
    }
}

struct ContentView: View {
    var body: some View {
        Rectangle()
            .rotation(.degrees(45))
            .frame(width: 80, height: 40)
    }
}
