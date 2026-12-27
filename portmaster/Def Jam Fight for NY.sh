#!/bin/bash
# PORTMASTER: defjam.zip, Def Jam Fight for NY.sh
# Def Jam: Fight for NY (Xbox, USA) static recompilation for R36S / dArkOSen.
# Native aarch64 + SDL2 + OpenGL ES 3.0. No emulator, no Wine.
# dArkOSen (Debian Trixie, kernel 4.4) has no Panfrost: the GPU is the
# libmali blob over GBM/KMSDRM. The runtime asks SDL for an ES 3.0
# context and loads every GL entry point via SDL_GL_GetProcAddress, so
# no Mesa-specific path is involved; SDL just needs to be pointed at
# KMSDRM + the libmali EGL/GLES libraries (done below).
# NOTE: defjam_recomp in this folder must be the binary built from the
# user's own default.xbe (USA, title ID 45410049). It contains the
# game's code: personal use only, never redistribute it.

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
# PortMaster lives in different places depending on how it was
# installed: integrated in the firmware (/opt/system/Tools), or on the
# EASYROMS card under tools/ (ArkOS-family default) or ports/.
# Pick the first candidate that actually has control.txt.
controlfolder=""
for candidate in \
  "/opt/system/Tools/PortMaster" \
  "/opt/tools/PortMaster" \
  "$XDG_DATA_HOME/PortMaster" \
  "/roms/tools/PortMaster" \
  "/roms2/tools/PortMaster" \
  "/roms/ports/PortMaster" \
  "/roms2/ports/PortMaster"; do
  if [ -f "$candidate/control.txt" ]; then
    controlfolder="$candidate"
    break
  fi
done

SCRIPT_GAMEDIR="$(cd "$(dirname "$0")" && pwd)/defjam"
if [ -n "$controlfolder" ]; then
  # shellcheck disable=SC1091
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  get_controls
  GAMEDIR="/$directory/ports/defjam"
  # If control.txt points at the other card (SD1 vs SD2) and this port
  # is not there, fall back to the folder next to this script.
  if [ ! -d "$GAMEDIR" ] && [ -d "$SCRIPT_GAMEDIR" ]; then
    GAMEDIR="$SCRIPT_GAMEDIR"
  fi
else
  # No PortMaster found (or running the script by hand over SSH): the
  # game still launches, but without PortMaster's controller mapping.
  GAMEDIR="$SCRIPT_GAMEDIR"
fi

# Log everything from here on to defjam/defjam.log on the card,
# including early failures (missing game data / missing binary) that
# happen before the runtime starts. Plain file redirection (no
# tee/process substitution) so nothing is lost to buffering.
LOGFILE="$GAMEDIR/defjam.log"
if [ -d "$GAMEDIR" ] && ( : >>"$LOGFILE" ) 2>/dev/null; then
  : >"$LOGFILE"
  exec >>"$LOGFILE" 2>&1
  echo "defjam-r36s: launcher start $(date '+%Y-%m-%d %H:%M:%S %z' 2>/dev/null)"
  echo "defjam-r36s: GAMEDIR=$GAMEDIR (dArkOSen build, v1.20)"
  # Identify the exact binary in every log (same as archr-v3):
  # version confusion cost a test round on ArchR.
  if command -v sha256sum >/dev/null 2>&1 && [ -f "$GAMEDIR/defjam_recomp" ]; then
    echo "defjam-r36s: binary sha256=$(sha256sum "$GAMEDIR/defjam_recomp" 2>/dev/null | cut -d' ' -f1) size=$(wc -c <"$GAMEDIR/defjam_recomp" 2>/dev/null)"
  fi
  if [ -n "$controlfolder" ]; then
    echo "defjam-r36s: PortMaster=$controlfolder CFW_NAME=${CFW_NAME:-unknown}"
  else
    echo "defjam-r36s: WARNING PortMaster not found; no controller mapping from get_controls"
  fi
fi

cd "$GAMEDIR" || exit 1

