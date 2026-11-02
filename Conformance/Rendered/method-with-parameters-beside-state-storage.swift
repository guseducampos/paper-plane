import SwiftUI

struct ContentView: View {
    @State private var count = 0
    func _count(by value: Int) -> Int { value }

    var body: some View { Text("\(_count(by: 2))") }
}
