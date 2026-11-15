import SwiftUI

struct Row: View {
    let alignment: HorizontalAlignment
    let weight: Font.Weight

    var body: some View {
        VStack(alignment: alignment) {
            Text("Leading title").fontWeight(weight)
            Text("x")
        }
        .frame(width: 160)
        .border(.gray)
    }
}

struct ContentView: View {
    let edges: Edge.Set = [.top, .horizontal]
    let none: Edge.Set = []
    let vertical: VerticalAlignment = .bottom
    let textAlignment = TextAlignment.trailing
    let design: Font.Design = .rounded
    let frameAlignment: Alignment = .topLeading
    let weights: [Font.Weight] = [.heavy, .thin]
    @State private var align: HorizontalAlignment = .trailing

    func stack(_ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment) {
            Text("a")
            Text("bbbb")
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Row(alignment: .leading, weight: .bold)
            Row(alignment: align, weight: weights[1])
            HStack(alignment: vertical) {
                Text("Big").font(.title)
                Text("small")
            }
            Text("one\ntwo three").multilineTextAlignment(textAlignment)
            Text("Rounded").fontDesign(design)
            Text("Padded").padding(edges, 12).background(.yellow)
            Text("Padded literal").padding([.top, .horizontal]).background(.mint)
            Text("Not padded").padding(none, 20).background(.orange)
            Text("Mixed").padding([edges, .bottom], 4).background(.pink)
            Text("Corner").frame(width: 120, height: 30, alignment: frameAlignment).border(.gray)
            Text("Weighted").fontWeight(Font.Weight.black)
            stack(.trailing)
        }
    }
}
