import SwiftUI

struct Counter: View, Equatable {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
    }
}
