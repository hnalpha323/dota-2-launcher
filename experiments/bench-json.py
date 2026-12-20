#!/usr/bin/env python3
"""Turn bench.sh run folders into one JSON document per run (schema "bench-run/1").

  experiments/bench-json.py [--pretty] [--out FILE] <run folder>...

Prints a JSON array (one object per folder, in the order given); with --out writes it to FILE.
Reads only; changes nothing in the run folders. Folders without frame data (hero demo runs,
crashed runs) still get a document, with "metrics": null and the reason in "problems".

The metrics come from experiments/frames-summary.py itself (imported, not copied), over the run's
fight window, so avg_fps, low1_fps, low01_fps, p50_ms, p99_ms, max_ms and hitches are the same
numbers bench.sh wrote to .local/results/bench-summary.tsv. Added here: p95_ms (same rank rule as p99_ms)
and frame counts over fixed limits (33.3 / 50 / 100 ms), which frames-summary.py does not print.

Schema (every key is always present; null = the run folder does not record it):

  schema                "bench-run/1"
  folder                run folder name (bench-<label>-<YYYYMMDD-HHMMSS>)
  identity
    label               bench.sh label (run.txt label=)
    variant             label without a trailing "-<n>" run number (ab-1 -> ab), else the label
    run_index           that trailing number, or null
    date                run start, "YYYY-MM-DD HH:MM:SS" (run.txt date=)
    scenario            "replay" (timedemo with frames.csv) or "herodemo"
    workload            {name, demo, demo_sha256, fight_window: [first, last], hero_index}
                        name: the experiments/workloads.sh name whose replay file and fight window
                        match, else null. Runs before fight_window= was recorded used bench.sh's
                        default window (97250-98150); fight_window_source says which.
    cache_state         {value: "cold" | "warm" | null, source: "run.txt" | "label" | null}.
                        run.txt cache_state= (bench.sh CACHE_STATE=, stated by the caller) when set;
                        else guessed from label words (cold, firststart, first -> cold; warm ->
                        warm). ab-compare.py lets you state it instead.
    game_mode           run.txt game_mode= (bench.sh GAME_MODE=on|off|auto, stated by the caller),
                        null when not stated or not recorded (runs before 2026-11-24)
    game_build          run.txt dota_build= (ClientVersion and VersionDate of steam.inf)
    macos               run.txt macos=
    moltenvk_sha256     hash of the game's libMoltenVK.dylib
    video               {fingerprint, settings, fps_max, changed_during_run, swapchain}
                        settings: every "setting.*" value of usercfg-before/video.txt (the user's
                        video settings as the game read them). fingerprint: sha256 (16 hex) over
                        those settings, except the keys in VIDEO_KNOBS, which are treated as
                        experiment variables (r_low_latency lives in video.txt). fps_max: from the
                        copied *_convars.vcfg. changed_during_run: facts.txt says the game reset
                        video.txt. swapchain: "WxH" from MoltenVK's log line. null without Steam.
    environment         {recorded_prefixes, vars}: MVK_* and MTL_* (diagnostic_env=), plus
                        ROSETTA_*, OBJC_* and SDL_* when the run has other_env= (newer bench.sh).
                        Variables outside recorded_prefixes are unknown, not absent.
    extra_args          game arguments beyond bench.sh's fixed ones (list of options, each a
                        string such as "+r_low_latency 1" or "-disable_async_shaders")
    inject, launcher    INJECT / LAUNCHER (file name only), or null when empty
    steam               true when Steam was running (false: NOSTEAM=1)
    power               {source, powermode} from run.txt power=
    shader_cache_before {fingerprint, files: {name: bytes}} of shadercache-before/ (the game's
                        pipeline cache as installed before the run; large files hashed by their
                        first and last 4 MB plus size). Apple's Metal cache is not recorded.
  metrics               {frames, seconds, avg_fps, low1_fps, low01_fps, p50_ms, p95_ms, p99_ms,
                        max_ms, hitches, hitch_rule, over_33ms, over_50ms, over_100ms} or null
  quality               {exit_code, thermal_warning, problems: [text...]}

Timedemo numbers are engine throughput capped by fps_max, not the frame pacing of a real match.
"""
import argparse
import hashlib
import importlib.util
import json
import math
import os
import re
import statistics
import sys

SCHEMA = "bench-run/1"
HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_FIGHT = (97250, 98150)  # bench.sh's default window, used before fight_window= was recorded
VIDEO_KNOBS = {"setting.r_low_latency"}  # video.txt keys that are experiment variables, not "settings"
COLD_WORDS = {"cold", "firststart", "first"}
WARM_WORDS = {"warm"}
FIXED_ARGS = ["-nosteam", "-insecure", "-vulkan", "-novid", "-console", "-condebug", "+sv_lan 1",
              "+sv_cheats 1", "-high", "+map_enable_background_maps 0",
              "+dota_spectator_mode 2"]


