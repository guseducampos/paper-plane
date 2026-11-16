import SwiftUI

struct ContentView: View {
    @State private var selectedDate = Date(timeIntervalSince1970: 1_700_000_000)
    let today = Date(timeIntervalSince1970: 1_700_000_000)

    var days: [Date] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: today)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    let events: [String: [String]] = [
        "Tue": ["Standup", "Gym"],
        "Wed": ["Dentist"],
    ]

    func weekday(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text(selectedDate.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
            HStack {
                ForEach(days, id: \.self) { day in
                    let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                    VStack {
                        Text(weekday(day)).font(.caption)
                        Text(day.formatted(.dateTime.day()))
                            .frame(width: 28, height: 28)
                            .background(isSelected ? Color.accentColor.opacity(0.3) : Color.clear)
                            .clipShape(Circle())
                    }
                }
            }
            List(events[weekday(selectedDate), default: ["Nothing planned"]], id: \.self) { event in
                Text(event)
            }
            .frame(height: 90)
        }
        .padding()
        .frame(width: 360)
    }
}
