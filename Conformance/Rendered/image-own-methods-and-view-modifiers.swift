import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "star.fill").resizable().frame(width: 20, height: 20)
                Image(systemName: "star.fill").resizable().scaledToFit().frame(width: 30, height: 16)
                Image(systemName: "heart").resizable().scaledToFill().frame(width: 16, height: 16).clipped()
                Image(systemName: "bolt").resizable().aspectRatio(contentMode: .fit).frame(width: 24, height: 12)
            }
            HStack {
                Image(systemName: "cloud.sun.fill").symbolRenderingMode(.monochrome).foregroundStyle(.red)
                Image(systemName: "cloud.sun.fill").renderingMode(.template).foregroundStyle(.green)
                Image(systemName: "person").symbolVariant(.fill)
                Image(systemName: "person").imageScale(.small)
                Image(systemName: "gear").foregroundStyle(.orange).font(.body)
            }
            HStack {
                Image(systemName: "star").resizable().renderingMode(.template).interpolation(.none).antialiased(true).frame(width: 18, height: 18)
                Image(systemName: "circle.fill").resizable(resizingMode: .stretch).frame(width: 30, height: 10)
            }
        }
        .padding()
    }
}
