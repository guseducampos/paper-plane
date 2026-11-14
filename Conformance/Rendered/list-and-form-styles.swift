import SwiftUI

struct ContentView: View {
    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 8) {
                List { Text("Plain") }.listStyle(.plain)
                List { Text("Inset") }.listStyle(.inset)
                List { Text("Bordered") }.listStyle(.bordered)
            }
            VStack(spacing: 8) {
                List { Text("Sidebar") }.listStyle(.sidebar)
                List { Text("Automatic") }.listStyle(.automatic)
                Form { Text("Columns again") }.formStyle(.columns)
            }
            VStack(spacing: 8) {
                Form { Text("Columns") }.formStyle(.columns)
                Form { Text("Automatic") }.formStyle(.automatic)
            }
        }
        .frame(width: 420, height: 360)
    }
}
