import SwiftUI

print("before the view")
let title = "Printed"
print(title)

struct ContentView: View {
    var body: some View {
        Text(title)
    }
}
