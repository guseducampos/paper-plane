import SwiftUI

let fruits = ["Apple", "Banana", "Cherry"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(fruits, id: \.self) { fruit in
                Text(fruit)
            }
        }
    }
}
