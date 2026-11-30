import SwiftUI

struct ContentView: View {
    @State private var flagged = -1

    var body: some View {
        VStack {
            Text("Flagged \(flagged)")
            List {
                ForEach(0..<40, id: \.self) { number in
                    Text("Row \(number)")
                        .swipeActions {
                            Button("Flag") {
                                flagged = number
                                print("flag \(number)")
                            }
                        }
                }
            }
        }
        .frame(width: 300, height: 300)
    }
}
