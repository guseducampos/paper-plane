import SwiftUI

let amount = 12.5
let faint = 0.25

struct ContentView: View {
    var body: some View {
        Text("Variable").padding(amount).opacity(faint)
    }
}
