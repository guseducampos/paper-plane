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

    public var key: String {
        switch self {
        case .valueTooLarge(let key, _): key
        }
    }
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
                record(.valueTooLarge(key: key, bytes: text.utf8.count))
                continue
            }
            changed[key] = value
        }
        guard !changed.isEmpty else { return }
        persisted.merge(changed) { _, new in new }
        store.store(changed)
    }

    private mutating func record(_ failure: SettingsFailure) {
        guard let index = failures.firstIndex(where: { $0.key == failure.key }) else {
            failures.append(failure)
            return
        }
        failures[index] = failure
    }
}
