import SwiftUI

struct ContentView: View {
    @State private var point = CGPoint(x: 24, y: 36)
    @State private var offset = CGSize.zero

    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 10)
                .fill(.teal.opacity(0.3))
                .frame(width: 140, height: 60)
                .onTapGesture(coordinateSpace: .local) { location in
                    point = location
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { value in
                            offset = value.translation
                        }
                        .onEnded { value in
                            offset = value.predictedEndTranslation
                        }
                )
            Circle()
                .fill(.indigo)
                .frame(width: 28, height: 28)
                .gesture(
                    SpatialTapGesture(count: 2)
                        .onEnded { value in
                            point = value.location
                        }
                )
            Text("\(Int(point.x)),\(Int(point.y)) \(Int(offset.width))")
        }
        .padding()
    }
}
