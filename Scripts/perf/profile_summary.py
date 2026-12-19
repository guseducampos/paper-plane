import collections
import json
import os
import re
import sys
import xml.etree.ElementTree as ElementTree

IDLE_LEAVES = {"mach_msg2_trap", "__semwait_signal", "__psynch_cvwait", "kevent_id", "__workq_kernreturn"}

BUCKETS = [
    ("Harness: LiveSnapshot fit before each click (outside the timed span)", lambda stack: has(stack, "LiveSnapshot.fit()") and not has(stack, "LiveSnapshot.fitAndDraw()")),
    ("Swift Charts", lambda stack: in_binary(stack, {"Charts"})),
    ("Text layout and drawing (CoreText)", lambda stack: nearest_group(stack) == "text"),
    ("Core Animation commit and drawing", lambda stack: nearest_group(stack) == "drawing"),
    ("Bridge view bodies (NodeView, renderView, ChildViews)", lambda stack: in_module(stack, "paperplane", BRIDGE)),
    ("Program's own view bodies (swiftc build)", lambda stack: in_module(stack, "program", re.compile(r"body\.getter"))),
    ("Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints)", lambda stack: matches(stack, LAYOUT)),
    ("Engine: sharing unchanged subtrees", lambda stack: in_module(stack, "paperplane", re.compile(r"sharingUnchangedParts|ViewNode\.sharing"))),
    ("Engine: building the tree in the VM (makeView, takeViewResult, viewNode)", lambda stack: in_module(stack, "paperplane", re.compile(r"makeView|takeViewResult|viewNode|viewArgument"))),
    ("Engine: VM running the action (Machine.run, library calls)", lambda stack: in_module(stack, "paperplane", re.compile(r"Machine\.|Heap\."))),
    ("Engine: publishing (ProgramModel, ProgramSession)", lambda stack: in_module(stack, "paperplane", re.compile(r"ProgramModel|ProgramSession"))),
    ("SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach)", lambda stack: in_binary(stack, {"AttributeGraph", "SwiftUI", "SwiftUICore"})),
    ("AppKit event handling and run loop", lambda stack: in_binary(stack, {"AppKit", "HIToolbox", "CoreFoundation", "Foundation"})),
]

LAYOUT = re.compile(r"sizeThatFits|LayoutComputer|placeSubviews|placement|explicitAlignment|lengthThatFits|StackLayout|_FrameLayout|_PaddingLayout|_FlexFrameLayout|HVStack|UnaryLayout|ViewLayoutEngine|LayoutEngine|NSISEngine|ViewSizeCache|ViewDimensions")
BRIDGE = re.compile(r"NodeView|renderView|InterpretedView|ProgramView|ChildViews|SpecialView|RenderContext|SandboxedContent")


TEXT_BINARIES = {"CoreText", "libFontParser.dylib", "UIFoundation"}
DRAWING_BINARIES = {"QuartzCore", "CoreGraphics", "RenderBox", "Metal", "IOSurface", "AGXMetalG13X", "libRIP.A.dylib", "CoreImage", "ImageIO", "CoreSVG"}
FRAMEWORK_BINARIES = {"SwiftUI", "SwiftUICore", "AttributeGraph", "AppKit", "Charts", "paperplane", "program"}


def nearest_group(stack):
    for name, binary in stack:
        if binary in TEXT_BINARIES:
            return "text"
        if binary in DRAWING_BINARIES:
            return "drawing"
        if binary in FRAMEWORK_BINARIES:
            return "framework"
    return None


def has(stack, name):
    return any(frame[0].startswith(name) for frame in stack)


def matches(stack, pattern):
    return any(pattern.search(frame[0]) for frame in stack)


def in_binary(stack, names):
    return any(frame[1] in names for frame in stack)


def in_module(stack, binary, pattern):
    return any(frame[1] == binary and pattern.search(frame[0]) for frame in stack)


def load_samples(path, process_name):
    frames = {}
    binaries = {}
    backtraces = {}
    threads = {}
    samples = []
    for _, element in ElementTree.iterparse(path, events=("end",)):
        if element.tag != "row":
            continue
        thread = element.find("thread")
        thread_name = resolve_thread(thread, threads)
        backtrace = element.find("tagged-backtrace")
        if backtrace is None:
            backtrace = element.find("backtrace")
        stack = resolve_backtrace(backtrace, backtraces, frames, binaries)
        samples.append((thread_name, stack))
        element.clear()
    return [stack for thread_name, stack in samples if thread_name.startswith("Main Thread") and f"({process_name}," in thread_name]


