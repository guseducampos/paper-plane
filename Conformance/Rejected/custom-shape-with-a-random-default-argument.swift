import SwiftUI

func jitter(_ amount: Double = Double.random(in: 0...40)) -> Double {
    amount
}

struct Jagged: Shape {
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: jitter(), y: 0, width: rect.width, height: 4))
    }
}

struct ContentView: View {
    var body: some View {
        Jagged().fill(.red)
    }
}
