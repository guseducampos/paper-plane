import SwiftUI

let start = Angle.degrees(10)
var path = Path()
path.addArc(center: .zero, radius: 4, startAngle: start, endAngle: .degrees(90), clockwise: false)
