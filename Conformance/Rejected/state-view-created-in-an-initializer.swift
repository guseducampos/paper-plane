import SwiftUI

struct Inner: View {
    @State var t = "a"
    var body: some View { Text(t) }
}

struct Maker {
    init() { print(Inner().t) }
}
print(1)
