import SwiftUI

func f(_ g: () -> Int) -> String { "\(g())" }
func f(_ g: () -> String) -> String { g() }

struct ContentView: View {
    var body: some View {
        let x = 5
        let label = f { let y = x; return y }
        Text(label)
    }
}
