import SwiftUI

struct ContentView: View {
    @State private var count = 0

    func me() -> ContentView {
        print("called")
        return self
    }

    var body: some View {
        VStack {
            Text("\(count)")
            Button("Add") {
                print(me().count)
                count += 1
            }
        }
    }
}
