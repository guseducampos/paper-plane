import SwiftUI

struct Size: Hashable {
    let width: Int
    let height: Int
}

struct Page: Hashable {
    let number: Int
}

struct ContentView: View {
    @State private var size = Size(width: 2, height: 1)
    @State private var page = Page(number: 1)

    var body: some View {
        VStack {
            Picker("Size", selection: $size) {
                Text("Small").tag(Size(width: 1, height: 1))
                Text("Wide").tag(Size(width: 2, height: 1))
                Text("Large").tag(Size(width: 2, height: 2))
            }
            .pickerStyle(.radioGroup)
            TabView(selection: $page) {
                Text("First page").tabItem { Text("1") }.tag(Page(number: 0))
                Text("Second page").tabItem { Text("2") }.tag(Page(number: 1))
            }
            .frame(width: 300, height: 140)
        }
        .padding()
    }
}
