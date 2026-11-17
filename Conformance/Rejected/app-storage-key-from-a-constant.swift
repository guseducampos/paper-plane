import SwiftUI

let countKey = "count"

struct ContentView: View {
    @AppStorage(countKey) private var count = 0
    var body: some View { Text("\(count)") }
}
