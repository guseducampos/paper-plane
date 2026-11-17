import EngineVM

@_exported import enum EngineVM.StoredSetting

public let maximumStoredSettingBytes = 8_192

public protocol ProgramSettingsStore: AnyObject {
    func storedSettings() -> [String: StoredSetting]
    func store(_ settings: [String: StoredSetting])
}

public final class InMemorySettingsStore: ProgramSettingsStore {
    public private(set) var settings: [String: StoredSetting]

    public init(_ settings: [String: StoredSetting] = [:]) {
        self.settings = settings
    }

    public func storedSettings() -> [String: StoredSetting] {
        settings
    }

    public func store(_ settings: [String: StoredSetting]) {
        self.settings.merge(settings) { _, new in new }
    }
}

public enum SettingsFailure: Equatable, Sendable {
    case valueTooLarge(key: String, bytes: Int)
}

struct SettingsLedger {
    var persisted: [String: StoredSetting] = [:]
    var failures: [SettingsFailure] = []

    mutating func persist(_ current: [String: (created: StoredSetting, current: StoredSetting)], into store: (any ProgramSettingsStore)?) {
        guard let store else { return }
        var changed: [String: StoredSetting] = [:]
        for (key, setting) in current where (persisted[key] ?? setting.created) != setting.current {
            let value = setting.current
            if case .string(let text) = value, text.utf8.count > maximumStoredSettingBytes {
                let failure = SettingsFailure.valueTooLarge(key: key, bytes: text.utf8.count)
                if failures.last != failure { failures.append(failure) }
                continue
            }
            changed[key] = value
        }
        guard !changed.isEmpty else { return }
        persisted.merge(changed) { _, new in new }
        store.store(changed)
    }
}
