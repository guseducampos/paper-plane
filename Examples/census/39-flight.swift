import SwiftUI

struct Flight {
    let number: String
    let from: String
    let to: String
    let departs: String
    let arrives: String
    let gate: String
    let status: String
}

struct Airport: View {
    let code: String
    let time: String
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment) {
            Text(code).font(.system(size: 36, weight: .bold))
            Text(time).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

struct ContentView: View {
    let flight = Flight(number: "AB 123", from: "SFO", to: "JFK", departs: "08:15", arrives: "16:40", gate: "B12", status: "On time")

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                HStack {
                    Text(flight.number).font(.headline)
                    Spacer()
                    Text(flight.status)
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.green.opacity(0.2)))
                        .foregroundColor(.green)
                }
                HStack {
                    Airport(code: flight.from, time: flight.departs, alignment: .leading)
                    Spacer()
                    Image(systemName: "airplane").font(.title)
                    Spacer()
                    Airport(code: flight.to, time: flight.arrives, alignment: .trailing)
                }
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            Rectangle()
                .fill(.clear)
                .frame(height: 1)
                .overlay(Line().stroke(style: StrokeStyle(lineWidth: 2, dash: [6])).foregroundColor(.gray))
            HStack {
                VStack(alignment: .leading) {
                    Text("GATE").font(.caption2)
                    Text(flight.gate).font(.title3).bold()
                }
                Spacer()
                Image(systemName: "qrcode").font(.system(size: 44))
            }
            .padding()
            .background(Color.blue.opacity(0.1))
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding()
    }
}

struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
