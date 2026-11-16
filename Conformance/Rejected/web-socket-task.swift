import SwiftUI

let socket = URLSession.shared.webSocketTask(with: URL(string: "wss://api.example.com/live")!)
socket.resume()
