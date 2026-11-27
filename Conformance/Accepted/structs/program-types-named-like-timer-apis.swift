import SwiftUI

struct Timer {
    let every: Int

    static func publish(every: Int, on place: String, in mode: String) -> Timer {
        Timer(every: every * 2)
    }

    func autoconnect() -> Int {
        every + 1
    }

    static func scheduledTimer(withTimeInterval interval: Int) -> Int {
        interval * 10
    }
}

struct Connection {
    let cancelled = 5

    func cancel() -> Int {
        cancelled + 1
    }
}

struct Upstream {
    func connect() -> Connection {
        Connection()
    }
}

struct Feed {
    let upstream = Upstream()
}

let timer = Feed()
print(Timer.publish(every: 3, on: "main", in: "common").autoconnect())
print(Timer.scheduledTimer(withTimeInterval: 4))
print(timer.upstream.connect().cancel())
