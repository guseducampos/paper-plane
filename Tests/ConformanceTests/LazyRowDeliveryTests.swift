import Engine
import EngineBytecode
import EngineHarness
@testable import EngineSwiftUI
import EngineVM
import Foundation
import SwiftUI
import Testing
import ViewSnapshot

private let deliverySite = 7

private func labelledRow(_ label: Int, index: Int, generation: Int = 1) -> ViewNode {
    ViewNode(api: label, arguments: [.int(index), nil, nil, .int(index), .int(generation)])
}

private func lazyTree(label: Int, rows: Int) -> ViewNode {
    let built = (0..<rows).map { labelledRow(label, index: $0) }
    return ViewNode(api: lazyRowsViewAPI, arguments: [.int(0), .int(100), .int(0), .int(deliverySite), nil, .views(built)])
}

@MainActor
@Test("A store that moved to another model's deliveries keeps that model's rows when the first model publishes")
func aMovedStoreIgnoresItsFormerDeliveries() {
    let first = LazyRowDeliveries(owner: 1)
    let second = LazyRowDeliveries(owner: 2)
    _ = first.display(lazyTree(label: 101, rows: 3))
    _ = second.display(lazyTree(label: 202, rows: 3))
    let store = LazyRowStore()
    store.receive(first.attach(store, site: deliverySite) ?? [], owner: first.owner)
    store.receive(second.attach(store, site: deliverySite) ?? [], owner: second.owner)
    _ = first.display(lazyTree(label: 101, rows: 0))
    #expect(store.built.count == 3 && store.built.values.allSatisfy { $0.api == 202 }, "the first model's empty rows replaced the second model's rows in the store")
    _ = first.display(lazyTree(label: 103, rows: 3))
    #expect(store.built.values.allSatisfy { $0.api == 202 }, "the first model's changed rows replaced the second model's rows in the store")
    #expect(store.rowsOwner == 2)
}

@MainActor
@Test("A store keeps no entry for a site its deliveries never received, such as a lazy stack nested in a lazy row")
func aNestedSiteLeavesNoStoreEntry() {
    let deliveries = LazyRowDeliveries(owner: 1)
    _ = deliveries.display(lazyTree(label: 101, rows: 3))
    for nested in 1000..<1100 {
        let store = LazyRowStore()
        #expect(deliveries.attach(store, site: nested) == nil)
    }
    #expect(deliveries.storeEntryCount <= 1, "\(deliveries.storeEntryCount) store entries are kept for sites that were never delivered")
}

private let nestedRowsProgram = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    LazyHStack(spacing: 0) {
                        ForEach(0..<3, id: \\.self) { column in
                            Text(verbatim: "\\(number).\\(column)")
                                .frame(width: 40, height: 30)
                        }
                    }
                }
            }
        }
        .frame(width: 150, height: 230)
    }
}
"""

@MainActor
@Test("Scrolling a lazy list whose rows hold lazy stacks keeps the delivery store entries to the live sites")
func nestedLazySitesDoNotPileUpInTheDeliveries() async throws {
    guard case .compiled(let compiled) = compileProgram(source: nestedRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    let firstImage = live.image()
    for step in 1...30 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
    }
    let entries = live.model.lazyDeliveries.storeEntryCount
    #expect(firstImage != live.image())
    #expect(entries <= 2, "\(entries) store entries are kept after scrolling, for one top-level site")
    #expect(live.session.failure == nil)
    live.closeWindow()
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A store never offers rows of one session to a lease of another, even when their generations match")
func aStoreOffersRowsOnlyToLeasesOfTheirSession() {
    let store = LazyRowStore()
    let lease = RowLease(site: deliverySite, reference: LazyRowReference(index: 0, key: .number(0), elementID: .number(0, kind: 0)), handlers: nil)
    store.register(lease)
    let before = lease.delivery.version
    let row = labelledRow(101, index: 0, generation: lease.generation)
    store.receive([row], owner: 1)
    #expect(lease.delivery.version == before, "a lease of another session accepted a row on its generation alone")
    #expect(!store.holds(row, for: lease), "a lease of another session would draw the store's row")
}
