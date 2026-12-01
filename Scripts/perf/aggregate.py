import json
import os
import statistics
import sys

SIDES = ["engine", "native", "appkit", "web-vanilla", "web-react"]
SIDE_TITLES = {"engine": "engine", "native": "swiftc -O", "appkit": "AppKit", "web-vanilla": "web vanilla", "web-react": "web React"}
RATIO_TITLES = {"native": "engine / swiftc", "appkit": "engine / AppKit", "web-vanilla": "engine / vanilla", "web-react": "engine / React"}
NOISE_LIMIT = 0.15


def parse_run(path):
    scalars = {}
    steps = {}
    processes = {}
    with open(path) as handle:
        for line in handle:
            fields = line.split()
            if not fields:
                continue
            key = fields[0]
            if key == "step":
                values = [float(value) for value in fields[1:]]
                steps[int(values[0])] = values[1:]
            elif key.startswith("process_"):
                phase = key[len("process_"):]
                name = fields[1]
                entry = processes.setdefault(phase, {}).setdefault(name, [0.0, 0.0, 0.0, 0])
                entry[0] += float(fields[3])
                entry[1] += float(fields[4])
                entry[2] += float(fields[5])
                entry[3] += 1
            else:
                try:
                    scalars[key] = [float(value) for value in fields[1:]]
                except ValueError:
                    continue
    return scalars, steps, processes


def scalar(run, key):
    values = run[0].get(key)
    return values[0] if values else None


def derived(side, run):
    get = lambda key: scalar(run, key)
    result = {}
    cold = get("cold")
    if cold is None or cold < 0:
        return None
    result["cold"] = cold
    result["start_to_main"] = get("start_to_main")
    result["app_init"] = get("app_init")
    before = get("before_show")
    if side == "engine":
        result["compile"] = get("compile")
        result["build"] = get("build")
        result["draw"] = get("draw")
        result["hosting_setup"] = cold - before - get("build") - get("draw")
        result["first_in_process"] = get("compile") + cold - before
        result["warm_first"] = get("warm_total")
        result["warm_compile"] = get("warm_compile")
    elif side in ("native", "appkit"):
        result["draw"] = get("draw")
        result["hosting_setup"] = cold - before - get("draw")
        result["first_in_process"] = cold - before
        result["warm_first"] = get("warm_total")
    else:
        result["webview_init"] = get("webview_init")
        result["load_to_paint"] = get("first")
        result["page_dom_content_loaded"] = get("page_dcl")
        result["page_first_paint"] = get("page_first")
        result["first_in_process"] = cold - before
        result["warm_first"] = get("warm_total")
        result["frame_interval"] = get("frame_interval")
    steps = run[1]
    totals = [steps[index][0] for index in sorted(steps)]
    stalls = [steps[index][1] for index in sorted(steps)]
    result["step_totals"] = totals
    result["longest_stall"] = max(stalls) if stalls else None
    if side.startswith("web"):
        result["page_event_to_paint"] = [steps[index][2] for index in sorted(steps)]
        result["page_js_and_layout"] = [steps[index][3] for index in sorted(steps)]
        page_gaps = [steps[index][4] for index in sorted(steps)]
        result["page_longest_gap"] = max(page_gaps) if page_gaps else None
    for phase in ["first", "steps", "warm"]:
        result["footprint_" + phase] = get("footprint_" + phase)
        result["peak_" + phase] = get("peak_" + phase)
        result["cpu_" + phase] = get("cpu_" + phase)
    if result["cpu_steps"] is not None and result["cpu_first"] is not None:
        result["cpu_during_steps"] = result["cpu_steps"] - result["cpu_first"]
    result["load"] = get("load")
    result["processes"] = run[2]
    return result


def summarize(values):
    values = [value for value in values if value is not None]
    if not values:
        return None
    median = statistics.median(values)
    spread = (max(values) - min(values)) / median if median else 0.0
    return {"median": median, "min": min(values), "max": max(values), "spread": spread, "n": len(values), "values": values}


def load_results(raw):
    results = {}
    for program in sorted(os.listdir(raw)):
        directory = os.path.join(raw, program)
        if not os.path.isdir(directory):
            continue
        for side in SIDES:
            side_directory = os.path.join(directory, side)
            if not os.path.isdir(side_directory):
                continue
            runs = []
            for name in sorted(os.listdir(side_directory), key=lambda item: int(item.split(".")[0]) if item.split(".")[0].isdigit() else -1):
                if not name.endswith(".txt") or not name.split(".")[0].isdigit():
                    continue
                run = parse_run(os.path.join(side_directory, name))
                if scalar(run, "warmup") == 1:
                    continue
                values = derived(side, run)
                if values is not None:
                    runs.append(values)
            results.setdefault(program, {})[side] = runs
    return results


