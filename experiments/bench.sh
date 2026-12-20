#!/bin/bash
# One offline benchmark run: plays a fixed replay window as a timedemo and summarizes frame times.
#
#   experiments/bench.sh --i-am-offline <label>
#
# Default: Steam must be running in Offline Mode, so the game loads your own settings from
# Steam's userdata folder. NOSTEAM=1 runs without Steam instead (-nosteam; game default settings).
#
# Offline guards (the rule: docs/offline-testing.md):
#   - refuses to run without --i-am-offline
#   - refuses unless Steam is running with Offline Mode saved in its config (or NOSTEAM=1 and
#     Steam is not running)
#   - the game process runs in a sandbox that denies outbound network (only this Mac itself is
#     reachable, for talking to the Steam client), checked before launch
#   - the game is started with -insecure
# The engine itself writes into the Dota install on every run: console.log and the files below,
# and sometimes game/dota/shadercache/vulkan/* (pipeline cache: seen rewritten after a rejected
# cache and with the retired cache-merge hook; otherwise the stock game leaves it alone), Source2BenchV2.csv, timedemo_profile.csv,
# rich_presence_persistent_data.txt, cfg/boot.vcfg and steam_appid.txt next to the binary.
# The shader cache is copied to <output>/shadercache-before/ first (an APFS clone, so no data is written); to revert, copy it back.
# With Steam the game also rewrites files in Steam's userdata/<id>/570/ (video.txt, convars,
# keys). local/cfg is copied to <output>/usercfg-before/ first; afterwards video.txt is restored if it
# changed (the game resets it when it thinks the graphics device changed) and every other changed
# file there is reported (facts.txt; e.g. +fps_max persists into machine_convars.vcfg).
# An interrupted run (Ctrl-C, kill) still removes sdl_herodemo.cfg and restores video.txt.
# The Intel benchmark runs the stock game directly. No alternate libraries or wrappers.
# HERO_INDEX=<n> puts the spectator camera on hero n (default 0; set by `workload fresh`).
# MVK_* and MTL_* variables in the caller's environment are passed to the game and recorded.
# ROSETTA_*, OBJC_* and SDL_* variables reach the game the same way and are recorded as other_env=.
# CACHE_STATE=cold|warm and GAME_MODE=on|off|auto are only
# recorded (run.txt cache_state= / game_mode=), for experiments/ab-compare.py: the script cannot
# tell either by itself, so state them when they matter.
# Every line of the game's output in stdout.log starts with the wall-clock time it was read.
# SCENARIO=herodemo plays no replay: it opens the game's "Demo Hero" mode and runs
# experiments/herodemo.lua, which shows every hero and uses its abilities (for captures; no frame
# data). For that run one file is added to the install, game/dota/cfg/sdl_herodemo.cfg, and
# removed afterwards. HERO_STEP / HERO_FIRST / HERO_LIMIT / HERO_QUIT set the script's options.
# DEMO_SCRIPT=<file.lua> runs another script in the same way.
# Output: .local/results/bench-<label>-<timestamp>/ and one line appended to .local/results/bench-summary.tsv.
# The run folder also keeps the engine's own per-budget-group profile of the run (timedemo_profile.csv,
# only when this run wrote it; see below), read by experiments/profile-summary.py.
# Do not touch the Mac during a run (no app switching, no screenshots).
set -u
cd "$(dirname "$0")/.." || exit 1
ROOT=$PWD

GAME=${GAME:-$HOME/Library/Application Support/Steam/steamapps/common/dota 2 beta/game}
STEAM_LIBS="$HOME/Library/Application Support/Steam/Steam.AppBundle/Steam/Contents/MacOS"
DEMO=${DEMO:-$ROOT/.local/replays/9036234584.dem}
# Timedemo counters for this replay. The fight window (game clock about 37:59-38:59) comes from
# an earlier calibration; a screenshot of the window shows a team fight at 38:16.
PLAY_FIRST=${PLAY_FIRST:-97000} PLAY_LAST=${PLAY_LAST:-98200}
FIGHT_FIRST=${FIGHT_FIRST:-97250} FIGHT_LAST=${FIGHT_LAST:-98150}
TIMEOUT=${TIMEOUT:-300} # seconds before a stuck game is killed
NOSTEAM=${NOSTEAM:-}
if [ -n "$NOSTEAM" ]; then
    NO_NETWORK='(version 1) (allow default) (deny network-outbound)'
    STEAM_ARGS=(-nosteam)
else
    NO_NETWORK='(version 1) (allow default) (deny network-outbound) (allow network-outbound (remote unix-socket)) (allow network-outbound (remote ip "localhost:*"))'
    STEAM_ARGS=()
