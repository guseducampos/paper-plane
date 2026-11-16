import SwiftUI

let times = ["Now", "01:00", "02:00", "03:00", "04:00"]
let symbols = ["sun.max.fill", "sun.max.fill", "cloud.sun.fill", "cloud.sun.fill", "cloud.sun.fill"]
let temperatures = ["10°", "10°", "11°", "11°", "12°"]

struct ContentView: View {
    @State private var loaded = false

    var body: some View {
        VStack {
            if loaded {
                ScrollView(.horizontal) {
                    HStack(spacing: 18) {
                        ForEach(0..<times.count, id: \.self) { index in
                            VStack(spacing: 8) {
                                Text(times[index])
                                    .font(.caption)
                                Image(systemName: symbols[index])
                                    .font(.title2)
                                Text(temperatures[index])
                            }
                        }
                    }
                    .padding()
                }
            } else {
                Button("Load") { loaded = true }
            }
        }
        .frame(width: 400, height: 200)
    }
}
