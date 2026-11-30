import EngineBytecode
import EngineVM
import SwiftUI

let navigationDestinationSiteAPI = navigationDestinationSiteViewAPI
let nativeScreenArguments = 5
let nativeLinkArguments = 8

@MainActor
final class NativeScreenBox: ObservableObject {
    private(set) var views: [ViewNode]

    init(views: [ViewNode]) {
        self.views = views
    }

    func show(_ shown: [ViewNode], announcing: Bool) {
        guard shown != views else { return }
        if announcing {
            objectWillChange.send()
        }
        views = shown
    }
}

struct NativeItemProxy: Hashable {
    let serial: Int
    let changes: Int
}

struct NativeScreenState: Equatable {
    let views: [ViewNode]
    let itemChanges: Int
}

struct NativeNavigationScan {
    var screens: [Int: NativeScreenState] = [:]
    var sites: [Int: Int] = [:]
    var links: [Int: Int] = [:]

    mutating func scan(_ node: ViewNode) {
        switch node.api {
        case navigationScreenViewAPI where node.arguments.count == nativeScreenArguments:
            if let serial = node.int(2) {
                screens[serial] = NativeScreenState(views: node.views(1), itemChanges: node.int(4) ?? 0)
            }
        case navigationDestinationSiteAPI:
            if let site = node.int(2), let serial = node.int(1), serial >= 0 {
                sites[site] = serial
            }
        case navigationLinkViewAPI where node.arguments.count == nativeLinkArguments:
            if let link = node.int(7), let serial = node.int(5), serial >= 0 {
                links[link] = serial
            }
        default:
            break
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: scan(child)
            case .views(let children)?: children.forEach { scan($0) }
            default: continue
            }
        }
    }
}

@MainActor
final class NativeNavigationRegistry {
    private(set) var isInUse = false
    private var screens: [Int: NativeScreenState] = [:]
    private var boxes: [Int: NativeScreenBox] = [:]
    private var sites: [Int: Int] = [:]
    private var links: [Int: Int] = [:]
    private var dismissals: [Int: DismissAction] = [:]

    func noteInUse() {
        isInUse = true
    }

    func refresh(from root: ViewNode?, announcing: Bool) {
        guard isInUse, let root else { return }
        var found = NativeNavigationScan()
        found.scan(root)
        for (serial, state) in found.screens {
            boxes[serial]?.show(state.views, announcing: announcing)
        }
        boxes = boxes.filter { found.screens[$0.key] != nil }
        dismissals = dismissals.filter { found.screens[$0.key] != nil }
        screens = found.screens
        sites = found.sites
        links = found.links
    }

    func adopt(_ levels: [NavigationLevel]) {
        for level in levels where level.serial >= 0 {
            screens[level.serial] = NativeScreenState(views: level.views, itemChanges: level.itemChanges)
            boxes[level.serial]?.show(level.views, announcing: false)
        }
    }

    func noteSite(_ site: Int, serial: Int) {
        sites[site] = serial >= 0 ? serial : nil
    }

    func noteLink(_ link: Int, serial: Int) {
        links[link] = serial >= 0 ? serial : nil
    }

    func views(of serial: Int) -> [ViewNode]? {
        screens[serial]?.views
    }

    func box(for serial: Int, showing views: [ViewNode]) -> NativeScreenBox {
        if let known = boxes[serial] { return known }
        let made = NativeScreenBox(views: screens[serial]?.views ?? views)
        if screens[serial] != nil {
            boxes[serial] = made
        }
        return made
    }

    func isSiteShown(_ site: Int) -> Bool {
        sites[site] != nil
    }

    func item(atSite site: Int) -> NativeItemProxy? {
        sites[site].map { NativeItemProxy(serial: $0, changes: screens[$0]?.itemChanges ?? 0) }
    }

    func isLinkPushed(_ link: Int) -> Bool {
        links[link] != nil
    }

    func register(_ dismiss: DismissAction, for serial: Int) {
        guard screens[serial] != nil else { return }
        dismissals[serial] = dismiss
    }

    func dismissal(for serial: Int) -> DismissAction? {
        dismissals[serial]
    }
}
