import SwiftUI

enum Level {
    case low, middle, high
}

struct Tag: View {
    let name: String

    var body: some View {
        Text(name)
            .padding(4)
            .background(Color.mint)
    }
}

struct ContentView: View {
    let isDone = true
    let level = Level.middle

    var body: some View {
        VStack(spacing: 8) {
            status
            icon
            tag
            levelText
            levelTag(.high)
        }
        .padding()
    }

    var status: some View {
        if isDone { Text("Done").bold() } else { Text("Open") }
    }

    var icon: some View {
        if isDone {
            Image(systemName: "checkmark.circle")
        } else if level == .low {
            Image(systemName: "circle")
        } else {
            Image(systemName: "circle.dashed")
        }
    }

    var tag: some View {
        if isDone { Tag(name: "finished") } else { Tag(name: "pending") }
    }

    var levelText: some View {
        switch level {
        case .low: Text("Low")
        case .middle: Text("Middle")
        case .high: Text("High")
        }
    }

    func levelTag(_ value: Level) -> some View {
        switch value {
        case .low: Tag(name: "low")
        default: Tag(name: "not low")
        }
    }
}
