import SwiftUI

struct ContentView: View {
    @SceneStorage("tab") private var tab = 0
    var body: some View { Text("\(tab)") }
}
