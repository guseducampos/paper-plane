import SwiftUI

struct ContentView: View {
    let flag = true
    let other = false

    var body: some View {
        VStack(spacing: 8) {
            (flag ? Image(systemName: "star") : Image(systemName: "circle"))
                .resizable()
                .frame(width: 40, height: 40)
            (other ? Text("first") : Text("second").italic())
                .bold()
                .font(.title)
            (flag ? Circle() : Circle())
                .fill(Color.red)
                .frame(width: 30, height: 30)
            ((other ? Text("deep") : Text("nested")))
                .underline()
        }
        .padding()
    }
}