def resolve_thread(element, threads):
    if element is None:
        return ""
    if "ref" in element.attrib:
        return threads.get(element.attrib["ref"], "")
    name = element.attrib.get("fmt", "")
    threads[element.attrib.get("id")] = name
    return name


def resolve_backtrace(element, backtraces, frames, binaries):
    if element is None:
        return []
    if "ref" in element.attrib:
        return backtraces.get(element.attrib["ref"], [])
    stack = []
    for frame in element.findall("frame"):
        if "ref" in frame.attrib:
            stack.append(frames.get(frame.attrib["ref"], ("?", "?")))
            continue
        binary = frame.find("binary")
        if binary is not None and "ref" in binary.attrib:
            binary_name = binaries.get(binary.attrib["ref"], "?")
        elif binary is not None:
            binary_name = binary.attrib.get("name", "?")
            binaries[binary.attrib.get("id")] = binary_name
        else:
            binary_name = "?"
        entry = (frame.attrib.get("name", "?"), binary_name)
        frames[frame.attrib.get("id")] = entry
        stack.append(entry)
    backtraces[element.attrib.get("id")] = stack
    return stack


OUTER_FRAMES = re.compile(r"^(start|main)$|CFRunLoop|NSRunLoop|thunk|partial apply|assumeIsolated|waitFor|^perf\(|perfSession|runNativePerf|^closure #\d+ in $|<deduplicated_symbol>|__CFRUNLOOP|^specialized closure #\d+ in waitFor")


def is_idle(stack):
    return bool(stack) and stack[0][0] in IDLE_LEAVES


def bucket_of(stack):
    for name, rule in BUCKETS:
        if rule(stack):
            return name
    return "Everything else"


def summarize(stacks):
    busy = [stack for stack in stacks if stack and not is_idle(stack)]
    buckets = collections.Counter(bucket_of(stack) for stack in busy)
    self_time = collections.Counter(stack[0][0] for stack in busy)
    inclusive = collections.Counter()
    for stack in busy:
        for name in {frame[0] for frame in stack if not OUTER_FRAMES.search(frame[0])}:
            inclusive[name] += 1
    return {
        "samples": len(stacks),
        "busy": len(busy),
        "idle": len(stacks) - len(busy),
        "buckets": buckets.most_common(),
        "self": self_time.most_common(25),
        "inclusive": inclusive.most_common(25),
    }


def short(name, limit=110):
    return name if len(name) <= limit else name[: limit - 1] + "…"


def render(name, summary):
    busy = summary["busy"] or 1
    harness = dict(summary["buckets"]).get(BUCKETS[0][0], 0)
    timed = busy - harness or 1
    lines = [f"### {name}", "", f"Main-thread samples at 1 ms: {summary['samples']}, busy {summary['busy']}, idle in the run loop {summary['idle']}.", ""]
    lines += ["| Bucket | Samples | % of busy | % of busy without the harness fit |", "|---|---|---|---|"]
    for bucket, count in summary["buckets"]:
        without = "" if bucket == BUCKETS[0][0] else f"{count * 100 / timed:.1f}"
        lines.append(f"| {bucket} | {count} | {count * 100 / busy:.1f} | {without} |")
    lines += ["", "Top 25 by self time:", "", "| Symbol | Samples | % of busy |", "|---|---|---|"]
    lines += [f"| `{short(symbol)}` | {count} | {count * 100 / busy:.1f} |" for symbol, count in summary["self"]]
    lines += ["", "Top 25 by inclusive time, leaving out the driver, thunks and run loop frames:", "", "| Symbol | Samples | % of busy |", "|---|---|---|"]
    lines += [f"| `{short(symbol)}` | {count} | {count * 100 / busy:.1f} |" for symbol, count in summary["inclusive"]]
    return lines


def main():
    directory = sys.argv[1]
    profiles = [("engine-ui-dashboard", "paperplane"), ("engine-ui-rows", "paperplane"), ("native-ui-dashboard", "program")]
    output = []
    summaries = {}
    for name, process in profiles:
        path = os.path.join(directory, name + ".xml")
        if not os.path.exists(path):
            output += [f"### {name}", "", "No Time Profiler export was found.", ""]
            continue
        summary = summarize(load_samples(path, process))
        summaries[name] = summary
        output += render(name, summary) + [""]
    with open(os.path.join(directory, "summary.json"), "w") as handle:
        json.dump(summaries, handle, indent=1)
    text = "\n".join(output)
    with open(os.path.join(directory, "summary.md"), "w") as handle:
        handle.write(text + "\n")
    print(text)


main()
