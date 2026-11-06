import SwiftUI

struct Badge: View {
    let label: String

    var body: some View {
        Text(label).bold()
    }
}

let groups = [1, 2]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(groups, id: \.self) { group in
                HStack {
                    ForEach(0..<2) { index in
                        Badge(label: "\(group).\(index)")
                    }
                }
            }
        }
    }
}
