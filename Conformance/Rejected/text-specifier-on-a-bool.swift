import SwiftUI

struct ContentView: View {
    let x = 3.5
    let n = 7
    let flag = true
    let format = "%.1f"
    var body: some View {
        Text("\(flag, specifier: "%d")")
    }
}
