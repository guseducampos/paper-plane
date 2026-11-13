import SwiftUI
import Charts

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AnyShape(Circle()).frame(width: 20, height: 20)
            Text("Any shape clip").padding(4).background(Color.yellow).clipShape(AnyShape(Capsule()))
            Text("Content shape").contentShape(Rectangle())
            Text("Interaction shape").contentShape(.interaction, Circle())
            UnevenRoundedRectangle(topLeadingRadius: 8).fill(.red).frame(width: 30, height: 20)
            Capsule(style: .circular).strokeBorder().frame(width: 40, height: 16)
            ContainerRelativeShape().frame(width: 10, height: 10)
            Path().frame(width: 5, height: 5)
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).clipShape(Capsule())
            }
            .frame(height: 50)
        }
        .padding()
    }
}
