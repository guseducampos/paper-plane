import EngineVM
import Foundation

private let maximumRememberedHostDataKeys = 64

enum HostDataAnswer: Sendable {
    case value(Data)
    case failed(HostCapabilityFailure)
    case refused(CapabilityRefusalReason)
}

struct HostDataQuestion: Sendable {
    let key: String
    let provider: any HostDataProvider
    let maximumBytes: Int
    let manifest: HostManifest?

    func checked(_ answer: Result<Data, HostCapabilityFailure>) -> HostDataAnswer {
        switch answer {
        case .failure(let failure):
            return .failed(failure)
        case .success(let data):
            guard data.count <= maximumBytes else { return .refused(.replyTooLarge) }
            if let violation = manifest?.dataViolation(data, forKey: key) { return .refused(.contractViolation(violation)) }
            return .value(data)
        }
    }

    func current() async -> HostDataAnswer {
        await answer { try await provider.readData(forKey: key) }
    }

    func next(after last: Data?) async -> HostDataAnswer {
        await answer { try await provider.nextData(forKey: key, after: last) }
    }

    private func answer(_ ask: () async throws -> Data) async -> HostDataAnswer {
        do {
            return checked(.success(try await ask()))
        } catch let failure as HostCapabilityFailure {
            return .failed(failure)
        } catch {
            return .failed(.unavailable)
        }
    }
}

struct SeenHostData {
    private var values: [String: Data] = [:]
    private var order: [String] = []

    subscript(_ key: String) -> Data? { values[key] }

    mutating func record(_ data: Data, forKey key: String) {
        if values.updateValue(data, forKey: key) != nil { order.removeAll { $0 == key } }
        order.append(key)
        guard order.count > maximumRememberedHostDataKeys else { return }
        values[order.removeFirst()] = nil
    }
}

private func hostDataResult(of answer: HostDataAnswer, kind: HostDataRequestKind) -> HostDataResult {
    switch answer {
    case .value(let data) where kind == .text:
        String(data: data, encoding: .utf8).map(HostDataResult.text) ?? .failure(.unavailable)
    case .value(let data): .data(data)
    case .failed(.denied), .refused(.notGranted), .refused(.noProvider): .failure(.denied)
    case .failed(.unavailable), .refused: .failure(.unavailable)
    }
}

private final class HostDataAnswerBox: @unchecked Sendable {
    var answer = HostDataAnswer.failed(.unavailable)
}

func answerHostDataAndWait(
    _ request: HostDataRequestRecord, access: HostDataAccess, manifest: HostManifest?, seen: inout SeenHostData, ledger: inout CapabilityLedger
) -> HostDataResult {
    if let refusal = ledger.admitHostData(access, inFlight: 0) {
        return hostDataResult(of: .refused(refusal.reason), kind: request.kind)
    }
    guard let provider = access.provider else { return .failure(.unavailable) }
    let answer: HostDataAnswer
    if let manifest, manifest.data[request.key] == nil {
        answer = .refused(.undeclared(name: boundedContractText(request.key)))
    } else {
        let question = HostDataQuestion(key: request.key, provider: provider, maximumBytes: access.limits.maximumBytes, manifest: manifest)
        answer = waitForHostData(question, kind: request.kind, after: seen[request.key], limits: access.limits, ledger: &ledger)
    }
    switch answer {
    case .value(let data): seen.record(data, forKey: request.key)
    case .refused(let reason): _ = ledger.refuse(.hostData, reason)
    case .failed: break
    }
    return hostDataResult(of: answer, kind: request.kind)
}

private func waitForHostData(
    _ question: HostDataQuestion, kind: HostDataRequestKind, after last: Data?, limits: HostDataLimits, ledger: inout CapabilityLedger
) -> HostDataAnswer {
    if kind != .nextBytes, let immediate = question.provider.answerAvailableAtOnce(forKey: question.key) {
        return question.checked(immediate)
    }
    let done = DispatchSemaphore(value: 0)
    let box = HostDataAnswerBox()
    let asked = Task.detached(executorPreference: ProviderExecutor()) {
        box.answer = kind == .nextBytes ? await question.next(after: last) : await question.current()
        done.signal()
    }
    guard done.wait(timeout: .now() + limits.timeout.inSeconds) == .success else {
        asked.cancel()
        ledger.hostDataProviderTimedOut = true
        return .failed(.unavailable)
    }
    return box.answer
}

struct HostDataFlight {
    let request: HostDataRequestRecord
    var asked: Task<Void, Never>?
    var wake: ScheduledWake?
    var reservedStart: Duration?

    var waitsForAnUpdate: Bool { request.kind == .nextBytes }
}

private final class HostDataRelay: @unchecked Sendable {
    weak var session: ProgramSession?

    init(_ session: ProgramSession) {
        self.session = session
    }
}

