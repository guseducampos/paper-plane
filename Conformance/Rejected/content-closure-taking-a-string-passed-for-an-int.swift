import SwiftUI
struct Rows<Row: View>: View {
    let row: (String) -> Row
    func show(_ make: (Int) -> Row) -> some View { make(7) }
    var body: some View {
        show(row)
    }
}
struct ContentView: View {
    var body: some View { Rows(row: { s in Text(s + "!") }) }
}
