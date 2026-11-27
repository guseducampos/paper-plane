import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)
    var body: some View {
        Text("Seen \(day, format: .relative(presentation: .named))")
    }
}
