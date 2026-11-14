import SwiftUI

struct ContentView: View {
    var top: some View { first }
    var first: some View { second }
    var second: some View { first }
    var body: some View { top }
}
