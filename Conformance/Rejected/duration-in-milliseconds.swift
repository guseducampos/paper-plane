import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(Duration.milliseconds(1500), format: .time(pattern: .minuteSecond))
    }
}
