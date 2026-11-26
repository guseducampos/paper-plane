import SwiftUI

struct Tag: View {
    let name: String

    var body: some View {
        Text(name)
            .padding(4)
            .background(Color.yellow)
    }
}

struct ContentView: View {
    let isOn = true
    let isWide = false

    var body: some View {
        VStack(spacing: 8) {
            isOn ? Text("On").bold() : Text("Off")
            isOn ? Image(systemName: "star.fill") : Image(systemName: "star")
            isWide ? Tag(name: "wide") : Tag(name: "narrow")
            isOn ? Circle() : Circle()
            isWide ? RoundedRectangle(cornerRadius: 4) : RoundedRectangle(cornerRadius: 12)
            HStack {
                Text("a")
                isWide ? Spacer(minLength: 40) : Spacer()
                Text("b")
            }
            isOn ? Divider() : Divider()
            (Text("Parenthesized").italic())
            (Tag(name: "parenthesized").padding(2))
            (isOn ? Tag(name: "first") : Tag(name: "second")).border(Color.blue)
            isOn ? (isWide ? Tag(name: "one") : Tag(name: "two")) : Tag(name: "three")
            isWide ? Tag(name: "x") : isOn ? Tag(name: "y") : Tag(name: "z")
        }
        .frame(width: 200)
        .padding()
    }
}