fi

die() { echo "bench: $*" >&2; exit 1; }
[ "${1:-}" = --i-am-offline ] && [ -n "${2:-}" ] || die "usage: experiments/bench.sh --i-am-offline <label>"
LABEL=$2; shift 2
case $LABEL in *[!A-Za-z0-9._-]*) die "label may only contain letters, digits, '.', '_' and '-'" ;; esac
case ${CACHE_STATE:-} in ''|cold|warm) ;; *) die "CACHE_STATE must be cold or warm" ;; esac
case ${GAME_MODE:-} in ''|on|off|auto) ;; *) die "GAME_MODE must be on, off or auto" ;; esac
[ -z "${INJECT:-}${LAUNCHER:-}${LIB_FIRST:-}${DYLD_INSERT_LIBRARIES:-}" ] || die "stock libraries and game only"
[ "$#" = 0 ] || die "this benchmark uses the fixed Intel launch options"
BIN=$GAME/bin/osx64/dota2.app/Contents/MacOS/dota2
[ -x "$BIN" ] || die "game binary not found: $BIN"
[ -f "$DEMO" ] || die "replay not found: $DEMO"
pgrep -x dota2 >/dev/null && die "Dota 2 is already running; close it first"
if [ -n "$NOSTEAM" ]; then
    pgrep -x steam_osx >/dev/null && die "NOSTEAM=1 but Steam is running; quit Steam first"
else
    pgrep -x steam_osx >/dev/null || die "Steam is not running; open Steam and choose Steam > Go Offline (or use NOSTEAM=1)"
    grep -q '"WantsOfflineMode"[[:space:]]*"1"' "$HOME/Library/Application Support/Steam/config/loginusers.vdf" \
        || die "Steam is not in Offline Mode; choose Steam > Go Offline and wait for it to restart"
fi
[ "$(pmset -g | awk '$1=="lowpowermode"{print $2}')" = 1 ] && die "Low Power Mode is on; turn it off"

