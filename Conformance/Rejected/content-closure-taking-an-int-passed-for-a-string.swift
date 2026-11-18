import SwiftUI
struct Rows<Row: View>: View {
    let row: (Int) -> Row
    func show(_ make: (String) -> Row) -> some View { make("a") }
    var body: some View {
        show(row)
    }
}
struct ContentView: View {
    var body: some View { Rows(row: { i in Text("\(i + 1)") }) }
}
