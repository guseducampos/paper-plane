import SwiftUI

struct ContentView: View {
    struct Date {
        let day: Int
    }

    let start = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Text("\(start.day)")
    }
}
