# BindingGenerator

Reads Apple's `.swiftinterface` files and writes the engine's SwiftUI API table and bridge. `bindgen` runs it. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `InterfaceReader`: turns interface text into `APIEntry` values.
- `writeAPITable(_:)`: the table the resolver checks calls against.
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

It keeps only `View` modifiers, `Text` methods and initializers of public view types. Nothing is listed by hand: an API appears when its declaration can be read.

- **Availability:** an API must exist on macOS 14, the package minimum, and not be deprecated there.
- **`#if`:** only the first clause is read, because the interface repeats each declaration for older compilers.
- **Unsupported parameters:** a parameter whose type is not bridged yet is kept in the table, because it can change which overload Swift picks. A name with no callable overload is left out entirely.
- **Defaults:** an unsupported parameter with a default is left out of the generated call, unless a later unlabeled parameter would then bind to the wrong position.

An entry's position in the sorted list is its API number, so the table and the bridge always agree.

## Files

- `InterfaceReader.swift`: reading declarations.
- `CodeWriter.swift`: writing both generated files.
- `BindingOutputs.swift`: input paths, output paths, and the combined result.
