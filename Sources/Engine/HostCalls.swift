import EngineVM
import Foundation

public struct HostCall: Sendable, Equatable {
    public let name: String
    public let payload: Data

    public init(name: String, payload: Data) {
        self.name = name
        self.payload = payload
    }

    public var input: JSONValue {
        (try? JSONValue(parsing: payload)) ?? .string(String(decoding: payload, as: UTF8.self))
    }

    public func decode<Input: Decodable>(_ type: Input.Type) throws -> Input {
        try JSONDecoder().decode(type, from: payload)
    }
}

let largestReplyCheckedInPlace = 32 << 10

struct PreparedHostAction: Sendable {
    let action: HostActionKind
    let needsApproval: Bool
    let manifest: HostManifest?

    var approvalRequest: HostCall? {
        switch action {
        case .call(let name, let payload): HostCall(name: name, payload: payload)
        case .emit(let name, let payload): HostCall(name: name, payload: Data(payload.utf8))
        case .prompt, .copy: nil
        }
    }

    func violation(in reply: Data) -> HostContractViolation? {
        guard case .call(let name, _) = action else { return nil }
        return manifest?.outputViolation(reply, of: name)
    }
}

enum HostActionPreparation {
    case ready(PreparedHostAction)
    case refused(CapabilityRefusalReason)
}

func prepareHostAction(_ kind: HostActionKind, manifest: HostManifest?) -> HostActionPreparation {
    let name: String
    let payload: Data
    let returnsAValue: Bool
    switch kind {
    case .prompt, .copy:
        return .ready(PreparedHostAction(action: kind, needsApproval: false, manifest: manifest))
    case .call(let action, let input):
        (name, payload, returnsAValue) = (action, input, true)
    case .emit(let action, let text):
        (name, payload, returnsAValue) = (action, Data(text.utf8), false)
    }
    guard let manifest else {
        return .ready(PreparedHostAction(action: kind, needsApproval: returnsAValue, manifest: nil))
    }
    guard let declared = manifest.actions[name], (declared.output != nil) == returnsAValue else {
        return .refused(.undeclared(name: boundedContractText(name)))
    }
    switch manifest.checkedInput(payload, for: name, against: declared.input) {
    case .failure(let refusal):
        return .refused(.contractViolation(refusal.violation))
    case .success(let checked):
        let action: HostActionKind = returnsAValue
            ? .call(name: name, payload: checked)
            : .emit(name: name, payload: String(decoding: checked, as: UTF8.self))
        return .ready(PreparedHostAction(action: action, needsApproval: declared.requiresApproval, manifest: manifest))
    }
}

enum HostActionAnswer: Sendable {
    case done
    case reply(Data)
    case failed(HostCapabilityFailure)
    case refused(CapabilityRefusalReason)
}

func performHostAction(_ prepared: PreparedHostAction, with provider: any HostProvider, limits: HostLimits) async -> HostActionAnswer {
    do {
        switch prepared.action {
        case .call(let name, let payload):
            let reply = try await provider.respond(to: HostCall(name: name, payload: payload))
            return checkedReply(reply, to: prepared, limits: limits)
        case .prompt(let text):
            try await provider.perform(.prompt(text))
        case .emit(let name, let payload):
            try await provider.perform(.emit(name: name, payload: payload))
        case .copy(let text):
            try await provider.perform(.copy(text))
        }
        return .done
    } catch let failure as HostCapabilityFailure {
        return .failed(failure)
    } catch {
        return .failed(.unavailable)
    }
}

func answerUnlessCancelled(
    to prepared: PreparedHostAction, immediate: Result<Data?, HostCapabilityFailure>?, from provider: any HostProvider, limits: HostLimits,
    mayPerform: @Sendable (Bool) async -> Bool
) async -> HostActionAnswer? {
    if let immediate { return hostActionAnswer(from: immediate, to: prepared, limits: limits) }
    if prepared.needsApproval, let call = prepared.approvalRequest {
        let isApproved = await provider.approve(call)
        guard await mayPerform(isApproved) else { return nil }
    }
    guard !Task.isCancelled else { return nil }
    return await performHostAction(prepared, with: provider, limits: limits)
}

func immediateHostAnswer(to prepared: PreparedHostAction, from provider: any HostProvider) -> Result<Data?, HostCapabilityFailure>? {
    guard !prepared.needsApproval else { return nil }
    switch prepared.action {
    case .call(let name, let payload):
        return provider.answerAvailableAtOnce(forCall: HostCall(name: name, payload: payload))?.map(Optional.some)
    case .prompt(let text):
        return provider.answerAvailableAtOnce(for: .prompt(text))?.map { nil }
    case .emit(let name, let payload):
        return provider.answerAvailableAtOnce(for: .emit(name: name, payload: payload))?.map { nil }
    case .copy(let text):
        return provider.answerAvailableAtOnce(for: .copy(text))?.map { nil }
    }
}

