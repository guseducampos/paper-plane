import SwiftUI

func fraction(of proxy: GeometryProxy, _ part: Double) -> Double {
    proxy.size.width * part
}

struct ContentView: View {
    var body: some View {
        GeometryReader { outer in
            VStack(alignment: .leading, spacing: 6) {
                Text("outer \(Int(outer.size.width)) x \(Int(outer.size.height))")
                GeometryReader { inner in
                    let frame = inner.frame(in: .local)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("inner \(Int(frame.width)) x \(Int(frame.height)) at \(Int(frame.minX)), \(Int(frame.minY))")
                        Capsule()
                            .fill(.green)
                            .frame(width: fraction(of: inner, 0.75), height: 10)
                        Rectangle()
                            .fill(.indigo)
                            .frame(width: frame.midX, height: 10)
                    }
                }
                .frame(height: 60)
                .padding(.horizontal, 20)
            }
        }
        .frame(width: 260, height: 110)
        .padding()
    }
}
