import SwiftUI

struct ContentView: View {
    @AppStorage("opened") private var opened = Date(timeIntervalSince1970: 0)
    var body: some View { Text(opened, style: .date) }
}
