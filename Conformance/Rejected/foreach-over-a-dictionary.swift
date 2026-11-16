import SwiftUI

struct ContentView: View {
    let ages = ["Ann": 31]
    var body: some View {
        VStack {
            ForEach(ages.keys, id: \.self) { name in
                Text(name)
            }
        }
    }
}
