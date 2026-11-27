import SwiftUI

struct ContentView: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("1"); Text("2"); Text("3"); Text("4"); Text("5")
                Text("6"); Text("7"); Text("8"); Text("9"); Text("10")
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text("1"); Text("2"); Text("3"); Text("4"); Text("5"); Text("6")
                Text("7"); Text("8"); Text("9"); Text("10"); Text("11")
            }
            .padding(4)
            .border(Color.gray)
            VStack(spacing: 2) {
                Text("1").bold(); Text("2"); Divider(); Text("4"); Text("5"); Text("6")
                Text("7"); Spacer().frame(height: 4); Text("9"); Text("10"); Text("11"); Text("12").italic()
            }
            Group {
                Text("a"); Text("b"); Text("c"); Text("d"); Text("e"); Text("f")
                Text("g"); Text("h"); Text("i"); Text("j"); Text("k")
            }
            .font(.caption)
        }
        .padding()
    }
}
