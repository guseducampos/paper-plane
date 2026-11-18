import SwiftUI

struct ContentView: View {
    let box = CGRect(x: 4, y: 4, width: 92, height: 52)

    var body: some View {
        HStack(spacing: 10) {
            Path(box).fill(.red)
                .frame(width: 100, height: 60)
            Path(roundedRect: box, cornerRadius: 14).fill(.teal)
                .frame(width: 100, height: 60)
            Path(roundedRect: box, cornerSize: CGSize(width: 20, height: 10)).stroke(.indigo, lineWidth: 4)
                .frame(width: 100, height: 60)
            Path(ellipseIn: box.insetBy(dx: 10, dy: 0)).fill(.pink)
                .frame(width: 100, height: 60)
            Path().fill(.black)
                .frame(width: 10, height: 60)
        }
        .padding()
    }
}
