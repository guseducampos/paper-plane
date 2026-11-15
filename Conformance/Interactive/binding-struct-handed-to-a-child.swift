import SwiftUI

struct Item {
    var title: String
    var done: Bool
    var count: Int
}

struct Row: View {
    @Binding var item: Item

    var body: some View {
        HStack {
            Text("\(item.title) \(item.count)")
            Toggle("Done", isOn: $item.done)
            Button("Plus") { item.count += 1 }
            Button("Flip") { item.done.toggle() }
        }
    }
}

struct Detail: View {
    @Binding var item: Item

    var body: some View {
        VStack {
            TextField("Title", text: $item.title)
            Row(item: $item)
        }
    }
}

struct ContentView: View {
    @State private var items = [Item(title: "a", done: false, count: 0), Item(title: "b", done: true, count: 5)]
    @State private var featured = Item(title: "f", done: false, count: 1)

    var body: some View {
        VStack {
            ForEach(items.indices, id: \.self) { index in
                Row(item: $items[index])
            }
            Detail(item: $featured)
            Text("\(items[0].count) \(items[1].done ? "on" : "off") \(featured.title) \(featured.count) \(featured.done ? "on" : "off")")
        }
        .frame(width: 320)
    }
}
