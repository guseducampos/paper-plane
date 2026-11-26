import SwiftUI

struct Choice: View {
    let level: Int

    var body: some View {
        let title = "Level \(level)"
        return switch level {
        case 0: Text("none")
        default: Text(title)
        }
    }
}

struct Flagged: View {
    let flag: Bool

    var body: some View {
        var header = "T"
        header += "!"
        var rows = [1]
        rows.append(2)
        let title = header + " \(rows.count)"
        return if flag { Text(title) } else { Text("b") }
    }

    var header: some View {
        Text("helper")
    }

    var rows: some View {
        Text("rows")
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Flagged(flag: true)
            Flagged(flag: false)
            Choice(level: 2)
            Choice(level: 0)
        }
        .padding()
    }
}
