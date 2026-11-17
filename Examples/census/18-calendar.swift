import SwiftUI

struct ContentView: View {
    @State private var selectedDate = Date()

    var days: [Date] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        return (0..<14).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    let events: [String: [String]] = [
        "Mon": ["Standup 9:00", "Lunch 12:30"],
        "Tue": ["Design review 11:00"],
        "Wed": ["Dentist 15:00"]
    ]

    func weekday(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text(selectedDate.formatted(.dateTime.month(.wide).year()))
                .font(.title).bold()
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(days, id: \.self) { day in
                        let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDate)
                        VStack {
                            Text(weekday(day)).font(.caption)
                            Text(day.formatted(.dateTime.day()))
                                .font(.headline)
                        }
                        .frame(width: 48, height: 64)
                        .background(isSelected ? Color.accentColor : Color.clear)
                        .foregroundColor(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .onTapGesture { selectedDate = day }
                    }
                }
                .padding(.horizontal)
            }
            List(events[weekday(selectedDate), default: ["Nothing planned"]], id: \.self) { event in
                Text(event)
            }
        }
    }
}
