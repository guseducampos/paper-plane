import SwiftUI

struct ContentView: View {
    let isOn = true

    var body: some View {
        Text(isOn ? "**on**" : "off")
    }
}
