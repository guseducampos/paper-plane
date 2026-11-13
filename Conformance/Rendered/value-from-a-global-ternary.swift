import SwiftUI

let flag = true

struct ContentView: View {
    var body: some View {
        Text("a").font(flag ? .title : .body)
    }
}
