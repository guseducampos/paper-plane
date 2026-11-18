import SwiftUI

struct Meter: View {
    let value: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.gray.opacity(0.3))
                Capsule().fill(.teal).frame(width: proxy.size.width * value)
            }
        }
        .frame(height: 12)
    }
}

struct ContentView: View {
    let values = [0.2, 0.55, 0.9]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(values.indices, id: \.self) { index in
                HStack {
                    Text("\(Int(values[index] * 100))%")
                        .frame(width: 44, alignment: .leading)
                    Meter(value: values[index])
                }
            }
            ForEach(0..<2) { index in
                GeometryReader { proxy in
                    Rectangle()
                        .fill(index == 0 ? .pink : .mint)
                        .frame(width: proxy.size.width / Double(index + 2), height: proxy.size.height)
                }
                .frame(height: 14)
            }
        }
        .padding()
        .frame(width: 260)
    }
}
