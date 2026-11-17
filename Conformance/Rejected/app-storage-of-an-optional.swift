import SwiftUI

struct ContentView: View {
    @AppStorage("nickname") private var nickname: String?
    var body: some View { Text(nickname ?? "none") }
}
