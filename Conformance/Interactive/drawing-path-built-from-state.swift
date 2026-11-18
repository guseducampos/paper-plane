import SwiftUI

struct ContentView: View {
    @State private var values: [Double] = [2, 5, 3]

    var line: Path {
        var path = Path()
        let maximum = values.max() ?? 1
        for (index, value) in values.enumerated() {
            let point = CGPoint(x: Double(index) * 30, y: 60 - value / maximum * 60)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }

    var body: some View {
        VStack(spacing: 12) {
            line
                .stroke(.purple, lineWidth: 2)
                .frame(width: 240, height: 60)
            Button("Add point") {
                values.append(Double(values.count * 3 % 7 + 1))
                print(values.count)
            }
        }
        .padding()
    }
}