extension ProgramSession {
    @MainActor
    func beginHostDataRequest(_ request: HostDataRequestRecord, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        let access = capabilityAccess.hostData
        if let refusal = admitHostData(request, access) {
            capabilityRefused?(refusal)
            answerAtOnce(request, for: task, .refused(refusal.reason))
            return
        }
        guard let provider = access.provider else { return }
        let manifest = capabilityAccess.manifest
        if let manifest, manifest.data[request.key] == nil {
            answerAtOnce(request, for: task, reported(.refused(.undeclared(name: boundedContractText(request.key)))))
            return
        }
        let question = HostDataQuestion(key: request.key, provider: provider, maximumBytes: access.limits.maximumBytes, manifest: manifest)
        if request.kind == .nextBytes {
            waitForUpdate(question, request, for: task, limits: access.limits)
            return
        }
        let immediate = provider.answerAvailableAtOnce(forKey: request.key)
        if let immediate, manifest == nil || isCheckedInPlace(immediate) {
            answerAtOnce(request, for: task, reported(question.checked(immediate)))
            return
        }
        let asked = askForHostData(request, for: task) {
            if let immediate { return question.checked(immediate) }
            return await question.current()
        }
        let timeout = clock.schedule(after: access.limits.timeout) { [weak self] in
            self?.hostDataFinished(request, task: task, answer: .failed(.unavailable))
        }
        hostDataFlights[task] = HostDataFlight(request: request, asked: asked, wake: timeout)
    }

    private func isCheckedInPlace(_ immediate: Result<Data, HostCapabilityFailure>) -> Bool {
        guard case .success(let data) = immediate else { return true }
        return data.count <= largestReplyCheckedInPlace
    }

    @MainActor
    private func admitHostData(_ request: HostDataRequestRecord, _ access: HostDataAccess) -> CapabilityRefusal? {
        let waiting = hostDataFlights.values.count(where: \.waitsForAnUpdate)
        return request.kind == .nextBytes
            ? capabilityLedger.admitHostDataWait(access, waiting: waiting)
            : capabilityLedger.admitHostData(access, inFlight: hostDataFlights.count - waiting)
    }

    @MainActor
    private func reported(_ answer: HostDataAnswer) -> HostDataAnswer {
        if case .refused(let reason) = answer {
            let refusal = capabilityLedger.refuse(.hostData, reason)
            capabilityRefused?(refusal)
        }
        return answer
    }

    @MainActor
    private func answerAtOnce(_ request: HostDataRequestRecord, for task: Int, _ answer: HostDataAnswer) {
        if case .value(let data) = answer { seenHostData.record(data, forKey: request.key) }
        machine.answerHostDataRequestAtOnce(request.id, with: hostDataResult(of: answer, kind: request.kind))
        wakeAtOnce(task)
    }

    @MainActor
    private func askForHostData(_ request: HostDataRequestRecord, for task: Int, _ ask: @escaping @Sendable () async -> HostDataAnswer) -> Task<Void, Never> {
        let relay = HostDataRelay(self)
        return Task.detached {
            let answer = await ask()
            await MainActor.run { relay.session?.hostDataFinished(request, task: task, answer: answer) }
        }
    }

    @MainActor
    private func waitForUpdate(_ question: HostDataQuestion, _ request: HostDataRequestRecord, for task: Int, limits: HostDataLimits) {
        let reserved = hostDataFlights.values.compactMap(\.reservedStart)
        let latest = (reserved + [lastHostDataUpdateStart].compactMap { $0 }).max()
        let start = max(clock.now, latest.map { $0 + limits.minimumUpdateInterval } ?? .zero)
        let delay = start - clock.now
        guard delay > .zero else {
            lastHostDataUpdateStart = start
            hostDataFlights[task] = HostDataFlight(request: request, asked: askForUpdate(question, request, for: task))
            return
        }
        let wake = clock.schedule(after: delay) { [weak self] in
            guard let self, hostDataFlights[task]?.request.id == request.id else { return }
            lastHostDataUpdateStart = start
            hostDataFlights[task] = HostDataFlight(request: request, asked: askForUpdate(question, request, for: task))
        }
        hostDataFlights[task] = HostDataFlight(request: request, wake: wake, reservedStart: start)
    }

    @MainActor
    private func askForUpdate(_ question: HostDataQuestion, _ request: HostDataRequestRecord, for task: Int) -> Task<Void, Never> {
        let last = seenHostData[request.key]
        return askForHostData(request, for: task) { await question.next(after: last) }
    }

    @MainActor
    private func hostDataFinished(_ request: HostDataRequestRecord, task: Int, answer: HostDataAnswer) {
        guard !isSessionClosed, let flight = hostDataFlights[task], flight.request.id == request.id else { return }
        hostDataFlights[task] = nil
        flight.wake?.cancel()
        flight.asked?.cancel()
        if case .value(let data) = answer { seenHostData.record(data, forKey: request.key) }
        machine.completeHostDataRequest(request.id, with: hostDataResult(of: reported(answer), kind: request.kind))
        deliverResume(task)
    }

    func cancelHostDataRequest(of task: Int) {
        guard let flight = hostDataFlights.removeValue(forKey: task) else { return }
        flight.asked?.cancel()
        flight.wake?.cancel()
        machine.discardHostDataRequest(flight.request.id)
    }

    func cancelAllHostDataRequests() {
        for flight in hostDataFlights.values {
            flight.asked?.cancel()
            flight.wake?.cancel()
        }
        hostDataFlights = [:]
    }
}