# dArkOSen has no Wayland compositor for ports: SDL goes straight to
# KMS/DRM with the libmali EGL/GLES blob, audio via ALSA (the runtime
# opens SDL audio directly; no PulseAudio needed). All four can be
# overridden from the environment for debugging over SSH.
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-kmsdrm}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-alsa}"
export SDL_VIDEO_GL_DRIVER="${SDL_VIDEO_GL_DRIVER:-libGLESv2.so}"
export SDL_VIDEO_EGL_DRIVER="${SDL_VIDEO_EGL_DRIVER:-libEGL.so}"
# The runtime reads the pad natively through SDL_GameController, so it
# needs PortMaster's mapping for the built-in controls. No gptokeyb:
# key mapping would duplicate input.
[ -n "${sdl_controllerconfig:-}" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
echo "defjam-r36s: SDL_VIDEODRIVER=$SDL_VIDEODRIVER SDL_AUDIODRIVER=$SDL_AUDIODRIVER"
echo "defjam-r36s: SDL_VIDEO_GL_DRIVER=$SDL_VIDEO_GL_DRIVER SDL_VIDEO_EGL_DRIVER=$SDL_VIDEO_EGL_DRIVER"

# No driver switch exists or is needed on dArkOSen: libmali is the only
# GPU driver and this build is made for it. Just record what we found.
if [ -d /sys/module/panfrost ]; then
  echo "defjam-r36s: GPU driver = panfrost (unexpected on dArkOSen; GLES build still applies)"
elif [ -e /dev/mali0 ]; then
  echo "defjam-r36s: GPU driver = libmali (expected on dArkOSen)"
else
  echo "defjam-r36s: GPU driver not detected (no /dev/mali0, no panfrost module)"
fi

# The package ships zero game assets. The user supplies the extracted
# contents of their own USA Xbox disc: default.xbe plus the game
# folders (assets/, audio/, fonts/, motion/, movies/, screens/, ...).
has_gamedata() {
  local dir="$1"
  [ -f "$dir/default.xbe" ] && [ -d "$dir/assets" ] && [ -d "$dir/audio" ]
}

GAMEDATA_DIR="$GAMEDIR/game"
if ! has_gamedata "$GAMEDATA_DIR"; then
  # Common copy mistake: game/<game folder>/... one level too deep.
  # Accept it instead of failing the first launch.
  for sub in "$GAMEDIR/game"/*/; do
    [ -d "$sub" ] || continue
    if has_gamedata "${sub%/}"; then
      GAMEDATA_DIR="${sub%/}"
      echo "defjam-r36s: using nested game data folder: $GAMEDATA_DIR"
      break
    fi
  done
fi

if ! has_gamedata "$GAMEDATA_DIR"; then
  echo "defjam-r36s: game data not found in $GAMEDIR/game/"
  echo "defjam-r36s: copy the extracted contents of your own USA Xbox"
  echo "defjam-r36s: Def Jam: Fight for NY disc into game/ (default.xbe,"
  echo "defjam-r36s: assets/, audio/, fonts/, motion/, movies/, screens/,"
  echo "defjam-r36s: fighter.xml, gamedata.xml, gconfig.xml, venue.xml)."
  echo "defjam-r36s: see README-INSTALACAO.txt in the port folder."
  if command -v pm_finish >/dev/null 2>&1; then pm_finish; fi
  exit 1
fi

if [ ! -x "$GAMEDIR/defjam_recomp" ]; then
  echo "defjam-r36s: defjam_recomp binary missing or not executable."
  echo "defjam-r36s: this package ships without the game binary: it is"
  echo "defjam-r36s: built from your own default.xbe (USA, title ID"
  echo "defjam-r36s: 45410049) and contains the game's code, so it is"
  echo "defjam-r36s: personal-use only. Place the built defjam_recomp"
  echo "defjam-r36s: next to this launcher's defjam/ folder and retry."
  if command -v pm_finish >/dev/null 2>&1; then pm_finish; fi
  exit 1
fi

if command -v pm_platform_helper >/dev/null 2>&1; then
  pm_platform_helper "$GAMEDIR/defjam_recomp"
fi

# Runtime knobs (all overridable from the environment):
#   DEFJAM_GAME_DIR   where the extracted disc lives (detected above)
#   RECOMP_GL_SCALE   render scale; 0.75 default since v1.12 (best
#                     known fight fps, v1.8). 0.5 = 320x240 exact 2:1,
#                     1 = native 640x480. A/B in the same arena.
#   RECOMP_GL_SKIP=0  adaptive render frameskip OFF by default since
#                     v1.11: on device (v1.10) it skipped 49 of 120
#                     fight frames and played horribly -- the judder
#                     costs more than the fps it buys. Opt-in only:
#                     set 1 to re-enable the guarded skip (arms after
#                     3 consecutive slow >40 ms AND heavy >=150-draw
#                     presented frames; menus/FMV never arm it).
#   RECOMP_GL_PRESENT_NEAREST=1
#                     nearest present blit (default since v1.13:
#                     swap was 17-20 ms at scale 0.75 with linear;
#                     the RGA rescales to the panel anyway). Set 0
#                     for the linear blit (v1.8/v1.12 config).
#   RECOMP_GL_VBIND=1 vertex attrib binding (GLES 3.1): cached
#                     attrib formats, 1-3 buffer binds per draw
#                     instead of ~8 glVertexAttribPointer. Set 0
#                     for the old pointer path.
#   RECOMP_GL_NOSHADOW=0
#                     shadows ON (default since v1.15: the v1.14
#                     no-shadow test skipped 24-42 draws/frame in
#                     the fight with no perceived gain and the
#                     user asked for it out). Set 1 to opt back
#                     into skipping shadow-signature draws.
#   RECOMP_GL_UNI_MERGE=0
#                     uniform row runs sent exactly (v1.12 way).
#                     The v1.13 merge (8) raised uni 3.4-4.9 ms to
#                     9.6-13.3 ms on device; set 8 to reproduce.
#   RECOMP_GL_MAP=1   map/unmap vertex/index upload (default again
#                     since v1.16: the v1.15 glBufferSubData default
#                     made the game stutter badly on this device --
#                     user had to set MAP=1 by hand. Set 0 only to
#                     reproduce that A/B.)
#   RECOMP_GL_QUEUE_FLIPS=2  (v1.17 safe default; =3 in v1.16 gave black screen, opt-in only)
#   RECOMP_GL_QUEUE_SINGLEPASS=0 (v1.17 safe default two-pass; =1 was v1.16 experiment, opt-in only)
#                     frames allowed queued executor->GL (v1.16;
#                     was 2). Swap waits 16-20 ms and exec-wait was
#                     26-33%, so one more pipeline frame; cost is up
#                     to one frame of input latency. Set 2 for old.
#   RECOMP_GL_SWAP_INTERVAL=0
#                     asked of SDL; the log prints what stuck.
#                     Try -1 (adaptive) as an A/B.
#   RECOMP_GL_UNI_FULL_AT=8
#                     if more than 8 scattered uniform rows-runs
#                     changed, send one full 192-row upload instead
#                     of many small glUniform4fv calls (v1.15).
#                     Set 0 for always-exact runs (v1.14).
#   RECOMP_EXIT_THREAD=1
#                     dedicated evdev exit thread (SELECT+START or
#                     L1+R1+START, independent of SDL/game threads).
#                     Set 0 only to diagnose.
#   RECOMP_GL_MEDP=1  mediump fragment shaders (fp16 on Mali).
#                     Set 0 if colours band or fog/specular look wrong.
#   RECOMP_GL_NOAA=1  store the 1280x480 AA back buffer at logical
#                     640x480 (half the fill/present bandwidth, no
#                     vertical loss; the panel is 640x480 anyway).
#                     Set 0 to restore 2x horizontal supersampling.
#   RECOMP_GL_THREAD=1 executor decodes on one core, GL submission
#                     replays on another (upstream Switch path).
#                     Set 0 if it misbehaves on this firmware.
#   RECOMP_PERF_LOG=1 [perf] line every 120 frames in the log
#                     (fps, draws, gl-draw/flip/swap ms, queue %).
#   RECOMP_QUIET=1    drop periodic runtime logging (less SD traffic);
#                     set RECOMP_QUIET=0 when diagnosing a failure.
#   RECOMP_GL_TRACE=1 verbose GL logging for driver diagnosis.
# Video is confirmed working since v1.6: YUV stats off by default.
export RECOMP_GL_YUV_TRACE="${RECOMP_GL_YUV_TRACE:-0}"
export DEFJAM_GAME_DIR="$GAMEDATA_DIR"
export RECOMP_GL_SCALE="${RECOMP_GL_SCALE:-0.75}"
export RECOMP_GL_SKIP="${RECOMP_GL_SKIP:-0}"
export RECOMP_GL_PRESENT_NEAREST="${RECOMP_GL_PRESENT_NEAREST:-1}"
export RECOMP_GL_MEDP="${RECOMP_GL_MEDP:-1}"
export RECOMP_GL_NOAA="${RECOMP_GL_NOAA:-1}"
export RECOMP_GL_THREAD="${RECOMP_GL_THREAD:-1}"
export RECOMP_PERF_LOG="${RECOMP_PERF_LOG:-1}"
export RECOMP_QUIET="${RECOMP_QUIET:-1}"
# v1.12 regression bisect: defaults restore the best-known fight config
# (v1.8, ~17 fps same arena: scale 0.75, linear present, always-discard
# alpha shader) plus thread affinity. The v1.9-v1.11 changes are each
# one env away, A/B one at a time in the same arena:
#   RECOMP_GL_SCALE=0.5 / 0.75 / 1     render scale
#   RECOMP_GL_PRESENT_NEAREST=0        linear present (v1.8/v1.12)
#   RECOMP_GL_ALPHA_DISCARD=0          discard only when alpha test can
#                                      reject (v1.11; 1 = old shader)
#   RECOMP_GL_BIND_CACHE=0             rebind VAO/buffers per draw
#                                      (pre-v1.11)
#   RECOMP_GL_UNI_DIFF=0               full 192-row uniform upload
#                                      (pre-v1.9)
#   RECOMP_GL_MAP=0                    glBufferSubData (stutters
#                                      on this device, v1.15 test)
#   RECOMP_AFFINITY=0                  threads float (pre-v1.12);
#                                      also RECOMP_GUEST_ONE_CORE=0
# v1.20 single experiment: alpha discard only when the alpha test can
# actually reject. An always-present discard (even unreachable) disables
# early-depth / hidden-surface removal on the Mali-G31; most opaque
# fight geometry runs test off/ALWAYS, so those shaders now carry no
# discard at all. Semantics unchanged (rejecting draws keep it).
# Rollback/A-B: RECOMP_GL_ALPHA_DISCARD=1 (v1.19 behaviour).
export RECOMP_GL_ALPHA_DISCARD="${RECOMP_GL_ALPHA_DISCARD:-0}"
export RECOMP_GL_NOSHADOW="${RECOMP_GL_NOSHADOW:-0}"
export RECOMP_GL_MAP="${RECOMP_GL_MAP:-1}"
export RECOMP_GL_QUEUE_FLIPS="${RECOMP_GL_QUEUE_FLIPS:-2}"
# RECOMP_GL_SWAP_INTERVAL intentionally unset (v1.17: v1.16 asked 0, got 1, black screen)
export RECOMP_GL_UNI_MERGE="${RECOMP_GL_UNI_MERGE:-0}"
export RECOMP_GL_UNI_FULL_AT="${RECOMP_GL_UNI_FULL_AT:-8}"
# v1.19 experiment (user idea, FNV-handheld style): RECOMP_GL_TEX_HALF=1
# uploads decoded textures >=128px at half size (box filter), cutting
# upload/GPU texture traffic 4x; HUD/fonts/video untouched. Rollback: 0.
export RECOMP_GL_TEX_HALF="${RECOMP_GL_TEX_HALF:-1}"
export RECOMP_AFFINITY="${RECOMP_AFFINITY:-1}"
export RECOMP_GUEST_ONE_CORE="${RECOMP_GUEST_ONE_CORE:-2}"
# DEFJAM_SKIP_INTRO: keep 0. Reporting the opening movies as missing
# (1) was tested on device in v1.2 and the game hangs forever on the
# logo screen waiting for eagames.mad -- it does not skip gracefully.
# The movies play normally now that rendering works; press START/A
# in game to skip them like on the Xbox.
# Exit: hold SELECT+START together for ~0.5s, or L1+R1+START
# (handled by the runtime itself, incl. a dedicated evdev thread;
# the firmware hotkey does not reach this port).
export DEFJAM_SKIP_INTRO="${DEFJAM_SKIP_INTRO:-0}"
echo "defjam-r36s: starting runtime, game=$DEFJAM_GAME_DIR gl-scale=$RECOMP_GL_SCALE noaa=$RECOMP_GL_NOAA gl-thread=$RECOMP_GL_THREAD medp=$RECOMP_GL_MEDP skip=$RECOMP_GL_SKIP present-nearest=$RECOMP_GL_PRESENT_NEAREST alpha-discard=$RECOMP_GL_ALPHA_DISCARD vbind=${RECOMP_GL_VBIND:-1} affinity=$RECOMP_AFFINITY guest-one-core=$RECOMP_GUEST_ONE_CORE noshadow=$RECOMP_GL_NOSHADOW uni-merge=$RECOMP_GL_UNI_MERGE map=$RECOMP_GL_MAP tex-half=$RECOMP_GL_TEX_HALF"
"$GAMEDIR/defjam_recomp" "$@"
status=$?
echo "defjam-r36s: runtime exited with status $status"

if command -v pm_finish >/dev/null 2>&1; then pm_finish; fi
exit "$status"
