import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            List {
                Section { Text("Section A 0") }
                Section { Text("Section B 0") }
            }
            .listSectionSpacing(0)
            .frame(height: 80)
            List {
                Section { Text("Section A 1") }
                Section { Text("Section B 1") }
            }
            .listSectionSpacing(-1)
            .frame(height: 80)
            List {
                Section { Text("Section A 2") }
                Section { Text("Section B 2") }
            }
            .listSectionSpacing(0.5)
            .frame(height: 80)
            List {
                Section { Text("Section A 3") }
                Section { Text("Section B 3") }
            }
            .listSectionSpacing(1_000_000_000)
            .frame(height: 80)
            List {
                Section { Text("Section A 4") }
                Section { Text("Section B 4") }
            }
            .listSectionSpacing(-1_000_000_000)
            .frame(height: 80)
        }
    }
}
