struct Meeting {
    var names: [String] = []
    var all: [String] {
        get { names }
        set { names = newValue }
    }
}
var meeting = Meeting()
meeting.all.append("a")
print(meeting.names)
