import SwiftUI

struct ContentView: View {
    var body: some View {
        Color.blue.frame(width: 100, height: 50).chartXAxis { AxisMarks() }
    }
}
