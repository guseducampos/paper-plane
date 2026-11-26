import SwiftUI

func take(_ pool: inout [String]) -> String {
    pool.removeFirst()
}

struct ContentView: View {
    var body: some View {
        VStack {
            var pool = ["x", "y"]
            let taken = take(&pool)
            Text(taken)
        }
    }
}
