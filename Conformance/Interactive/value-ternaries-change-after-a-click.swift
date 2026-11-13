import SwiftUI

struct ContentView: View {
    @State private var flag = false

    var body: some View {
        VStack(alignment: .leading) {
            Button("Flip") {
                flag.toggle()
            }
            Text("Styled")
                .foregroundStyle(flag ? .red : .secondary)
                .font(flag ? .title : .body)
                .padding(flag ? .horizontal : .vertical, 12)
                .background(flag ? Color.yellow : Color.mint)
        }
        .padding()
    }
}
