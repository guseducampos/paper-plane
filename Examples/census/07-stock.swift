import SwiftUI
import Charts

struct Candle: Identifiable, Decodable {
    var id: String { date }
    let date: String
    let close: Double
}

struct ContentView: View {
    @State private var candles: [Candle] = []
    @State private var failed = false

    func fetch() async {
        guard let url = URL(string: "https://api.example.com/stocks/ACME/daily") else { return }
        do {
            var request = URLRequest(url: url)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                failed = true
                return
            }
            candles = try JSONDecoder().decode([Candle].self, from: data)
        } catch {
            failed = true
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ACME").font(.headline)
            if let last = candles.last {
                Text(last.close, format: .currency(code: "USD"))
                    .font(.largeTitle).bold()
            }
            if failed {
                Text("Could not load prices").foregroundColor(.red)
            }
            Chart(candles) { candle in
                LineMark(
                    x: .value("Date", candle.date),
                    y: .value("Close", candle.close)
                )
            }
            .frame(height: 240)
            Button("Reload") {
                failed = false
                Task { await fetch() }
            }
        }
        .padding()
        .task {
            await fetch()
        }
    }
}
