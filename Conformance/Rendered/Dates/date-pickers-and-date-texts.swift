import SwiftUI

struct ContentView: View {
    @State private var due = Date(timeIntervalSince1970: 1_700_000_000)
    @State private var meeting = Date(timeIntervalSince1970: 1_700_050_000)
    @State private var allDay = true
    let start = Date(timeIntervalSince1970: 1_699_000_000)
    let end = Date(timeIntervalSince1970: 1_800_000_000)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            DatePicker("Due", selection: $due, displayedComponents: .date)
            DatePicker("Meeting", selection: $meeting, in: start..., displayedComponents: [.date, .hourAndMinute])
            DatePicker("Window", selection: $meeting, in: start...end, displayedComponents: allDay ? .date : [.date, .hourAndMinute])
            DatePicker(selection: $due, in: ...end, displayedComponents: .hourAndMinute) {
                Text("Until").bold()
            }
            DatePicker("Field", selection: $due).datePickerStyle(.field)
            DatePicker("Stepper", selection: $meeting, displayedComponents: .hourAndMinute).datePickerStyle(.stepperField)
            DatePicker("Calendar", selection: $due, displayedComponents: .date).datePickerStyle(.graphical).frame(width: 200)
            Text(due, style: .date)
            Text(due, style: .time).foregroundStyle(.secondary)
            Text(due, format: .dateTime.day().month(.wide).year())
            Text(due.formatted(date: .abbreviated, time: .shortened))
            Text(meeting.formatted())
            Text(due.formatted(.dateTime.weekday(.wide).hour().minute()))
        }
        .padding()
        .frame(width: 420)
    }
}
