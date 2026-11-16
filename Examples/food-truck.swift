import Charts
import SwiftUI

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

    var next: OrderStatus {
        switch self {
        case .placed: .preparing
        case .preparing: .ready
        case .ready: .completed
        case .completed: .completed
        }
    }
}

struct Donut: Identifiable, Hashable {
    let id: Int
    let name: String
    let color: Color

    static let all = [
        Donut(id: 0, name: "Classic", color: .brown),
        Donut(id: 1, name: "Strawberry", color: .pink),
        Donut(id: 2, name: "Blueberry", color: .indigo),
        Donut(id: 3, name: "Matcha", color: .green),
        Donut(id: 4, name: "Lemon", color: .yellow),
    ]
}

struct Order: Identifiable, Hashable {
    let id: Int
    let donut: Donut
    let quantity: Int
    var status: OrderStatus
    let city: String

    var number: String { "Order#\(id)" }
    var total: Double { Double(quantity) * 2.5 }

    static let samples: [Order] = (0..<12).map { index in
        Order(
            id: 1200 + index,
            donut: Donut.all[index % 5],
            quantity: (index * 7) % 9 + 1,
            status: OrderStatus.allCases[index % 4],
            city: ["San Francisco", "Cupertino", "London"][index % 3]
        )
    }
}

struct DailySales: Identifiable {
    let day: String
    let count: Int

    var id: String { day }

    static let month = [
        DailySales(day: "Week 1", count: 310), DailySales(day: "Week 2", count: 355),
        DailySales(day: "Week 3", count: 402), DailySales(day: "Week 4", count: 443),
    ]

    static let week = [
        DailySales(day: "Mon", count: 42), DailySales(day: "Tue", count: 38), DailySales(day: "Wed", count: 55),
        DailySales(day: "Thu", count: 61), DailySales(day: "Fri", count: 80), DailySales(day: "Sat", count: 96),
        DailySales(day: "Sun", count: 71),
    ]
}

struct DonutTotal: Identifiable {
    let name: String
    let count: Int

    var id: String { name }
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
        .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct DashboardView: View {
    let orders: [Order]
    @State private var showsMonth = false

    var donutTotals: [DonutTotal] {
        Donut.all.map { donut in
            DonutTotal(name: donut.name, count: orders.filter { $0.donut.id == donut.id }.reduce(0) { $0 + $1.quantity })
        }
        .sorted { $0.count > $1.count }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    StatCard(title: "Orders", value: "\(orders.count)", systemImage: "shippingbox", tint: .blue)
                    StatCard(title: "Donuts", value: "\(orders.reduce(0) { $0 + $1.quantity })", systemImage: "circle.circle", tint: .pink)
                    StatCard(title: "Revenue", value: orders.reduce(0) { $0 + $1.total }.formatted(.currency(code: "USD")), systemImage: "dollarsign.circle", tint: .green)
                }
                HStack {
                    Text(showsMonth ? "Sales this month" : "Sales this week").font(.headline)
                    Spacer()
                    Button("Week") { showsMonth = false }
                        .disabled(!showsMonth)
                    Button("Month") { showsMonth = true }
                        .disabled(showsMonth)
                }
                GroupBox {
                    Chart(showsMonth ? DailySales.month : DailySales.week) { day in
                        BarMark(x: .value("Day", day.day), y: .value("Donuts", day.count))
                            .foregroundStyle(.pink)
                    }
                    .frame(height: 200)
                }
                GroupBox("Top donuts") {
                    Chart(donutTotals) { entry in
                        BarMark(x: .value("Count", entry.count), y: .value("Donut", entry.name))
                            .foregroundStyle(by: .value("Donut", entry.name))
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
                Text(order.number).font(.headline)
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
        .padding(.vertical, 2)
    }
}

struct OrderDetailView: View {
    @Binding var order: Order

    var body: some View {
        Form {
            Section("Order") {
                LabeledContent("Number", value: order.number)
                LabeledContent("Donut", value: order.donut.name)
                LabeledContent("Quantity", value: "\(order.quantity)")
                LabeledContent("Total", value: order.total.formatted(.currency(code: "USD")))
                LabeledContent("City", value: order.city)
            }
            Section("Status") {
                LabeledContent("Current", value: order.status.rawValue)
                Button("Advance Status") {
                    order.status = order.status.next
                }
                .disabled(order.status == .completed)
            }
        }
        .navigationTitle(order.number)
    }
}

struct OrdersView: View {
    @Binding var orders: [Order]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                ForEach($orders) { $order in
                    NavigationLink {
                        OrderDetailView(order: $order)
                    } label: {
                        OrderRow(order: order)
                    }
                    .buttonStyle(.plain)
                    Divider()
                }
            }
            .padding()
        }
        .navigationTitle("Orders")
    }
}

struct ContentView: View {
    @State private var orders = Order.samples

    var body: some View {
        TabView {
            Tab("Dashboard", systemImage: "chart.bar") {
                NavigationStack { DashboardView(orders: orders) }
            }
            Tab("Orders", systemImage: "list.bullet") {
                NavigationStack { OrdersView(orders: $orders) }
            }
        }
        .frame(minWidth: 640, minHeight: 640)
    }
}
