import SwiftUI

struct ContentView: View {
    let height = 40.0

    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(0..<30, id: \.self) { shelf in
                    ScrollView(.horizontal) {
                        LazyHStack {
                            ForEach(0..<20, id: \.self) { number in
                                Text("\(shelf).\(number)")
                            }
                        }
                    }
                    .frame(height: height)
                }
            }
        }
        .frame(width: 300, height: 300)
    }
}
