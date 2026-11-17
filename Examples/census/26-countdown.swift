import SwiftUI

struct ContentView: View {
    let target = Calendar.current.date(byAdding: .day, value: 10, to: Date())!
    @State private var now = Date()

    var remaining: DateComponents {
        Calendar.current.dateComponents([.day, .hour, .minute, .second], from: now, to: target)
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Launch in").font(.title)
            HStack(spacing: 16) {
                unit(remaining.day ?? 0, "days")
                unit(remaining.hour ?? 0, "hours")
                unit(remaining.minute ?? 0, "min")
                unit(remaining.second ?? 0, "sec")
            }
            Text(target, style: .date).foregroundStyle(.secondary)
        }
        .padding()
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                now = Date()
            }
        }
    }

    func unit(_ value: Int, _ label: String) -> some View {
        VStack {
            Text("\(value)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
            Text(label).font(.caption)
        }
        .frame(width: 70)
        .padding(.vertical, 12)
        .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}
