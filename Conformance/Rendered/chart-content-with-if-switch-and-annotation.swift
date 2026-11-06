import Charts
import SwiftUI

enum Style {
    case bars
    case points
}

struct Plot: View {
    let style: Style
    let showsGoal: Bool
    let goal: Double?

    var body: some View {
        Chart {
            ForEach([4, 8, 5], id: \.self) { value in
                switch style {
                case .bars:
                    BarMark(x: .value("Name", "\(value)"), y: .value("Value", value))
                case .points:
                    PointMark(x: .value("Name", "\(value)"), y: .value("Value", value))
                }
            }
            if showsGoal, let goal {
                RuleMark(y: .value("Goal", goal))
                    .annotation(position: .top, alignment: .leading) {
                        Text("Goal")
                            .font(.caption)
                    }
            }
        }
        .frame(width: 220, height: 120)
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Plot(style: .bars, showsGoal: true, goal: 6)
            Plot(style: .points, showsGoal: false, goal: 6)
        }
        .padding()
    }
}
