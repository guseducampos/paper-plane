import SwiftUI

let groups = ["A", "B"]
let tags = ["x", "y"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(groups, id: \.self) {
                Text($0)
                ForEach(tags, id: \.self) { tag in
                    Text("\($0) \(tag)")
                }
            }
        }
    }
}
