import SwiftUI

struct First: View {
    var body: some View { Text("first") }
}

struct Second: View {
    var body: some View { Text("second") }
}

struct ContentView: View {
    let flag = true

    var body: some View {
        VStack {
            flag ? First() : Second()
        }
    }
}
