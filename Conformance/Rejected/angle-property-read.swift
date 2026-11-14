import SwiftUI

struct ContentView: View {
    let turn = Angle.degrees(30)

    var body: some View {
        Text("\(turn.degrees)")
    }
}
