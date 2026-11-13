import SwiftUI

struct ContentView: View {
    let flag = false
    var body: some View {
        VStack {
            Text("a").foregroundStyle(flag ? .red : .accentColor)
        }
        .foregroundStyle(.blue)
    }
}
