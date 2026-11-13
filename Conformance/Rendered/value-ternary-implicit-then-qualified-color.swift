import SwiftUI

struct ContentView: View {
    let flag = true
    var body: some View {
        VStack {
            Text("a").foregroundStyle(flag ? .secondary : Color.red)
        }
        .foregroundStyle(.blue)
    }
}
