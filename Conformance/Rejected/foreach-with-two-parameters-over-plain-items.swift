import SwiftUI

struct ContentView: View {
    let fruits = ["Apple"]

    var body: some View {
        ForEach(fruits, id: \.self) { index, fruit in
            Text(fruit)
        }
    }
}