def aggregate_side(runs):
    if not runs:
        return None
    summary = {}
    keys = [key for key in runs[0] if key not in ("step_totals", "page_event_to_paint", "page_js_and_layout", "processes")]
    for key in keys:
        summary[key] = summarize([run.get(key) for run in runs])
    step_count = min(len(run["step_totals"]) for run in runs)
    summary["steps"] = [summarize([run["step_totals"][index] for run in runs]) for index in range(step_count)]
    pooled = [run["step_totals"][index] for run in runs for index in range(step_count)]
    summary["steps_pooled"] = summarize(pooled)
    for key in ("page_event_to_paint", "page_js_and_layout"):
        if key in runs[0]:
            summary[key] = [summarize([run[key][index] for run in runs]) for index in range(step_count)]
    processes = {}
    for phase in ("first", "steps"):
        names = sorted({name for run in runs for name in run["processes"].get(phase, {})})
        for name in names:
            processes.setdefault(phase, {})[name] = {
                "footprint": summarize([run["processes"].get(phase, {}).get(name, [None])[0] for run in runs]),
                "cpu": summarize([run["processes"].get(phase, {}).get(name, [None, None, None])[2] for run in runs]),
                "count": summarize([run["processes"].get(phase, {}).get(name, [None, None, None, None])[3] for run in runs]),
            }
    summary["processes"] = processes
    return summary


def milliseconds(entry, digits=1):
    if entry is None:
        return "n/a"
    text = f"{entry['median']:.{digits}f}"
    if entry["spread"] > NOISE_LIMIT and entry["n"] > 1:
        text += f" (spread {entry['spread'] * 100:.0f}%)"
    return text


def megabytes(entry):
    if entry is None:
        return "n/a"
    text = f"{entry['median'] / 1048576:.1f}"
    if entry["spread"] > NOISE_LIMIT and entry["n"] > 1:
        text += f" (spread {entry['spread'] * 100:.0f}%)"
    return text


def pooled_median(entry):
    return "n/a" if entry is None else f"{entry['median']:.1f}"


def worst(entry):
    return "n/a" if entry is None else f"{entry['max']:.1f}"


def ratio(engine, other):
    if engine is None or other is None or other["median"] == 0:
        return "n/a"
    return f"{engine['median'] / other['median']:.2f}"


