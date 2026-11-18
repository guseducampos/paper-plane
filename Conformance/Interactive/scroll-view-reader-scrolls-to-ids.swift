import SwiftUI

struct ContentView: View {
    @State private var rows = Array(0..<30)
    @State private var target = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 4) {
                    Text("Start").id("start")
                    ForEach(rows, id: \.self) { row in
                        Text("Row \(row)")
                            .frame(maxWidth: .infinity)
                            .padding(4)
                            .background(row % 2 == 0 ? Color.yellow : Color.mint)
                    }
                    Text("End").id("end")
                    Text("Finish").id("finish")
                }
            }
            .frame(height: 150)
            .onChange(of: target) {
                proxy.scrollTo(target, anchor: .top)
            }
            HStack {
                Button("End") { proxy.scrollTo("end", anchor: .bottom) }
                Button("Middle") { target = 15 }
                Button("Start") { proxy.scrollTo("start") }
                Button("Add") {
                    rows.append(rows.count)
                    target = rows.count - 1
                }
                Button("Finish") {
                    Task { proxy.scrollTo("finish", anchor: .center) }
                }
            }
        }
        .frame(width: 320, height: 220)
    }
}
