import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        VStack {
            flag ? row(1) : row(2)
        }
    }

    func row(_ value: Int) -> some View {
        Text("\(value)")
    }
}
