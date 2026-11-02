# BindingGenerator

Reads Apple's `.swiftinterface` files and writes the engine's SwiftUI API table and bridge. `bindgen` runs it. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `InterfaceReader`: turns interface text into `APIEntry` values.
- `writeAPITable(_:concreteMethods:)`: the table the resolver checks calls against.
- `writeBridge(_:)`: the code that calls real SwiftUI.
- `bindingOutputs(interfaces:)`: all of the above, as the files to write.

## How it works

```mermaid
flowchart LR
    core["SwiftUICore.swiftinterface"] --> reader["InterfaceReader"]
    ui["SwiftUI.swiftinterface"] --> reader
    reader --> entries["APIEntry list"]
    entries --> table["EngineResolve/Generated/SwiftUIAPI.swift"]
    entries --> bridge["EngineSwiftUI/Generated/SwiftUIBridge.swift"]
```

It keeps only `View` modifiers, `Text` methods and initializers of public view types. APIs are not listed by hand: an API appears when its declaration can be read. The one exception is a short safety list:

- `SettingsLink` would let a program open the host's settings outside the capability model.
- `View.gridCellColumns` crashes SwiftUI inside a `Grid` for a count of 0 or less.

Check new view types against `AGENTS.md` Capabilities when argument types widen. A conformance test runs every callable API that has a number parameter with extreme values, so an API that crashes the host fails it and joins this list.

- **Availability:** an API must exist on macOS 14, the package minimum, and must not be deprecated at any version. `anyAppleOS` declarations are skipped because they are newer than that minimum.
- **Names:** labels and method names starting with `_` are not callable.
- **Concrete methods:** for each view type except `Text`, the methods declared on it or on protocols it conforms to are recorded. The resolver rejects them on that receiver, because Swift would choose them over the `View` method.
- **`#if`:** only the first clause is read, because the interface repeats each declaration for older compilers.
- **Unsupported parameters:** a parameter whose type is not bridged yet is kept in the table, because it can change which overload Swift picks. A name with no callable overload is left out entirely.
- **Defaults:** an unsupported parameter with a default is left out of the generated call, unless a later unlabeled parameter would then bind to the wrong position.

An entry's position in the sorted list is its API number, so the table and the bridge always agree.

## Files

- `InterfaceReader.swift`: reading declarations.
- `CodeWriter.swift`: writing both generated files.
- `BindingOutputs.swift`: input paths, output paths, and the combined result.
