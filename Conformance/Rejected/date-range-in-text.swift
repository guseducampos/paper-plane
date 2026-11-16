import SwiftUI

struct ContentView: View {
    let start = Date(timeIntervalSince1970: 0)
    let end = Date(timeIntervalSince1970: 3_600)
    var body: some View {
        Text(start...end)
    }
}
