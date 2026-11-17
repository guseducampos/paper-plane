import SwiftUI
import Charts

enum OrderStatus: String, CaseIterable {
    case placed = "Placed"
    case preparing = "Preparing"
    case ready = "Ready"
    case completed = "Completed"

    var color: Color {
        switch self {
        case .placed: .blue
        case .preparing: .orange
        case .ready: .green
        case .completed: .gray
        }
    }
}

struct Donut: Identifiable, Hashable {
    let id: Int
    let name: String
    let color: Color
}

struct Order: Identifiable, Hashable {
    let id: String
    let donut: Donut
    let quantity: Int
    var status: OrderStatus
    let placed: Date
    let city: String

    var total: Double { Double(quantity) * 2.5 }
}

struct DailySales: Identifiable {
    let id = UUID()
    let day: String
    let count: Int
}

let donuts = [
    Donut(id: 0, name: "Classic", color: .brown),
    Donut(id: 1, name: "Strawberry", color: .pink),
    Donut(id: 2, name: "Blueberry", color: .indigo),
    Donut(id: 3, name: "Matcha", color: .green),
    Donut(id: 4, name: "Lemon", color: .yellow),
]

@Observable
final class TruckModel {
    var orders: [Order] = {
        let cities = ["San Francisco", "Cupertino", "London"]
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        return (0..<14).map { index in
            Order(
                id: "Order#\(1200 + index)",
                donut: donuts[index % donuts.count],
                quantity: (index * 7) % 9 + 1,
                status: OrderStatus.allCases[index % 4],
                placed: base.addingTimeInterval(Double(index) * -1800),
                city: cities[index % cities.count]
            )
        }
    }()

    let weekly: [DailySales] = [
        DailySales(day: "Mon", count: 42), DailySales(day: "Tue", count: 38), DailySales(day: "Wed", count: 55),
        DailySales(day: "Thu", count: 61), DailySales(day: "Fri", count: 80), DailySales(day: "Sat", count: 96),
        DailySales(day: "Sun", count: 71),
    ]

    var donutTotals: [(donut: Donut, count: Int)] {
        donuts.map { donut in
            (donut, orders.filter { $0.donut == donut }.reduce(0) { $0 + $1.quantity })
        }
        .sorted { $0.count > $1.count }
    }

    func advance(_ order: Order) {
        guard let index = orders.firstIndex(of: order) else { return }
        let all = OrderStatus.allCases
        let next = (all.firstIndex(of: order.status)! + 1) % all.count
        orders[index].status = all[next]
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(tint)
            Text(value)
                .font(.title.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct DashboardView: View {
    let model: TruckModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    StatCard(title: "Orders", value: "\(model.orders.count)", systemImage: "shippingbox", tint: .blue)
                    StatCard(title: "Donuts", value: "\(model.orders.reduce(0) { $0 + $1.quantity })", systemImage: "circle.circle", tint: .pink)
                    StatCard(title: "Revenue", value: model.orders.reduce(0) { $0 + $1.total }.formatted(.currency(code: "USD")), systemImage: "dollarsign.circle", tint: .green)
                }
                GroupBox("Sales this week") {
                    Chart(model.weekly) { day in
                        BarMark(x: .value("Day", day.day), y: .value("Donuts", day.count))
                            .foregroundStyle(.pink.gradient)
                            .cornerRadius(4)
                    }
                    .frame(height: 200)
                }
                GroupBox("Top donuts") {
                    Chart(model.donutTotals, id: \.donut.id) { entry in
                        BarMark(x: .value("Count", entry.count), y: .value("Donut", entry.donut.name))
                            .foregroundStyle(by: .value("Donut", entry.donut.name))
                            .annotation(position: .trailing) {
                                Text("\(entry.count)").font(.caption)
                            }
                    }
                    .chartLegend(.hidden)
                    .frame(height: 180)
                }
            }
            .padding()
        }
        .navigationTitle("Food Truck")
    }
}

struct OrderRow: View {
    let order: Order

    var body: some View {
        HStack {
            Circle().fill(order.donut.color).frame(width: 28, height: 28)
            VStack(alignment: .leading) {
                Text(order.id).font(.headline)
                Text("\(order.quantity) × \(order.donut.name)").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text(order.status.rawValue)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(order.status.color.opacity(0.2), in: Capsule())
                .foregroundStyle(order.status.color)
        }
    }
}

struct OrderDetailView: View {
    let order: Order
    let model: TruckModel

    var body: some View {
        Form {
            Section("Order") {
                LabeledContent("Number", value: order.id)
                LabeledContent("Donut", value: order.donut.name)
                LabeledContent("Quantity", value: "\(order.quantity)")
                LabeledContent("Total", value: order.total, format: .currency(code: "USD"))
                LabeledContent("City", value: order.city)
            }
            Section("Status") {
                LabeledContent("Current", value: order.status.rawValue)
                Button("Advance Status") { model.advance(order) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(order.id)
    }
}

struct OrdersView: View {
    let model: TruckModel
    @State private var search = ""

    var filtered: [Order] {
        search.isEmpty ? model.orders : model.orders.filter { $0.donut.name.localizedCaseInsensitiveContains(search) || $0.id.contains(search) }
    }

    var body: some View {
        List(filtered) { order in
            NavigationLink(value: order) {
                OrderRow(order: order)
            }
        }
        .searchable(text: $search)
        .navigationTitle("Orders")
        .navigationDestination(for: Order.self) { order in
            OrderDetailView(order: order, model: model)
        }
    }
}

struct ContentView: View {
    @State private var model = TruckModel()
    @State private var tab = 1

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { DashboardView(model: model) }
                .tabItem { Label("Dashboard", systemImage: "chart.bar") }
                .tag(0)
            NavigationStack { OrdersView(model: model) }
                .tabItem { Label("Orders", systemImage: "list.bullet") }
                .tag(1)
        }
        .frame(minWidth: 640, minHeight: 640)
    }
}
