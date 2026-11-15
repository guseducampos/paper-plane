import Charts
import SwiftUI

struct ContentView: View {
    let colors: [Color] = [.orange, .pink]
    let tint = Color.teal

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(width: 40, height: 30)
                LinearGradient(gradient: Gradient(colors: [Color.red, tint]), startPoint: .top, endPoint: .bottom)
                    .frame(width: 40, height: 30)
                RadialGradient(colors: colors, center: .center, startRadius: 2, endRadius: 20)
                    .frame(width: 40, height: 30)
                AngularGradient(colors: [.red, .yellow, .green], center: .center)
                    .frame(width: 40, height: 30)
                AngularGradient(colors: [.blue, .mint], center: UnitPoint(x: 0.3, y: 0.6), startAngle: .degrees(0), endAngle: .degrees(270))
                    .frame(width: 40, height: 30)
                EllipticalGradient(colors: [.indigo, .white], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.6)
                    .frame(width: 40, height: 30)
            }
            HStack {
                Circle().fill(LinearGradient(colors: [.purple, .blue], startPoint: .top, endPoint: .bottom)).frame(width: 30, height: 30)
                Circle().fill(.linearGradient(colors: [.green, .yellow], startPoint: .leading, endPoint: .trailing)).frame(width: 30, height: 30)
                Circle().fill(.radialGradient(colors: [.white, .red], center: .center, startRadius: 1, endRadius: 15)).frame(width: 30, height: 30)
                Circle().fill(.angularGradient(colors: [.red, .blue], center: .center, startAngle: .zero, endAngle: .degrees(360))).frame(width: 30, height: 30)
                Circle().fill(.conicGradient(colors: [.orange, .purple], center: .center)).frame(width: 30, height: 30)
                Circle().fill(.ellipticalGradient(colors: [.cyan, .black], center: .center)).frame(width: 30, height: 30)
                Circle().fill(Gradient(colors: [.red, .blue])).frame(width: 30, height: 30)
                Circle().fill(Color.blue.gradient).frame(width: 30, height: 30)
                Circle().fill(tint.gradient).frame(width: 30, height: 30)
                Circle().fill(LinearGradient.linearGradient(colors: colors, startPoint: .top, endPoint: .bottom)).frame(width: 30, height: 30)
            }
            Text("Background gradient").padding(4).background(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing))
            Text("Overlay gradient").padding(4).overlay(LinearGradient(colors: [.clear, .blue.opacity(0.5)], startPoint: .leading, endPoint: .trailing))
            Text("Foreground gradient").font(.title2).bold().foregroundStyle(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing))
            Text("Text style gradient").foregroundStyle(.linearGradient(colors: [.green, .blue], startPoint: .top, endPoint: .bottom)).bold()
            VStack {
                Text("Styled").padding(4).background(.background)
            }
            .backgroundStyle(LinearGradient(colors: [.mint, .teal], startPoint: .top, endPoint: .bottom))
            Chart {
                BarMark(x: .value("Kind", "a"), y: .value("Value", 3)).foregroundStyle(LinearGradient(colors: [.red, .blue], startPoint: .bottom, endPoint: .top))
                BarMark(x: .value("Kind", "b"), y: .value("Value", 4)).foregroundStyle(Color.green.gradient)
            }
            .frame(height: 60)
        }
        .padding()
    }
}
