import SwiftUI

enum Op: String {
    case add = "+", sub = "-", mul = "×", div = "÷"
}

struct ContentView: View {
    @State private var display = "0"
    @State private var stored: Double?
    @State private var pending: Op?
    @State private var fresh = true

    let rows: [[String]] = [
        ["7", "8", "9", "÷"],
        ["4", "5", "6", "×"],
        ["1", "2", "3", "-"],
        ["0", ".", "=", "+"]
    ]

    func press(_ key: String) {
        switch key {
        case "0"..."9", ".":
            if fresh { display = key == "." ? "0." : key; fresh = false }
            else { display += key }
        case "=":
            compute()
            pending = nil
        default:
            compute()
            pending = Op(rawValue: key)
            stored = Double(display)
            fresh = true
        }
    }

    func compute() {
        guard let a = stored, let op = pending, let b = Double(display) else { return }
        let result: Double
        switch op {
        case .add: result = a + b
        case .sub: result = a - b
        case .mul: result = a * b
        case .div: result = b == 0 ? 0 : a / b
        }
        display = result == result.rounded() ? String(Int(result)) : String(result)
        stored = result
        fresh = true
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(display)
                .font(.system(size: 56))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding()
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in
                        Button(key) { press(key) }
                            .font(.title)
                            .frame(width: 70, height: 70)
                            .background(Color.orange.opacity(0.8))
                            .foregroundColor(.white)
                            .clipShape(Circle())
                    }
                }
            }
            Button("C") {
                display = "0"; stored = nil; pending = nil; fresh = true
            }
        }
        .padding()
    }
}
