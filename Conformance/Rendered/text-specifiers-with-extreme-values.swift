import SwiftUI

struct ContentView: View {
    let low = -9223372036854775807 - 1
    let high = 9223372036854775807
    let huge = 1e308
    let tiny = -1e308
    let infinite = 1e308 * 10
    let notANumber = (1e308 * 10) - (1e308 * 10)
    let some: Int? = 3
    let word: String? = "hi"

    var body: some View {
        VStack(alignment: .leading) {
            Text("\(low, specifier: "%+99lld")")
            Text("\(high, specifier: "%#llx") \(low, specifier: "%'lld")")
            Text("\(huge, specifier: "%99.99f")")
            Text("\(tiny, specifier: "%'.2e") \(infinite, specifier: "%99.99f")")
            Text("\(notANumber, specifier: "%-8.3g") \(infinite, specifier: "%a")")
            Text("Some \(some) word \(word)")
        }
    }
}
