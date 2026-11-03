import SwiftUI

struct Inner: View {
    @State var t = "a"
    var body: some View { Text(t) }
}

struct Holder {
    var inner = Inner()
}
print(1)
