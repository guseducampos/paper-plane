import SwiftUI

struct Badge: View {
    let value: Int

    var body: some View {
        let doubled = value * 2
        var label = "Badge"
        label += " \(doubled)"
        return Text(label).bold()
    }
}

struct ContentView: View {
    let scores = [3, 1, 4, 1, 5]

    var body: some View {
        var total = 0
        for score in scores {
            total += score
        }
        let average = Double(total) / Double(scores.count)
        return VStack(alignment: .leading, spacing: 6) {
            Badge(value: total)
            Text("Average \(average, specifier: "%.1f")")
            header
            stars(3)
            counted(4)
        }
        .padding()
    }

    var header: some View {
        let title = "Scores"
        func decorated(_ text: String) -> String {
            "[" + text + "]"
        }
        return Text(decorated(title)).font(.headline)
    }

    func stars(_ count: Int) -> some View {
        var marks = ""
        for _ in 0..<count {
            marks += "*"
        }
        return HStack {
            Text(marks)
            Spacer()
        }
    }

    @ViewBuilder
    func counted(_ count: Int) -> some View {
        let next = count + 1
        return Text("Next \(next)")
    }
}
