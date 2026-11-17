import SwiftUI

struct Stat: View {
    let value: String
    let label: String

    var body: some View {
        VStack {
            Text(value).font(.title2).bold()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ContentView: View {
    @State private var following = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 110, height: 110)
                    .overlay(Text("AJ").font(.largeTitle).foregroundColor(.white))
                Circle()
                    .fill(.green)
                    .frame(width: 24, height: 24)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
            }
            Text("Alex Johnson").font(.title).fontWeight(.bold)
            Text("iOS developer. Coffee enthusiast.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack {
                Stat(value: "128", label: "Posts")
                Divider().frame(height: 30)
                Stat(value: "4.2k", label: "Followers")
                Divider().frame(height: 30)
                Stat(value: "310", label: "Following")
            }
            Button(following ? "Following" : "Follow") {
                following.toggle()
            }
            .buttonStyle(.borderedProminent)
            .tint(following ? .gray : .blue)
        }
        .padding(24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 10)
        .padding()
    }
}
