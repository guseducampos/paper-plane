import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            List {
                Text("Row A 0")
                Text("Row B 0")
            }
            .listRowSpacing(0)
            .frame(height: 80)
            List {
                Text("Row A 1")
                Text("Row B 1")
            }
            .listRowSpacing(-1)
            .frame(height: 80)
            List {
                Text("Row A 2")
                Text("Row B 2")
            }
            .listRowSpacing(0.5)
            .frame(height: 80)
            List {
                Text("Row A 3")
                Text("Row B 3")
            }
            .listRowSpacing(1_000_000_000)
            .frame(height: 80)
            List {
                Text("Row A 4")
                Text("Row B 4")
            }
            .listRowSpacing(-1_000_000_000)
            .frame(height: 80)
        }
    }
}
