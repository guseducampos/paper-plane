import SwiftUI

enum Plan {
    case free
    case pro(seats: Int)
}

struct ContentView: View {
    let plan = Plan.pro(seats: 3)
    var body: some View {
        Text("Plan \(plan)")
    }
}
