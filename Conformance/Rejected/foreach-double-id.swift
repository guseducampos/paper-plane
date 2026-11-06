import SwiftUI

let prices = [1.5, 2.5]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(prices, id: \.self) { price in
                Text("\(price)")
            }
        }
    }
}
