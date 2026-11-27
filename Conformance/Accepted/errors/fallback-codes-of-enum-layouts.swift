import SwiftUI

struct Detail {}
struct Filled { let value: Int }
enum Lonely { case only }

enum EmptyStruct: Error { case offline, wrapped(Detail) }
enum ZeroSized: Error { case offline, wrapped(Lonely) }
enum OptionalEmpty: Error { case offline, wrapped(Detail?) }
enum SinglePayload: Error { case first, second, wrapped(Int), last }
enum MultiPayload: Error { case first, a(Int), second, b(String), c(Filled) }
struct Nested { let inner: Detail; let lonely: Lonely }
struct Counted { let inner: Detail; let count: Int }
enum NestedEmpty: Error { case first, a(Nested), b(Counted) }
enum OneCase: Error { case only }
enum OnePayloadCase: Error { case only(Int) }
enum TwoEmpty: Error { case first, a(Detail), b(Detail) }
enum EmptyTuple: Error { case offline, wrapped(Void) }

let errors: [any Error] = [
    EmptyStruct.offline, EmptyStruct.wrapped(Detail()),
    ZeroSized.offline, ZeroSized.wrapped(.only),
    OptionalEmpty.offline, OptionalEmpty.wrapped(nil), OptionalEmpty.wrapped(Detail()),
    SinglePayload.first, SinglePayload.second, SinglePayload.wrapped(1), SinglePayload.last,
    MultiPayload.first, MultiPayload.a(1), MultiPayload.second, MultiPayload.b("x"), MultiPayload.c(Filled(value: 1)),
    NestedEmpty.first, NestedEmpty.a(Nested(inner: Detail(), lonely: .only)), NestedEmpty.b(Counted(inner: Detail(), count: 1)),
    OneCase.only, OnePayloadCase.only(3),
    TwoEmpty.first, TwoEmpty.a(Detail()), TwoEmpty.b(Detail()),
    EmptyTuple.offline,
]
for error in errors {
    print(error.localizedDescription)
}
