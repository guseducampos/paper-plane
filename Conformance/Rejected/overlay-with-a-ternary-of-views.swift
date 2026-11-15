import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        Text("a").overlay(flag ? Text("a") : Text("b"))
    }
}
