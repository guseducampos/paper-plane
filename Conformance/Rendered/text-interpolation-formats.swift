import SwiftUI

struct ContentView: View {
    let price = 3.14159
    let count = 42
    let ready = true
    let missing: Int? = nil
    let tags = ["a", "b"]

    var body: some View {
        VStack(alignment: .leading) {
            Text("Price \(price, specifier: "%.2f")")
            Text("Wide \(count, specifier: "%05d") and \(price, specifier: "%8.3e")")
            Text("Hex \(count, specifier: "%llx") \(count, specifier: "%+ld")%")
            Text("Ready: \(ready)")
            Text("Literal \(5) and \(2.5)")
            Text("Missing \(missing) tags \(tags)")
            Text("Default \(price) and \(count)")
        }
    }
}
