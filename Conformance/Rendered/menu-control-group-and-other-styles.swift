import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Menu("Button") { Text("a") }.menuStyle(.button)
            Menu("Bordered") { Text("a") }.menuStyle(.borderedButton)
            Menu("Borderless") { Text("a") }.menuStyle(.borderlessButton)
            Menu("Automatic") { Text("a") }.menuStyle(.automatic)
            ControlGroup { Button("A") { }; Button("B") { } }.controlGroupStyle(.automatic)
            ControlGroup { Button("A") { }; Button("B") { } }.controlGroupStyle(.navigation)
            ControlGroup { Button("A") { }; Button("B") { } }.controlGroupStyle(.palette)
            ControlGroup { Button("A") { }; Button("B") { } }.controlGroupStyle(.menu)
            ControlGroup { Button("A") { }; Button("B") { } }.controlGroupStyle(.compactMenu)
            Text("Picker").pickerStyle(.segmented)
            Text("Date").datePickerStyle(.graphical)
            Text("Table").tableStyle(.inset)
            Text("Tabs").tabViewStyle(.automatic)
            Text("Split").navigationSplitViewStyle(.balanced)
            Text("Navigation").navigationViewStyle(.columns)
        }
        .padding()
        .frame(width: 300)
    }
}
