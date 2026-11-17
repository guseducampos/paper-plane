import SwiftUI

struct Preferences {
    @AppStorage("count") var count = 0
}

struct ContentView: View {
    var body: some View { Text("\(Preferences().count)") }
}
