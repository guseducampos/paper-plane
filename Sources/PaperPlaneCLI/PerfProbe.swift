import AppKit
import Darwin
import Foundation

struct PerfUsage {
    let footprint: UInt64
    let peakFootprint: UInt64
    let processorMilliseconds: Double
}

private let perfTimebase: mach_timebase_info_data_t = {
    var info = mach_timebase_info_data_t()
    mach_timebase_info(&info)
    return info
}()

private func perfMilliseconds(ofMachTicks ticks: UInt64) -> Double {
    Double(ticks) * Double(perfTimebase.numer) / Double(perfTimebase.denom) / 1e6
}

func perfUsage(of pid: pid_t) -> PerfUsage? {
    var info = rusage_info_v4()
    let status = withUnsafeMutablePointer(to: &info) { pointer in
        pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
    }
    guard status == 0 else { return nil }
    return PerfUsage(
        footprint: info.ri_phys_footprint,
        peakFootprint: info.ri_lifetime_max_phys_footprint,
        processorMilliseconds: perfMilliseconds(ofMachTicks: info.ri_user_time + info.ri_system_time)
    )
}

func perfOwnUsage() -> PerfUsage {
    perfUsage(of: getpid()) ?? PerfUsage(footprint: 0, peakFootprint: 0, processorMilliseconds: 0)
}

func perfProcessStart(of pid: pid_t) -> timeval? {
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    guard sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
    return info.kp_proc.p_un.__p_starttime
}

func perfMillisecondsSinceProcessStart() -> Double {
    guard let start = perfProcessStart(of: getpid()) else { return -1 }
    var now = timeval()
    gettimeofday(&now, nil)
    return Double(now.tv_sec - start.tv_sec) * 1000 + Double(now.tv_usec - start.tv_usec) / 1000
}

func perfMilliseconds(_ duration: Duration) -> Double {
    let parts = duration.components
    return Double(parts.seconds) * 1000 + Double(parts.attoseconds) / 1e15
}

func perfLine(_ key: String, _ values: Double...) {
    let text = values.map { String(format: "%.3f", $0) }.joined(separator: " ")
    print("\(key) \(text)")
    fflush(stdout)
}

func perfUsageLines(_ phase: String, _ usage: PerfUsage) {
    perfLine("footprint_\(phase)", Double(usage.footprint))
    perfLine("peak_\(phase)", Double(usage.peakFootprint))
    perfLine("cpu_\(phase)", usage.processorMilliseconds)
}

@MainActor
func perfStartApplication() {
    let start = ContinuousClock.now
    NSApplication.shared.setActivationPolicy(.accessory)
    perfLine("app_init", perfMilliseconds(start.duration(to: .now)))
}

nonisolated(unsafe) private var perfRunLoopEntryStamp: Double?

func perfStampNextRunLoopEntry() -> CFRunLoopObserver? {
    perfRunLoopEntryStamp = nil
    let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.entry.rawValue, false, 0) { _, _ in
        perfRunLoopEntryStamp = perfMillisecondsSinceProcessStart()
    }
    CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    return observer
}

func perfTakeRunLoopEntryStamp(_ observer: CFRunLoopObserver?) -> Double {
    if let observer {
        CFRunLoopObserverInvalidate(observer)
    }
    return perfRunLoopEntryStamp ?? -1
}

func perfRepeatedStepText(_ text: String, round: Int) -> String {
    round.isMultiple(of: 2) ? "" : text
}
