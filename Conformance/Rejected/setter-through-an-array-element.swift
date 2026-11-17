struct Meeting {
    var minutes = 0
    var hours: Double {
        get { Double(minutes) / 60 }
        set { minutes = Int(newValue * 60) }
    }
}
var meetings = [Meeting()]
meetings[0].hours = 1
print(meetings[0].minutes)
