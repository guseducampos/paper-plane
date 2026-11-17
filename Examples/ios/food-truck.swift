import SwiftUI
import Charts

enum Donut: String, CaseIterable, Identifiable {
    case glazed = "Glazed"
    case chocolate = "Chocolate"
    case sprinkles = "Sprinkles"
    case maple = "Maple"
    case lemon = "Lemon"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .glazed: .orange
        case .chocolate: .brown
        case .sprinkles: .pink
        case .maple: .yellow
        case .lemon: .green
        }
    }
}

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
        case .completed: .secondary
        }
    }
}

struct OrderItem: Hashable {
    let donut: Donut
    let count: Int
}

struct Order: Identifiable, Hashable {
    let id: Int
    let customer: String
    let items: [OrderItem]
    var status: OrderStatus

    var totalCount: Int { items.reduce(0) { $0 + $1.count } }

    func count(of donut: Donut) -> Int {
        items.filter { $0.donut == donut }.reduce(0) { $0 + $1.count }
    }
    var total: Double { Double(totalCount) * 2.5 }
}

struct DailySales: Identifiable {
    let id = UUID()
    let day: String
    let sales: Int
}

@MainActor
@Observable
final class TruckModel {
    var orders: [Order] = [
        Order(id: 1041, customer: "Maya", items: [OrderItem(donut: .glazed, count: 3), OrderItem(donut: .sprinkles, count: 2)], status: .placed),
        Order(id: 1042, customer: "Theo", items: [OrderItem(donut: .chocolate, count: 6)], status: .preparing),
        Order(id: 1043, customer: "Priya", items: [OrderItem(donut: .maple, count: 2), OrderItem(donut: .lemon, count: 2), OrderItem(donut: .glazed, count: 1)], status: .ready),
        Order(id: 1044, customer: "Sam", items: [OrderItem(donut: .sprinkles, count: 12)], status: .completed),
        Order(id: 1045, customer: "Lena", items: [OrderItem(donut: .lemon, count: 4)], status: .completed),
    ]

    let weekSales: [DailySales] = [
        DailySales(day: "Mon", sales: 120),
        DailySales(day: "Tue", sales: 98),
        DailySales(day: "Wed", sales: 143),
        DailySales(day: "Thu", sales: 132),
        DailySales(day: "Fri", sales: 188),
        DailySales(day: "Sat", sales: 240),
        DailySales(day: "Sun", sales: 205),
    ]

    var donutTotals: [(donut: Donut, count: Int)] {
        Donut.allCases.map { donut in
            (donut: donut, count: orders.reduce(0) { $0 + $1.count(of: donut) })
        }
        .sorted { $0.count > $1.count }
    }

    var revenue: Double { orders.map(\.total).reduce(0, +) }
    var openOrders: Int { orders.filter { $0.status != .completed }.count }

    func advance(_ order: Order) {
        guard let index = orders.firstIndex(where: { $0.id == order.id }) else { return }
        let all = OrderStatus.allCases
        if let next = all.firstIndex(of: order.status).map({ $0 + 1 }), next < all.count {
            orders[index].status = all[next]
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(tint)
            Text(value)
                .font(.title.bold())
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.gray.opacity(0.12), in: .rect(cornerRadius: 16))
    }
}

struct DashboardView: View {
    @Environment(TruckModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        StatCard(title: "Revenue", value: model.revenue.formatted(.currency(code: "USD")), systemImage: "dollarsign.circle", tint: .green)
                        StatCard(title: "Open", value: "\(model.openOrders)", systemImage: "bag", tint: .orange)
                    }
                    VStack(alignment: .leading) {
                        Text("Sales This Week")
                            .font(.headline)
                        Chart(model.weekSales) { day in
                            BarMark(x: .value("Day", day.day), y: .value("Sales", day.sales))
                                .foregroundStyle(Color.pink.gradient)
                                .cornerRadius(4)
                        }
                        .frame(height: 200)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.12), in: .rect(cornerRadius: 16))
                    VStack(alignment: .leading) {
                        Text("Top Donuts")
                            .font(.headline)
                        Chart(model.donutTotals, id: \.donut) { entry in
                            BarMark(x: .value("Donut", entry.donut.rawValue), y: .value("Count", entry.count))
                                .foregroundStyle(entry.donut.color)
                                .cornerRadius(4)
                        }
                        .frame(height: 200)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.12), in: .rect(cornerRadius: 16))
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Food Truck")
        }
    }
}

struct OrderRow: View {
    let order: Order

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Order #\(order.id)")
                    .font(.headline)
                Text("\(order.customer) · \(order.totalCount) donuts")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(order.status.rawValue)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(order.status.color.opacity(0.15), in: .capsule)
                .foregroundStyle(order.status.color)
        }
    }
}

struct OrderDetailView: View {
    @Environment(TruckModel.self) private var model
    let orderID: Int

    var body: some View {
        if let order = model.orders.first(where: { $0.id == orderID }) {
            List {
                Section("Items") {
                    ForEach(order.items, id: \.donut) { item in
                        LabeledContent(item.donut.rawValue, value: "×\(item.count)")
                    }
                }
                Section {
                    LabeledContent("Total", value: order.total, format: .currency(code: "USD"))
                    LabeledContent("Status", value: order.status.rawValue)
                }
                if order.status != .completed {
                    Button("Advance Status") {
                        model.advance(order)
                    }
                }
            }
            .navigationTitle("Order #\(order.id)")
        }
    }
}

struct OrdersView: View {
    @Environment(TruckModel.self) private var model
    @State private var searchText = ""

    var filtered: [Order] {
        guard !searchText.isEmpty else { return model.orders }
        return model.orders.filter { $0.customer.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { order in
                NavigationLink(value: order.id) {
                    OrderRow(order: order)
                }
                .swipeActions {
                    if order.status != .completed {
                        Button("Advance") { model.advance(order) }
                            .tint(.green)
                    }
                }
            }
            .navigationTitle("Orders")
            .navigationDestination(for: Int.self) { id in
                OrderDetailView(orderID: id)
            }
            .searchable(text: $searchText, prompt: "Customer")
            .overlay {
                if filtered.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }
}

struct ContentView: View {
    @State private var model = TruckModel()

    var body: some View {
        TabView {
            Tab("Dashboard", systemImage: "chart.bar.xaxis") {
                DashboardView()
            }
            Tab("Orders", systemImage: "list.bullet.rectangle") {
                OrdersView()
            }
            .badge(model.openOrders)
        }
        .tint(.pink)
        .environment(model)
    }
}
