import SwiftUI

struct Level1: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 1", systemImage: "circle")
        } description: {
            Level2()
        }
    }
}

struct Level2: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 2", systemImage: "circle")
        } description: {
            Level3()
        }
    }
}

struct Level3: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 3", systemImage: "circle")
        } description: {
            Level4()
        }
    }
}

struct Level4: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 4", systemImage: "circle")
        } description: {
            Level5()
        }
    }
}

struct Level5: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 5", systemImage: "circle")
        } description: {
            Level6()
        }
    }
}

struct Level6: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 6", systemImage: "circle")
        } description: {
            Level7()
        }
    }
}

struct Level7: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 7", systemImage: "circle")
        } description: {
            Level8()
        }
    }
}

struct Level8: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 8", systemImage: "circle")
        } description: {
            Level9()
        }
    }
}

struct Level9: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 9", systemImage: "circle")
        } description: {
            Level10()
        }
    }
}

struct Level10: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 10", systemImage: "circle")
        } description: {
            Level11()
        }
    }
}

struct Level11: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 11", systemImage: "circle")
        } description: {
            Level12()
        }
    }
}

struct Level12: View {
    var body: some View {
        ContentUnavailableView {
            Label("Level 12", systemImage: "circle")
        } description: {
            Text("Deepest")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Level1()
    }
}
