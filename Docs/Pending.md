# Pending

Known gaps that are deliberately left for later. Remove an entry when it is done.

## Safety

- The host-surface safety list in `BindingGenerator` comes from review, not from tests that show each API reaching the host.
- `Image("name")`, `Color("name")` and `Text("key", tableName:)` read host assets and strings. Check again before programs get network access.
- `Int` view arguments have no range limit.
- `print` and other side effects in view closures are not comparable with `swiftc`. `Menu`, `GroupBox` and `contextMenu` give different output, and nothing rejects this yet.

## Coverage

- Most callable generated APIs have no rendered program.
- `AnyView`'s effect on SwiftUI identity is untested until programs have state.

## Engine

- Small edits to `Machine.swift` can change VM speed by about 20%, and the cause is unknown.
- The ±1e9 view number limit is defined in both `EngineResolve` and `EngineVM`.
- `renderText` and `renderView` have default cases that are unreachable by construction.
- `.animation` on `Text` uses the `View` overload, where Swift uses the `Equatable` one. They differ in when they animate, so check it once programs have state.
- `.frame(maxWidth: .infinity)` needs an exception once `.infinity` is bridged.

## Tools

- `dui bench` ignores how the run ended, and counts one line too many.

## Valid Swift still refused

- Static functions such as `.system(size:)`, chained values such as `Color.red.opacity(0.5)`, values stored in variables, `nil`, arrays such as `[.top, .bottom]`, ternaries, and backticked names.
- `Color.primary`, `Color.secondary` and `Color.accentColor` on `ShapeStyle` parameters, while `.tint(Color.primary)` is accepted through the `Color?` overload.
- Implicit styles that are not colors, such as `.foregroundStyle(.secondary)`, which is common.
- `.dynamicTypeSize(.large)` and `.transition(.opacity)`, where a generic overload blocks the match.
- `Color` written directly as a view.
- `private(set)`, `var` globals read from `body`, and private members in parameter defaults.
