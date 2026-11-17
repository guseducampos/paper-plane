struct Meeting {
    var lengthInMinutes: Int
    var title = "Standup"

    var lengthInHours: Double {
        get { Double(lengthInMinutes) / 60 }
        set { lengthInMinutes = Int(newValue * 60) }
    }

    var loudTitle: String {
        get {
            title.uppercased()
        }
        set(shout) {
            print("setting", shout)
            title = shout.lowercased()
        }
    }

    mutating func double() {
        lengthInHours = lengthInHours * 2
        loudTitle += "!"
    }
}

var meeting = Meeting(lengthInMinutes: 30)
print(meeting.lengthInHours)
meeting.lengthInHours = 1.5
print(meeting.lengthInMinutes)
meeting.lengthInHours += 0.25
print(meeting.lengthInMinutes, meeting.lengthInHours)
meeting.loudTitle = "RETRO"
print(meeting.title, meeting.loudTitle)
meeting.double()
print(meeting.lengthInMinutes, meeting.title)

struct Calendar {
    var meetings: [Meeting] = []
    var main = Meeting(lengthInMinutes: 15)
}

var calendar = Calendar()
calendar.main.lengthInHours = 2
print(calendar.main.lengthInMinutes)
let copy = calendar
calendar.main.loudTitle = "PLAN"
print(copy.main.title, calendar.main.title)
