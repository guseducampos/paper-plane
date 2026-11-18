import SwiftUI

func width(of proxy: GeometryProxy) -> Double {
    proxy.size.width
}

let made = GeometryProxy()
print(width(of: made))