# The sandbox must really block the network: a connection attempt has to fail with EPERM (1).
blocked=$(/usr/bin/sandbox-exec -p "$NO_NETWORK" /usr/bin/python3 -c '
import socket
s = socket.socket(); s.settimeout(2)
try: s.connect(("203.0.113.1", 80)); print("connected")
except OSError as e: print(e.errno)')
[ "$blocked" = 1 ] || die "network sandbox check failed (got '$blocked', expected 1); not launching"

OUT=$ROOT/.local/results/bench-$LABEL-$(date +%Y%m%d-%H%M%S)
mkdir -p "$OUT" || die "cannot create $OUT"
[ -d "$GAME/dota/shadercache/vulkan" ] && cp -cRp "$GAME/dota/shadercache/vulkan" "$OUT/shadercache-before"
# With several Steam accounts on this Mac, set USERCFG to the right .../570/local/cfg folder.
USERCFG=${USERCFG:-$(ls -d "$HOME/Library/Application Support/Steam/userdata"/*/570/local/cfg 2>/dev/null | head -1)}
[ -z "$NOSTEAM" ] && [ -d "$USERCFG" ] && cp -Rp "$USERCFG" "$OUT/usercfg-before"
ARGS=(${STEAM_ARGS[@]+"${STEAM_ARGS[@]}"} -insecure -vulkan -novid -console -condebug +sv_lan 1 +sv_cheats 1
    -high +map_enable_background_maps 0)
SCENARIO=${SCENARIO:-replay}
DEMOCFG=$GAME/dota/cfg/sdl_herodemo.cfg
created_cfg=0 usercfg_checked=0
# After the run, or when it is interrupted: the install and the user's settings as they were.
check_usercfg() {
    [ $usercfg_checked = 1 ] && return; usercfg_checked=1
    [ -d "$OUT/usercfg-before" ] || return
    if [ -f "$OUT/usercfg-before/video.txt" ] && ! cmp -s "$OUT/usercfg-before/video.txt" "$USERCFG/video.txt"; then
        echo "video.txt CHANGED during the run (restored afterwards)" >>"$OUT/facts.txt"
        cp -p "$USERCFG/video.txt" "$OUT/video-after-run.txt"
        cp -p "$OUT/usercfg-before/video.txt" "$USERCFG/video.txt"
        echo "bench: warning: the game changed your video.txt; it was restored (changed copy: $OUT/video-after-run.txt)" >&2
    fi
    for f in "$OUT/usercfg-before"/*; do
        name=${f##*/}
        [ "$name" = video.txt ] || [ ! -f "$f" ] || cmp -s "$f" "$USERCFG/$name" ||
            echo "usercfg: $name changed during the run (not restored; the copy from before is in usercfg-before/)" >>"$OUT/facts.txt"
    done
}
cleanup() {
    [ $created_cfg = 1 ] && rm -f "$DEMOCFG"
    check_usercfg
}
trap cleanup EXIT
# Ctrl-C or kill: the game (started in the background, so it ignores SIGINT) is stopped first, so it does not
# rewrite video.txt after the restore
stop_run() {
    [ -n "${pid:-}" ] && kill "$pid" 2>/dev/null && wait "$pid" 2>/dev/null
    pkill -x dota2 2>/dev/null
    [ -n "${watchdog:-}" ] && kill "$watchdog" 2>/dev/null
    exit "$1"
}
trap 'stop_run 130' INT
trap 'stop_run 143' TERM
if [ "$SCENARIO" = herodemo ]; then
    [ -e "$DEMOCFG" ] && die "$DEMOCFG exists already; remove it first"
    created_cfg=1
    # The console treats ';' and '"' specially, so each line is one plain Lua statement.
    load="script SDL_STEP = ${HERO_STEP:-6} SDL_FIRST = ${HERO_FIRST:-1} SDL_LIMIT = ${HERO_LIMIT:-9999} SDL_QUIT = ${HERO_QUIT:-1} if not SDL then local f, e = loadfile('${DEMO_SCRIPT:-$ROOT/experiments/herodemo.lua}') if f then f() else print('[sdl-demo] cannot load: ' .. tostring(e)) end end"
    {
        echo "sleep ${HERO_MENU_WAIT:-25000}"
        echo "dota_demo_hero ${HERO_START:-npc_dota_hero_axe}"
        echo "sleep 20000"
        [ -n "${HERO_PROBE:-}" ] && echo "find script"
        for _ in 1 2 3 4 5 6 7 8; do echo "$load"; echo "sleep 10000"; done
    } >"$DEMOCFG" || die "cannot write $DEMOCFG"
    cp "$DEMOCFG" "$OUT/sdl_herodemo.cfg"
    ARGS+=("$@" +exec_async sdl_herodemo)
else
    ARGS+=(+dota_spectator_mode 2 +dota_spectator_hero_index "${HERO_INDEX:-0}" "$@"
        +timedemo_start "$PLAY_FIRST" +timedemo_end "$PLAY_LAST" +timedemoquit "$DEMO" "$OUT/frames.csv")
fi
{
    echo "label=$LABEL"
    echo "date=$(date '+%Y-%m-%d %H:%M:%S')"
    echo "macos=$(sw_vers -productVersion)"
    echo "dota_build=$(awk -F= '/^ClientVersion|^VersionDate/{printf "%s ", $2}' "$GAME/dota/steam.inf" | tr -d '\r')"
    echo "moltenvk_sha256=$(shasum -a 256 "$GAME/bin/osx64/libMoltenVK.dylib" | cut -d' ' -f1)"
    echo "demo_sha256=$(shasum -a 256 "$DEMO" | cut -d' ' -f1)"
    echo "power=$(pmset -g batt | head -1 | cut -d"'" -f2), powermode $(pmset -g | awk '$1=="powermode"{print $2}')"
    echo "thermal_before=$(pmset -g therm | tr '\n' ' ')"
    echo "steam_running=$(pgrep -x steam_osx >/dev/null && echo yes || echo no)"
    echo "fight_window=$FIGHT_FIRST-$FIGHT_LAST"
    echo "play_window=$PLAY_FIRST-$PLAY_LAST"
    echo "args=${ARGS[*]}"
    echo "inject=${INJECT:-}"
    echo "launcher=${LAUNCHER:-}"
    echo "lib_first=${LIB_FIRST:-}"
    echo "diagnostic_env=$(env | grep -E '^(MVK_|MTL_)' | sort | tr '\n' ' ')"
    echo "other_env=$(env | grep -E '^(ROSETTA_|OBJC_|SDL_)' | sort | tr '\n' ' ')"
    echo "cache_state=${CACHE_STATE:-}"
    echo "game_mode=${GAME_MODE:-}"
} >"$OUT/run.txt"

echo "launch_epoch=$(perl -MTime::HiRes=time -e 'printf "%.3f", time')" >>"$OUT/run.txt"
echo "bench: launching Dota 2 (label $LABEL); it quits by itself. Do not touch the Mac."
cd "$GAME" || die "cannot enter $GAME"
ulimit -n 2048
/usr/bin/caffeinate -di /usr/bin/sandbox-exec -p "$NO_NETWORK" /usr/bin/env \
    DYLD_LIBRARY_PATH="$GAME/bin/osx64:$STEAM_LIBS" "$BIN" "${ARGS[@]}" > >(perl -MTime::HiRes=time -ne 'BEGIN { $| = 1 } printf "%.3f %s", time, $_' >"$OUT/stdout.log") 2>&1 &
pid=$!
# Context sampler: every 5 s the frontmost app and the three busiest processes, to explain slow runs
# (context.log; light: lsappinfo and ps only).
( while kill -0 $pid 2>/dev/null; do
      printf '%s front=%s top=%s\n' "$(date +%H:%M:%S)" "$(lsappinfo info -only name "$(lsappinfo front)" 2>/dev/null | sed -n 's/.*"\(.*\)".*/\1/p' | head -1)" \
          "$(ps -Ao pcpu,comm -r | sed -n 2,4p | awk '{n=$2; sub(/.*\//,"",n); printf "%s:%s ", n, $1}')"
      sleep 5
  done >"$OUT/context.log" ) &
# Watchdog: perl sleeps, then kills the game only if that pid is still our child.
perl -e 'sleep $ARGV[1]; kill 9, $ARGV[0] if getppid() == $ARGV[2]' $pid "$TIMEOUT" $$ &
watchdog=$!
wait $pid; code=$?
kill $watchdog 2>/dev/null; wait $watchdog 2>/dev/null
cd "$ROOT"
[ $created_cfg = 1 ] && rm -f "$DEMOCFG" && created_cfg=0
echo "exit_code=$code" >>"$OUT/run.txt"
echo "thermal_after=$(pmset -g therm | tr '\n' ' ')" >>"$OUT/run.txt"
[ -f "$GAME/dota/console.log" ] && cp "$GAME/dota/console.log" "$OUT/console.log"
# The engine's own profile (VProf lite, on by default: vprof_lite_auto 1): the game writes
# game/dota/timedemo_profile.csv when the timedemo ends (a few ms after frames.csv, before it quits),
# over the whole playback, not the fight window (experiments/profile-summary.py). The file stays there
# from run to run, so it is taken only when it was written after this run's launch (sub-second times:
# the old `-nt frames.csv` test compared whole seconds and missed nearly every run). run.txt gets
# profile=fresh <write time>, or profile=stale / missing when this run did not write one (crash, kill
# before the timedemo's end); a stale file is never copied.
PROFILE=$GAME/dota/timedemo_profile.csv
launch=$(sed -n 's/^launch_epoch=//p' "$OUT/run.txt")
if [ -f "$PROFILE" ]; then
    written=$(stat -f %Fm "$PROFILE")
    if awk -v w="$written" -v l="$launch" 'BEGIN { exit !(w > l) }'; then
        cp -p "$PROFILE" "$OUT/timedemo_profile.csv" && echo "profile=fresh $written" >>"$OUT/run.txt"
    else
        echo "profile=stale $written" >>"$OUT/run.txt"
    fi
else
    echo "profile=missing" >>"$OUT/run.txt"
fi
# Facts the logs give about this run: GPU device id, whether the pipeline cache loaded, swapchain size.
grep -h -E 'Creating render device|pipeline cache blob|MoltenVK version|swapchain images|SteamAPI_Init succeeded|SteamAPI_Init failed|resetting video config|Detected video config' "$OUT/console.log" "$OUT/stdout.log" 2>/dev/null \
    | sed 's/^[0-9/]* [0-9:]* //' >"$OUT/facts.txt"
check_usercfg

if [ "$SCENARIO" = herodemo ]; then
    grep -h -F '[sdl-demo]' "$OUT/console.log" 2>/dev/null | sed 's/^[0-9/]* [0-9:]* //' >"$OUT/herodemo.log"
    echo "bench: hero demo: $(grep -c ' orders$' "$OUT/herodemo.log") heroes shown; $(tail -1 "$OUT/herodemo.log")"
    echo "bench: details in $OUT"
    exit 0
fi
[ -s "$OUT/frames.csv" ] || die "no frame data written (exit code $code); see $OUT/stdout.log"
SUMMARY=$ROOT/.local/results/bench-summary.tsv
[ -f "$SUMMARY" ] || experiments/frames-summary.py --header --label x "$OUT/frames.csv" "$FIGHT_FIRST" "$FIGHT_LAST" | head -1 >"$SUMMARY"
line=$(experiments/frames-summary.py --label "$(basename "$OUT")" "$OUT/frames.csv" "$FIGHT_FIRST" "$FIGHT_LAST") || exit 1
echo "$line" >>"$SUMMARY"
{ head -1 "$SUMMARY"; echo "$line"; } | column -t -s$'\t'
echo "bench: details in $OUT"
