import SwiftUI

struct ContentView: View {
    let due = Date(timeIntervalSince1970: 0)
    let style: Text.DateStyle = .date
    var body: some View {
        Text(due, style: style)
    }
}