def table(program, sides):
    rows = []
    def add(title, key, formatter=milliseconds):
        entries = [sides.get(side, {}).get(key) if sides.get(side) else None for side in SIDES]
        engine = entries[0]
        rows.append([title] + [formatter(entry) for entry in entries] + [ratio(engine, entry) for entry in entries[1:]])
    add("Cold start to first frame, ms", "cold")
    add("First frame in a running process, ms", "first_in_process")
    add("Warm first frame (second instance), ms", "warm_first")
    rows.append(["Press to frame, median of all steps of all runs, ms"] + [pooled_median(sides[side]["steps_pooled"]) if sides.get(side) else "n/a" for side in SIDES]
                + [ratio(sides["engine"]["steps_pooled"] if sides.get("engine") else None, sides[side]["steps_pooled"] if sides.get(side) else None) for side in SIDES[1:]])
    rows.append(["Press to frame, worst step of all runs, ms"] + [worst(sides[side]["steps_pooled"]) if sides.get(side) else "n/a" for side in SIDES] + [""] * (len(SIDES) - 1))
    add("Longest host main-thread stall, ms", "longest_stall")
    add("Longest page event-loop gap, ms", "page_longest_gap")
    add("Footprint after first frame, MB", "footprint_first", megabytes)
    add("Footprint after steps, MB", "footprint_steps", megabytes)
    add("Peak footprint by the end of the steps, MB", "peak_steps", megabytes)
    add("CPU time, launch to first frame, ms", "cpu_first")
    add("CPU time during the steps, ms", "cpu_during_steps")
    header = [""] + [SIDE_TITLES[side] for side in SIDES] + [RATIO_TITLES[side] for side in SIDES[1:]]
    lines = [f"#### {program}", "", "| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    lines += ["| " + " | ".join(row) + " |" for row in rows]
    return lines


def step_table(program, sides):
    if not sides.get("engine"):
        return []
    count = len(sides["engine"]["steps"])
    if count == 0:
        return []
    header = ["Step"] + [SIDE_TITLES[side] + " median / worst" for side in SIDES] + ["vanilla page JS+layout", "React page JS+layout"]
    lines = ["", f"Press to frame per step for {program}, ms:", "", "| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    for index in range(count):
        cells = [str(index)]
        for side in SIDES:
            steps = sides.get(side, {}).get("steps") if sides.get(side) else None
            entry = steps[index] if steps and index < len(steps) else None
            cells.append("n/a" if entry is None else f"{milliseconds(entry)} / {entry['max']:.1f}")
        for side in ("web-vanilla", "web-react"):
            layout = sides.get(side, {}).get("page_js_and_layout") if sides.get(side) else None
            entry = layout[index] if layout and index < len(layout) else None
            cells.append(milliseconds(entry, 0))
        lines.append("| " + " | ".join(cells) + " |")
    return lines


def split_table(results):
    header = ["Program", "engine: to main", "app init", "compile", "build", "hosting setup", "draw", "swiftc: to main", "hosting setup", "draw", "AppKit: to main", "view setup", "draw", "vanilla: to main", "web view init", "load to paint", "React: load to paint"]
    lines = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    for program, sides in results.items():
        engine = sides.get("engine") or {}
        native = sides.get("native") or {}
        appkit = sides.get("appkit") or {}
        vanilla = sides.get("web-vanilla") or {}
        react = sides.get("web-react") or {}
        cells = [program,
                 milliseconds(engine.get("start_to_main")), milliseconds(engine.get("app_init")), milliseconds(engine.get("compile"), 2),
                 milliseconds(engine.get("build"), 2), milliseconds(engine.get("hosting_setup")), milliseconds(engine.get("draw")),
                 milliseconds(native.get("start_to_main")), milliseconds(native.get("hosting_setup")), milliseconds(native.get("draw")),
                 milliseconds(appkit.get("start_to_main")), milliseconds(appkit.get("hosting_setup")), milliseconds(appkit.get("draw")),
                 milliseconds(vanilla.get("start_to_main")), milliseconds(vanilla.get("webview_init")), milliseconds(vanilla.get("load_to_paint")),
                 milliseconds(react.get("load_to_paint"))]
        lines.append("| " + " | ".join(cells) + " |")
    return lines


def process_table(results):
    header = ["Program", "variant", "phase", "Host", "WebContent", "GPU", "Networking", "sum"]
    lines = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    for program, sides in results.items():
        for side in ("web-vanilla", "web-react"):
            summary = sides.get(side)
            if not summary:
                continue
            for phase in ("first", "steps"):
                processes = summary["processes"].get(phase, {})
                cells = [program, SIDE_TITLES[side], phase]
                for name in ("Host", "WebContent", "GPU", "Networking"):
                    entry = processes.get(name)
                    text = megabytes(entry["footprint"]) if entry else "n/a"
                    if entry and entry["count"] and entry["count"]["median"] > 1:
                        text += f" ({entry['count']['median']:.0f} processes)"
                    cells.append(text)
                cells.append(megabytes(summary.get("footprint_" + phase)))
                lines.append("| " + " | ".join(cells) + " |")
    return lines


def main():
    raw, out = sys.argv[1], sys.argv[2]
    results = {program: {side: aggregate_side(runs) for side, runs in sides.items()} for program, sides in load_results(raw).items()}
    with open(os.path.join(out, "results.json"), "w") as handle:
        json.dump(results, handle, indent=1, sort_keys=True)
    with open(os.path.join(out, "results.tsv"), "w") as handle:
        handle.write("program\tside\tmetric\tmedian\tmin\tmax\tspread\tn\n")
        for program, sides in results.items():
            for side, summary in sides.items():
                if not summary:
                    continue
                for key, entry in summary.items():
                    if isinstance(entry, dict) and "median" in entry:
                        handle.write(f"{program}\t{side}\t{key}\t{entry['median']:.3f}\t{entry['min']:.3f}\t{entry['max']:.3f}\t{entry['spread']:.3f}\t{entry['n']}\n")
                for index, entry in enumerate(summary.get("steps", [])):
                    if entry:
                        handle.write(f"{program}\t{side}\tstep{index}\t{entry['median']:.3f}\t{entry['min']:.3f}\t{entry['max']:.3f}\t{entry['spread']:.3f}\t{entry['n']}\n")
    lines = []
    meta = os.path.join(raw, "meta.txt")
    if os.path.exists(meta):
        lines += ["```", open(meta).read().strip(), "```", ""]
    loads = [run["load"] for sides in load_results(raw).values() for runs in sides.values() for run in runs if run.get("load") is not None]
    if loads:
        lines += [f"Load average (1 minute) at the start of each measured run: median {statistics.median(loads):.2f}, min {min(loads):.2f}, max {max(loads):.2f}.", ""]
    for program in results:
        lines += table(program, results[program]) + step_table(program, results[program]) + [""]
    lines += ["#### Cold start split, medians in ms", ""] + split_table(results) + [""]
    lines += ["#### Web footprint by process, medians in MB", ""] + process_table(results) + [""]
    text = "\n".join(lines)
    with open(os.path.join(out, "results.md"), "w") as handle:
        handle.write(text + "\n")
    print(text)


main()
