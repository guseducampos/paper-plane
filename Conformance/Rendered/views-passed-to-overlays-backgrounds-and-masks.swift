import SwiftUI

struct Badge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(4)
            .background(Capsule().fill(Color.green.opacity(0.2)))
    }
}

struct ContentView: View {
    var header: some View {
        Text("H").bold()
    }

    var body: some View {
        VStack(spacing: 8) {
            Circle()
                .fill(.blue)
                .frame(width: 60, height: 60)
                .overlay(Text("AJ").font(.title).foregroundStyle(.white))
            Text("Tag").padding(8).background(Capsule().fill(Color.green.opacity(0.2)))
            Text("Box").padding(8).overlay(RoundedRectangle(cornerRadius: 8).stroke(.gray, lineWidth: 1))
            Text("Dot").padding(8).background(Circle().fill(.blue))
            Text("Card").padding(12).background(RoundedRectangle(cornerRadius: 12).fill(.background).shadow(radius: 2))
            Text("Under").foregroundStyle(.white).background(Circle())
            Text("Red").padding(4).background(Color.red)
            Text("Overlay").overlay(Color.red.opacity(0.3))
            Text("Badge").padding(12).overlay(Badge(text: "1"), alignment: .topTrailing)
            Text("Helper").padding(.horizontal, 30).background(header, alignment: .leading)
            Text("Corner").padding(10).overlay(alignment: .topTrailing) {
                Circle().fill(.red).frame(width: 8, height: 8)
            }
            Text("Material").padding(8).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            Text("Blue capsule").padding(8).background(.blue, in: Capsule())
            Text("Masked by a color").mask(Color.black.opacity(0.4))
            Text("Masked by a shape").font(.title).mask(Capsule().frame(height: 12))
            Text("Masked by text").font(.largeTitle).mask(Text("Masked").font(.largeTitle))
        }
        .padding()
    }
}
