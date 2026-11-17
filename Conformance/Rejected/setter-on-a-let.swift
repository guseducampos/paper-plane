struct Meeting {
    var minutes = 0
    var hours: Double {
        get { Double(minutes) / 60 }
        set { minutes = Int(newValue * 60) }
    }
}
let meeting = Meeting()
meeting.hours = 1
print(meeting.minutes)