func hostActionAnswer(from immediate: Result<Data?, HostCapabilityFailure>, to prepared: PreparedHostAction, limits: HostLimits) -> HostActionAnswer {
    switch immediate {
    case .success(let reply?): checkedReply(reply, to: prepared, limits: limits)
    case .success(nil): .done
    case .failure(let failure): .failed(failure)
    }
}

private func checkedReply(_ reply: Data, to prepared: PreparedHostAction, limits: HostLimits) -> HostActionAnswer {
    guard reply.count <= limits.maximumReplyBytes else { return .refused(.replyTooLarge) }
    if let violation = prepared.violation(in: reply) { return .refused(.contractViolation(violation)) }
    return .reply(reply)
}

extension Machine {
    func deliver(_ answer: HostActionAnswer, to id: Int, of kind: HostActionKind, atOnce: Bool) {
        if case .call = kind {
            let result = hostCallResult(of: answer)
            atOnce ? answerHostDataRequestAtOnce(id, with: result) : completeHostDataRequest(id, with: result)
        } else {
            let result = hostActionResult(of: answer)
            atOnce ? answerHostActionRequestAtOnce(id, with: result) : completeHostActionRequest(id, with: result)
        }
    }

    func discardHostRequest(_ id: Int) {
        discardHostActionRequest(id)
        discardHostDataRequest(id)
    }
}

private func hostCallResult(of answer: HostActionAnswer) -> HostDataResult {
    if case .reply(let data) = answer { return .data(data) }
    return .failure(failureCode(of: answer))
}

private func hostActionResult(of answer: HostActionAnswer) -> HostActionResult {
    if case .done = answer { return .ok }
    return .failure(failureCode(of: answer))
}

private func failureCode(of answer: HostActionAnswer) -> HostCapabilityFailureCode {
    switch answer {
    case .failed(.denied), .refused(.notGranted), .refused(.noProvider), .refused(.declined): .denied
    case .failed(.unavailable), .refused, .done, .reply: .unavailable
    }
}

struct HostActionFlight {
    let request: HostActionRequestRecord
    let asked: Task<Void, Never>
    var timeout: ScheduledWake?
    var awaitsApproval: Bool
}

private final class HostActionRelay: @unchecked Sendable {
    weak var session: ProgramSession?

    init(_ session: ProgramSession) {
        self.session = session
    }
}

extension ProgramSession {
    @MainActor
    func beginHostActionRequest(_ request: HostActionRequestRecord, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        let access = capabilityAccess.host
        func answerAtOnce(_ answer: HostActionAnswer) {
            machine.deliver(answer, to: request.id, of: request.kind, atOnce: true)
            wakeAtOnce(task)
        }
        if let refusal = capabilityLedger.admitHostAction(access, payloadBytes: request.kind.payloadBytes, inFlight: hostActionFlights.count) {
            capabilityRefused?(refusal)
            answerAtOnce(.refused(refusal.reason))
            return
        }
        guard let provider = access.provider else { return }
        let prepared: PreparedHostAction
        switch prepareHostAction(request.kind, manifest: capabilityAccess.manifest) {
        case .refused(let reason):
            reportHostRefusal(reason)
            answerAtOnce(.refused(reason))
            return
        case .ready(let ready):
            prepared = ready
        }
        if prepared.needsApproval, let reason = approvalRefusal(access.limits) {
            reportHostRefusal(reason)
            answerAtOnce(.refused(reason))
            return
        }
        let immediate = immediateHostAnswer(to: prepared, from: provider)
        if let immediate, isCheckedInPlace(immediate) {
            let answer = hostActionAnswer(from: immediate, to: prepared, limits: access.limits)
            if case .refused(let reason) = answer { reportHostRefusal(reason) }
            answerAtOnce(answer)
            return
        }
        hostActionFlights[task] = HostActionFlight(
            request: request,
            asked: askHost(prepared, immediate: immediate, provider: provider, limits: access.limits, request: request, task: task),
            timeout: prepared.needsApproval ? nil : hostActionTimeout(request, task: task),
            awaitsApproval: prepared.needsApproval
        )
    }

    private func isCheckedInPlace(_ immediate: Result<Data?, HostCapabilityFailure>) -> Bool {
        guard case .success(let reply?) = immediate else { return true }
        return reply.count <= largestReplyCheckedInPlace
    }

    @MainActor
    private func approvalRefusal(_ limits: HostLimits) -> CapabilityRefusalReason? {
        guard !hostActionFlights.values.contains(where: \.awaitsApproval) else { return .tooManyInFlight }
        return capabilityLedger.admitsApproval(limits) ? nil : .tooManyRequests
    }