def _load_frames_summary():
    sys.dont_write_bytecode = True  # no __pycache__ beside the tracked scripts
    spec = importlib.util.spec_from_file_location("frames_summary", os.path.join(HERE, "frames-summary.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


frames_summary = _load_frames_summary()


def read_kv(path):
    out = {}
    try:
        with open(path, errors="replace") as f:
            for line in f:
                k, sep, v = line.rstrip("\n").partition("=")
                if sep:
                    out.setdefault(k, v)
    except OSError:
        pass
    return out


def read_text(path):
    try:
        with open(path, errors="replace") as f:
            return f.read()
    except OSError:
        return None


def parse_workloads():
    """Workload name -> (demo file name, first, last, hero_index) from workloads.sh (text only)."""
    out = {}
    text = read_text(os.path.join(HERE, "workloads.sh")) or ""
    for m in re.finditer(r"^\s*([A-Za-z0-9_]+)\)\s+export\s+(.*?);;", text, re.M):
        kv = dict(re.findall(r"([A-Z_]+)=(\S+)", m.group(2)))
        if "DEMO" in kv and "FIGHT_FIRST" in kv:
            out[m.group(1)] = (os.path.basename(kv["DEMO"]), int(kv["FIGHT_FIRST"]),
                               int(kv["FIGHT_LAST"]), int(kv.get("HERO_INDEX", 0)),
                               int(kv["PLAY_FIRST"]), int(kv["PLAY_LAST"]))
    return out


WORKLOADS = parse_workloads()


def split_options(s):
    """'-a +b 1 -c' -> ['-a', '+b 1', '-c'] (a new option starts at a token beginning with - or +)."""
    opts = []
    for tok in s.split():
        if tok[:1] in "-+" and not re.fullmatch(r"-?\d+(\.\d+)?", tok):
            opts.append(tok)
        elif opts:
            opts[-1] += " " + tok
        else:
            opts.append(tok)
    return opts


def parse_args_line(args):
    """(extra options, hero_index, demo file name, scenario, play window) from run.txt args=."""
    if args is None:
        return None, None, None, None, None
    scenario = "herodemo" if "+exec_async sdl_herodemo" in args else "replay"
    demo = None
    m = re.search(r"\+timedemoquit (.*?\.dem) ", args)
    if m:
        demo = os.path.basename(m.group(1))
        args = args[:m.start()]
    hero = None
    m = re.search(r"\+dota_spectator_hero_index (\d+)", args)
    if m:
        hero = int(m.group(1))
        args = args[:m.start()] + args[m.end():]
    play = [int(x) for x in re.findall(r"\+timedemo_(?:start|end) (\d+)", args)] or None
    args = re.sub(r"\+timedemo_(start|end) \d+", "", args).replace("+exec_async sdl_herodemo", "")
    extra = [o for o in split_options(args) if o not in FIXED_ARGS]
    return extra, hero, demo, scenario, play


def parse_env(s):
    if s is None:
        return None
    return dict(tok.partition("=")[::2] for tok in s.split() if "=" in tok)


def file_fingerprint(path, size):
    h = hashlib.sha256(str(size).encode())
    with open(path, "rb") as f:
        if size <= 16 << 20:
            h.update(f.read())
        else:
            h.update(f.read(4 << 20))
            f.seek(-(4 << 20), os.SEEK_END)
            h.update(f.read())
    return h.hexdigest()


def shader_cache(folder):
    d = os.path.join(folder, "shadercache-before")
    if not os.path.isdir(d):
        return {"fingerprint": None, "files": None}
    h, files = hashlib.sha256(), {}
    for name in sorted(os.listdir(d)):
        p = os.path.join(d, name)
        if os.path.isfile(p):
            size = os.path.getsize(p)
            files[name] = size
            # shaders.cache is the game's own index next to the blob; the game rewrites it at every
            # start, so it is listed but not part of the fingerprint (only the installed blob is)
            if name != "shaders.cache":
                h.update(f"{name}:{file_fingerprint(p, size)}\n".encode())
    return {"fingerprint": h.hexdigest()[:16], "files": files}


def video_info(folder, facts):
    cfg = os.path.join(folder, "usercfg-before")
    text = read_text(os.path.join(cfg, "video.txt"))
    settings = None
    fp = None
    if text is not None:
        settings = dict(re.findall(r'"(setting\.[^"]+)"\s+"([^"]*)"', text))
        core = sorted((k, v) for k, v in settings.items() if k not in VIDEO_KNOBS)
        fp = hashlib.sha256(json.dumps(core).encode()).hexdigest()[:16]
    fps_max = None
    if os.path.isdir(cfg):
        for name in sorted(os.listdir(cfg)):
            if name.endswith("_convars.vcfg"):
                m = re.search(r'"fps_max"\s+"(\d+)"', read_text(os.path.join(cfg, name)) or "")
                if m:
                    fps_max = int(m.group(1))
                    break
    swap = None
    changed = None
    if facts is not None:
        m = re.search(r"swapchain images with initial size \((\d+), (\d+)\)", facts)
        swap = f"{m.group(1)}x{m.group(2)}" if m else None
        changed = "video.txt CHANGED" in facts
    # the settings the game changed in video.txt during the run (from the copy bench.sh keeps), so a
    # comparison can tell a reset from the game storing a setting the run itself set (+r_low_latency 1)
    changed_keys = None
    after = read_text(os.path.join(folder, "video-after-run.txt"))
    if changed and text is not None and after is not None:
        later = dict(re.findall(r'"(setting\.[^"]+)"\s+"([^"]*)"', after))
        changed_keys = sorted(k for k in set(settings) | set(later) if settings.get(k) != later.get(k))
    return {"fingerprint": fp, "settings": settings, "fps_max": fps_max,
            "changed_during_run": changed, "changed_keys": changed_keys, "swapchain": swap}


def guess_cache_state(label, recorded=None):
    if recorded in ("cold", "warm"):
        return {"value": recorded, "source": "run.txt"}
    words = set(re.split(r"[-_.]", label.lower()))
    if words & COLD_WORDS:
        return {"value": "cold", "source": "label"}
    if words & WARM_WORDS:
        return {"value": "warm", "source": "label"}
    return {"value": None, "source": None}


def frame_deltas(path, first, last):
    """The same frame selection as frames_summary.summarize()."""
    import csv
    deltas = []
    with open(path, newline="") as f:
        for row in csv.DictReader(f):
            if not row or not row.get("demo tick"):
                continue
            c = int(row["demo tick"])
            if first <= c <= last:
                deltas.append(float(row["frame start delta"]))
    return deltas


def metrics(folder, first, last, problems):
    path = os.path.join(folder, "frames.csv")
    if not os.path.isfile(path) or os.path.getsize(path) == 0:
        problems.append("no frame data (frames.csv missing or empty)")
        return None
    try:
        s = frames_summary.summarize(path, first, last)
    except SystemExit as e:  # frames-summary reports bad input with sys.exit(message)
        problems.append(str(e.code).replace(path, "frames.csv"))  # no machine paths in the JSON
        return None
    deltas = frame_deltas(path, first, last)
    ordered = sorted(deltas, reverse=True)
    if len(deltas) != s["frames"]:
        problems.append("internal: frame selection differs from frames-summary.py")
    out = {k: (int(s[k]) if k in ("frames", "hitches") else float(s[k]))
           for k in ("frames", "seconds", "avg_fps", "low1_fps", "low01_fps", "p50_ms", "p99_ms",
                     "max_ms", "hitches")}
    out["p95_ms"] = round(ordered[max(0, math.ceil(len(ordered) * 0.05) - 1)] * 1000, 2)
    out["hitch_rule"] = "frame > 2 x median frame time (frames-summary.py)"
    for ms in (33.3, 50, 100):
        out[f"over_{int(ms)}ms"] = sum(1 for d in deltas if d * 1000 > ms)
    order = ["frames", "seconds", "avg_fps", "low1_fps", "low01_fps", "p50_ms", "p95_ms", "p99_ms",
             "max_ms", "hitches", "hitch_rule", "over_33ms", "over_50ms", "over_100ms"]
    return {k: out[k] for k in order}


def run_document(folder):
    folder = os.path.abspath(folder)
    name = os.path.basename(folder.rstrip("/"))
    run = read_kv(os.path.join(folder, "run.txt"))
    facts = read_text(os.path.join(folder, "facts.txt"))
    problems = []
    if not run:
        problems.append("no run.txt")
    label = run.get("label")
    if label is None:
        m = re.fullmatch(r"bench-(.*)-\d{8}-\d{6}", name)
        label = m.group(1) if m else name
    m = re.fullmatch(r"(.*)-(\d+)", label)
    variant, run_index = (m.group(1), int(m.group(2))) if m else (label, None)

    extra, hero, demo, scenario, play = parse_args_line(run.get("args"))
    window, window_src = None, None
    if "fight_window" in run:
        a, _, b = run["fight_window"].partition("-")
        window, window_src = [int(a), int(b)], "run.txt"
    elif scenario == "replay":
        # Older runs did not record the window: take it from the workloads.sh entry with the same
        # replay file and played range, else bench.sh's default for its default range.
        for n, (d, f, l, h, pf, pl) in WORKLOADS.items():
            if d == demo and play == [pf, pl]:
                window, window_src = [f, l], f"workloads.sh {n} (matched by replay and played range; not recorded)"
        if window is None and play == [97000, 98200]:
            window, window_src = list(DEFAULT_FIGHT), "bench.sh default (not recorded)"
        if window is None:
            problems.append("fight window not recorded and not inferable from the played range")
    wl_name = None
    if demo and window:
        for n, (d, f, l, h, _pf, _pl) in WORKLOADS.items():
            if d == demo and [f, l] == window and (hero is None or h == hero):
                wl_name = n
    power = run.get("power")
    psrc, pmode = None, None
    if power:
        psrc, _, rest = power.partition(", powermode ")
        pmode = rest or None
    thermal = None
    if "thermal_before" in run or "thermal_after" in run:
        t = run.get("thermal_before", "") + run.get("thermal_after", "")
        # pmset -g therm prints "Note: No ... has been recorded" when all is well; otherwise
        # "... warning level set to N" or "CPU_Speed_Limit = N" (below 100 means throttled).
        limits = [int(v) for v in re.findall(r"Speed_Limit\s*=\s*(\d+)", t)]
        thermal = bool(re.search(r"warning level (set|is)", t, re.I)) or any(v < 100 for v in limits)
    exit_code = int(run["exit_code"]) if run.get("exit_code", "").lstrip("-").isdigit() else None
    if exit_code not in (0, None):
        problems.append(f"exit code {exit_code}")
    if exit_code is None and run:
        problems.append("no exit_code (run did not finish?)")
    video = video_info(folder, facts)
    if video["changed_during_run"]:
        problems.append("the game reset video.txt during the run (not the user's settings)")
    if thermal:
        problems.append("thermal or performance warning recorded")
    if psrc and psrc != "AC Power":
        problems.append(f"power source: {psrc}")
    launcher = run.get("launcher") or None
    inject = run.get("inject") or None

    mets = metrics(folder, *window, problems) if scenario == "replay" and window else None
    if scenario != "replay":
        problems.append(f"scenario {scenario}: no timedemo frame data")

    return {
        "schema": SCHEMA,
        "folder": name,
        "identity": {
            "label": label,
            "variant": variant,
            "run_index": run_index,
            "date": run.get("date"),
            "scenario": scenario,
            "workload": {"name": wl_name, "demo": demo, "demo_sha256": run.get("demo_sha256"),
                         "fight_window": window, "fight_window_source": window_src,
                         "hero_index": hero},
            "cache_state": guess_cache_state(label, run.get("cache_state")),
            "game_mode": run.get("game_mode") or None,
            "game_build": (run.get("dota_build") or "").strip() or None,
            "macos": run.get("macos"),
            "moltenvk_sha256": run.get("moltenvk_sha256"),
            "video": video,
            "environment": {"recorded_prefixes": ["MVK_", "MTL_"] + (["ROSETTA_", "OBJC_", "SDL_"]
                                                                       if "other_env" in run else []),
                            "vars": None if "diagnostic_env" not in run else
                            {**parse_env(run.get("diagnostic_env")), **(parse_env(run.get("other_env")) or {})}},
            "extra_args": extra,
            "inject": os.path.basename(inject) if inject else None,
            "launcher": os.path.basename(launcher) if launcher else None,
            "steam": {"yes": True, "no": False}.get(run.get("steam_running")),
            "power": {"source": psrc, "powermode": pmode},
            "shader_cache_before": shader_cache(folder),
        },
        "metrics": mets,
        "quality": {"exit_code": exit_code, "thermal_warning": thermal, "problems": problems},
    }


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("folders", nargs="+")
    p.add_argument("--pretty", action="store_true", help="indent the JSON")
    p.add_argument("--out", help="write to this file instead of stdout")
    a = p.parse_args(argv)
    docs = []
    for f in a.folders:
        if not os.path.isdir(f):
            sys.exit(f"bench-json: not a folder: {f}")
        docs.append(run_document(f))
    text = json.dumps(docs, indent=2 if a.pretty else None)
    if a.out:
        with open(a.out, "w") as f:
            f.write(text + "\n")
    else:
        print(text)


if __name__ == "__main__":
    main(sys.argv[1:])
