import Charts
import SwiftUI

struct ContentView: View {
    let first = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        VStack(spacing: 8) {
            Chart {
                BarMark(x: .value("Task", "a"), yStart: .value("Start", first), yEnd: .value("End", first.addingTimeInterval(7_200)))
                BarMark(x: .value("Task", "b"), yStart: .value("Start", first.addingTimeInterval(3_600)), yEnd: .value("End", first.addingTimeInterval(14_400)))
            }
            .frame(height: 110)
            Chart {
                RuleMark(xStart: .value("Start", first), xEnd: .value("End", first.addingTimeInterval(86_400 * 2)), y: .value("Row", "rule"))
                RectangleMark(xStart: .value("Start", first.addingTimeInterval(86_400)), xEnd: .value("End", first.addingTimeInterval(86_400 * 3)), y: .value("Row", "box"))
                    .foregroundStyle(.orange)
            }
            .frame(height: 110)
            Chart {
                ForEach(0..<4, id: \.self) { index in
                    AreaMark(
                        xStart: .value("Start", first.addingTimeInterval(Double(index) * 21_600)),
                        xEnd: .value("End", first.addingTimeInterval(Double(index) * 21_600 + 86_400)),
                        y: .value("Band", Double(index))
                    )
                    .opacity(0.4)
                }
            }
            .frame(height: 80)
            Chart {
                ForEach(0..<6, id: \.self) { index in
                    LineMark(x: .value("Step", index), y: .value("Time", first.addingTimeInterval(Double(index * index) * 1_800)))
                }
            }
            .frame(height: 110)
        }
        .padding()
        .frame(width: 320)
    }
}