    @MainActor
    private func reportHostRefusal(_ reason: CapabilityRefusalReason) {
        let refusal = capabilityLedger.refuse(.host, reason)
        capabilityRefused?(refusal)
    }

    @MainActor
    private func askHost(
        _ prepared: PreparedHostAction, immediate: Result<Data?, HostCapabilityFailure>?, provider: any HostProvider, limits: HostLimits,
        request: HostActionRequestRecord, task: Int
    ) -> Task<Void, Never> {
        let relay = HostActionRelay(self)
        return Task.detached {
            let answer = await answerUnlessCancelled(to: prepared, immediate: immediate, from: provider, limits: limits) { isApproved in
                await MainActor.run { relay.session?.hostActionDecided(isApproved, request, task: task) ?? false }
            }
            guard let answer else { return }
            await MainActor.run { relay.session?.hostActionFinished(request, task: task, answer: answer) }
        }
    }

    @MainActor
    private func hostActionDecided(_ isApproved: Bool, _ request: HostActionRequestRecord, task: Int) -> Bool {
        guard !isSessionClosed, var flight = hostActionFlights[task], flight.request.id == request.id else { return false }
        guard isApproved else {
            hostActionFinished(request, task: task, answer: .refused(.declined))
            return false
        }
        flight.awaitsApproval = false
        flight.timeout = hostActionTimeout(request, task: task)
        hostActionFlights[task] = flight
        return true
    }

    @MainActor
    private func hostActionTimeout(_ request: HostActionRequestRecord, task: Int) -> ScheduledWake {
        clock.schedule(after: capabilityAccess.host.limits.timeout(for: request.kind)) { [weak self] in
            self?.hostActionFinished(request, task: task, answer: .failed(.unavailable))
        }
    }

    @MainActor
    private func hostActionFinished(_ request: HostActionRequestRecord, task: Int, answer: HostActionAnswer) {
        guard !isSessionClosed, let flight = hostActionFlights[task], flight.request.id == request.id else { return }
        hostActionFlights[task] = nil
        flight.timeout?.cancel()
        flight.asked.cancel()
        if case .refused(let reason) = answer { reportHostRefusal(reason) }
        machine.deliver(answer, to: request.id, of: request.kind, atOnce: false)
        deliverResume(task)
    }

    func cancelHostActionRequest(of task: Int) {
        guard let flight = hostActionFlights.removeValue(forKey: task) else { return }
        flight.asked.cancel()
        flight.timeout?.cancel()
        machine.discardHostRequest(flight.request.id)
    }

    func cancelAllHostActionRequests() {
        for flight in hostActionFlights.values {
            flight.asked.cancel()
            flight.timeout?.cancel()
        }
        hostActionFlights = [:]
    }
}

private final class HostActionAnswerBox: @unchecked Sendable {
    var answer = HostActionAnswer.failed(.unavailable)
}

func answerHostActionAndWait(_ request: HostActionRequestRecord, access: HostAccess, manifest: HostManifest?, ledger: inout CapabilityLedger) -> HostActionAnswer {
    if let refusal = ledger.admitHostAction(access, payloadBytes: request.kind.payloadBytes, inFlight: 0) {
        return .refused(refusal.reason)
    }
    guard let provider = access.provider else { return .failed(.unavailable) }
    let answer: HostActionAnswer
    switch prepareHostAction(request.kind, manifest: manifest) {
    case .refused(let reason):
        answer = .refused(reason)
    case .ready(let prepared) where prepared.needsApproval && !ledger.admitsApproval(access.limits):
        answer = .refused(.tooManyRequests)
    case .ready(let prepared):
        answer = waitForHostAnswer(to: prepared, from: provider, limits: access.limits, ledger: &ledger)
    }
    if case .refused(let reason) = answer { _ = ledger.refuse(.host, reason) }
    return answer
}

private func waitForHostAnswer(to prepared: PreparedHostAction, from provider: any HostProvider, limits: HostLimits, ledger: inout CapabilityLedger) -> HostActionAnswer {
    if let immediate = immediateHostAnswer(to: prepared, from: provider) {
        return hostActionAnswer(from: immediate, to: prepared, limits: limits)
    }
    let done = DispatchSemaphore(value: 0)
    let box = HostActionAnswerBox()
    let asked = Task.detached(executorPreference: ProviderExecutor()) {
        if prepared.needsApproval, let call = prepared.approvalRequest, await !provider.approve(call) {
            box.answer = .refused(.declined)
        } else if !Task.isCancelled {
            box.answer = await performHostAction(prepared, with: provider, limits: limits)
        }
        done.signal()
    }
    guard done.wait(timeout: .now() + limits.timeout(for: prepared.action).inSeconds) == .success else {
        asked.cancel()
        ledger.hostProviderTimedOut = true
        return .failed(.unavailable)
    }
    return box.answer
}
