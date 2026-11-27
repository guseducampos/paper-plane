import Charts
import SwiftUI

struct ContentView: View {
    let first = Date(timeIntervalSince1970: 1_700_000_000)

    func at(_ hours: Double) -> Date {
        first.addingTimeInterval(hours * 3_600)
    }

    var body: some View {
        VStack(spacing: 8) {
            Chart {
                ForEach(0..<5, id: \.self) { index in
                    AreaMark(x: .value("Step", index), y: .value("Time", at(Double(index * 2))))
                        .opacity(0.4)
                    RectangleMark(x: .value("Step", index), y: .value("Time", at(Double(index * 3))), width: .fixed(8), height: .fixed(8))
                        .foregroundStyle(.red)
                }
            }
            .frame(height: 100)
            Chart {
                RuleMark(x: .value("Row", "rule"), yStart: .value("Start", at(0)), yEnd: .value("End", at(5)))
                RectangleMark(x: .value("Row", "a"), yStart: .value("Start", at(1)), yEnd: .value("End", at(4)), width: .fixed(20))
                    .foregroundStyle(.orange)
            }
            .frame(height: 100)
            Chart {
                ForEach(0..<4, id: \.self) { index in
                    AreaMark(x: .value("Step", index), yStart: .value("Low", at(Double(index))), yEnd: .value("High", at(Double(index) + 3)))
                        .opacity(0.5)
                }
            }
            .frame(height: 100)
            Chart {
                RectangleMark(xStart: .value("From", first), xEnd: .value("To", first.addingTimeInterval(86_400 * 2)), yStart: .value("Start", at(2)), yEnd: .value("End", at(8)))
                RectangleMark(xStart: .value("From", first.addingTimeInterval(86_400)), xEnd: .value("To", first.addingTimeInterval(86_400 * 3)), yStart: .value("Start", at(6)), yEnd: .value("End", at(10)))
                    .foregroundStyle(.green.opacity(0.6))
            }
            .frame(height: 100)
        }
        .padding()
        .frame(width: 320)
    }
}
