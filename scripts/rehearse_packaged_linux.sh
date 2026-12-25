#!/usr/bin/env bash
set -euo pipefail

# Issue #7 Packaged Linux Desktop First-Chapter Rehearsal
# Reuses official Godot 4.8-stable Linux binary + official export templates (SHA-512 verified).
# Produces a local/CI candidate archive + machine-readable receipts ONLY (no itch.io publish).

GODOT_VERSION="4.8-stable"
GODOT_TEMPLATE_DIR_VERSION="4.8.stable"
# The export runs on the machine it targets, so the rehearsal can start the game.
case "$(uname -m)" in
    x86_64)
        ARCH="x86_64"
        PRESET_NAME="Linux Desktop"
        GODOT_LINUX_SHA512="3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b"
        GODOT_BIN_SHA512="6d85ecb672228d38d829077729121e6f353bc1fefba60009524afcb833093b4a1f73ff27de118998f82fc2ae1c5a718fbfce3493f61ff1ac277c3714dcee7ee7"
        TEMPLATE_SHA512="99a8b13e67aac2ff408fb51efb272c9bab3508f9916f8c3b355cd10fe19e127a20328d2c7dd13c0dc14dd8dcd6d34068f58f37a8c1ab940ba7afacbff7e176bf"
        ;;
    aarch64|arm64)
        ARCH="arm64"
        PRESET_NAME="Linux ARM64 Desktop"
        GODOT_LINUX_SHA512="c137be7214ece88592209cb92d9b6e23c841941a2ddd919469232cff6acd284d9122cdec958bc791277da62b0520d828c370894601cbffc087054bcfa90a289c"
        GODOT_BIN_SHA512="a48b19cf2fe32e52013285e7d840eed2497ea1151fad31c58abf99c41fc3e3be547059d4acc3a6c83b0fb96ca6e73e4ea6524640e1a5d95fde328d789ee5ee54"
        TEMPLATE_SHA512="036d2deec97239b55f531c7a814aaa335ef14eeb058279a986c04d3231a08ac7397f2ab5a6bd113adf6c07b40c9a152dc3a2b27edbf761d7be17e6c3906dc238"
        ;;
    *)
        echo "ERROR: No Linux package for $(uname -m)." >&2
        exit 2
        ;;
esac
TARGET_ID="linux-$ARCH"
ARCHIVE_BASE="when-apes-attack-linux-$ARCH"
GAME_BIN="when-apes-attack.$ARCH"
ARCHIVE_NAME="${ARCHIVE_BASE}.tar.gz"

GODOT_LINUX_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.${ARCH}.zip"

GODOT_TEMPLATES_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz"
GODOT_TEMPLATES_SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

OUT_DIR=""
GODOT_BIN="${GODOT_BIN:-$HOME/.local/godot-4.8/Godot_v${GODOT_VERSION}_linux.${ARCH}}"
TEMPLATES_DIR="${GODOT_TEMPLATES_DIR:-$HOME/.local/share/godot/export_templates/${GODOT_TEMPLATE_DIR_VERSION}}"
SEED="20000728"

while [ $# -gt 0 ]; do
    case "$1" in
        --out-dir)
            OUT_DIR="$2"
            shift 2
            ;;
        --out-dir=*)
            OUT_DIR="${1#--out-dir=}"
            shift
            ;;
        --godot-bin)
            GODOT_BIN="$2"
            shift 2
            ;;
        --godot-bin=*)
            GODOT_BIN="${1#--godot-bin=}"
            shift
            ;;
        --templates-dir)
            TEMPLATES_DIR="$2"
            shift 2
            ;;
        --templates-dir=*)
            TEMPLATES_DIR="${1#--templates-dir=}"
            shift
            ;;
        --seed)
            SEED="$2"
            shift 2
            ;;
        --seed=*)
            SEED="${1#--seed=}"
            shift
            ;;
        *)
            echo "ERROR: Unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

if [ -z "$OUT_DIR" ]; then
    OUT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/waa-packaged.XXXXXXXX")"
else
    mkdir -p "$OUT_DIR"
    if [ -L "$OUT_DIR" ] || [ ! -O "$OUT_DIR" ] || [ -n "$(find "$OUT_DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
        echo "Choose an empty output directory you own, without links or earlier receipts." >&2
        exit 2
    fi
fi
OUT_DIR="$(cd "$OUT_DIR" && pwd -P)"
echo "[REHEARSAL] Output: $OUT_DIR"

WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/waa-rehearsal-work.XXXXXX")"
ISO_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/waa-rehearsal-iso.XXXXXX")"
cleanup() {
    rm -rf "$WORK_TMP" "$ISO_ROOT"
}
trap cleanup EXIT

check_log_clean() {
    local log_file="$1"
    local label="$2"
    if grep -E "ERROR:|Parse Error:|Failed to load script|ObjectDB instances were leaked" "$log_file"; then
        echo "ERROR: Detected GDScript errors or ObjectDB leaks during $label ($log_file)" >&2
        exit 1
    fi
}

echo "[REHEARSAL] Ensuring official Godot ${GODOT_VERSION} Linux binary..."
if [ ! -x "$GODOT_BIN" ]; then
    GODOT_DIR="$(dirname "$GODOT_BIN")"
    mkdir -p "$GODOT_DIR"
    GODOT_ZIP="$WORK_TMP/Godot_v${GODOT_VERSION}_linux.${ARCH}.zip"
    curl --proto =https --proto-redir =https --retry 3 -fsSL -o "$GODOT_ZIP" "$GODOT_LINUX_URL"
    echo "${GODOT_LINUX_SHA512}  ${GODOT_ZIP}" | sha512sum -c -
    unzip -q -o "$GODOT_ZIP" -d "$GODOT_DIR"
    chmod +x "$GODOT_BIN"
fi
echo "$GODOT_BIN_SHA512  $GODOT_BIN" | sha512sum -c -
ENGINE_BANNER="$("$GODOT_BIN" --version | head -n 1 | tr -d '\r')"
echo "[REHEARSAL] Engine version: $ENGINE_BANNER"

echo "[REHEARSAL] Ensuring official Godot ${GODOT_VERSION} Linux export templates..."
if [ ! -f "$TEMPLATES_DIR/linux_release.$ARCH" ]; then
    mkdir -p "$TEMPLATES_DIR"
    TPZ_PATH="$WORK_TMP/Godot_v${GODOT_VERSION}_export_templates.tpz"
    curl --proto =https --proto-redir =https --retry 3 -fsSL -o "$TPZ_PATH" "$GODOT_TEMPLATES_URL"
    echo "${GODOT_TEMPLATES_SHA512}  ${TPZ_PATH}" | sha512sum -c -
    unzip -q -j -o "$TPZ_PATH" \
        "templates/linux_release.$ARCH" \
        "templates/linux_debug.$ARCH" \
        "templates/version.txt" \
        -d "$TEMPLATES_DIR"
    chmod +x "$TEMPLATES_DIR/linux_release.$ARCH" "$TEMPLATES_DIR/linux_debug.$ARCH"
fi

# Verify even a warm cache, then point Godot at exactly the checked templates.
echo "$TEMPLATE_SHA512  $TEMPLATES_DIR/linux_release.$ARCH" | sha512sum -c -
EXPORT_XDG_DATA_HOME="$WORK_TMP/export_xdg_data"
mkdir -p "$EXPORT_XDG_DATA_HOME/godot/export_templates"
ln -s "$(realpath "$TEMPLATES_DIR")" "$EXPORT_XDG_DATA_HOME/godot/export_templates/${GODOT_TEMPLATE_DIR_VERSION}"

echo "[REHEARSAL] Importing Godot project resources..."
env XDG_DATA_HOME="$EXPORT_XDG_DATA_HOME" \
    "$GODOT_BIN" --headless --audio-driver Dummy --path "$REPO_ROOT/game" --import \
    > "$OUT_DIR/import.log" 2>&1

STAGE_PARENT="$WORK_TMP/staging"
STAGE_DIR="$STAGE_PARENT/$ARCHIVE_BASE"
mkdir -p "$STAGE_DIR"

echo "[REHEARSAL] Exporting release candidate using preset '${PRESET_NAME}'..."
env XDG_DATA_HOME="$EXPORT_XDG_DATA_HOME" \
    "$GODOT_BIN" --headless --audio-driver Dummy --path "$REPO_ROOT/game" \
    --export-release "$PRESET_NAME" "$STAGE_DIR/$GAME_BIN" \
    > "$OUT_DIR/export.log" 2>&1
check_log_clean "$OUT_DIR/export.log" "export-release"

if [ ! -s "$STAGE_DIR/$GAME_BIN" ]; then
    echo "ERROR: Export did not produce non-empty $GAME_BIN" >&2
    exit 1
fi
if [ ! -s "$STAGE_DIR/when-apes-attack.pck" ]; then
    echo "ERROR: Export did not produce non-empty external when-apes-attack.pck" >&2
    exit 1
fi

echo "[REHEARSAL] Verifying PCK export reproducibility (#31)..."
PCK_CHECK_PATH="$WORK_TMP/repro_check.pck"
env XDG_DATA_HOME="$EXPORT_XDG_DATA_HOME" \
    "$GODOT_BIN" --headless --audio-driver Dummy --path "$REPO_ROOT/game" \
    --export-pack "$PRESET_NAME" "$PCK_CHECK_PATH" \
    > "$OUT_DIR/export_repro_check.log" 2>&1
check_log_clean "$OUT_DIR/export_repro_check.log" "export-pack reproducibility check"
PCK_HASH_1="$(sha256sum "$STAGE_DIR/when-apes-attack.pck" | awk '{print $1}')"
PCK_HASH_2="$(sha256sum "$PCK_CHECK_PATH" | awk '{print $1}')"
if [ "$PCK_HASH_1" != "$PCK_HASH_2" ]; then
    echo "ERROR: Non-deterministic PCK export! first=$PCK_HASH_1 second=$PCK_HASH_2" >&2
    exit 1
fi
PCK_REPRODUCIBLE="true"
echo "[REHEARSAL] PCK reproducible: $PCK_HASH_1"

chmod 0755 "$STAGE_DIR" "$STAGE_DIR/$GAME_BIN"
chmod 0644 "$STAGE_DIR/when-apes-attack.pck"

cp "$SCRIPT_DIR/packaged-linux-launcher.sh" "$STAGE_DIR/play-linux.sh"
if [ "$ARCH" != "x86_64" ]; then
    sed -i "s/x86_64/$ARCH/g" "$STAGE_DIR/play-linux.sh"
fi
chmod 0755 "$STAGE_DIR/play-linux.sh"

cat > "$STAGE_DIR/README-PACKAGED.txt" <<'EOF'
When Apes Attack 0.18.0 | Linux x86_64
===========================================================================

How to run:
  ./play-linux.sh

Required files in this directory:
  - play-linux.sh            Launcher script (checks data pack presence)
  - when-apes-attack.x86_64  Linux x86_64 Godot 4.8 release binary (glibc 2.34+)
  - when-apes-attack.pck     External game resource pack

Controls (Default):
  - P1 Keyboard + Mouse: WASD move, Space/W jump & jetpack, Shift wheelie dash,
    S brake/air-slam, Mouse or Arrow keys aim & shoot, 1-4 / Q / E weapons,
    P / Esc pause, F11 fullscreen.
  - Gamepad (P1 / P2 per-seat): Left stick/D-Pad move, A jump/jetpack,
    LB/LT wheelie dash, B brake, Right stick + RT aim & shoot, RB/Y/X weapons,
    Start pause.
  - P2 Shared Keyboard: I/J/K/L move & jump, U shoot, O wheelie dash.

Choose a game
  - Campaign and local co-op start a new run. Continue resumes solo or together.
    Stage Practice lets you replay any act without changing your checkpoint.
  - Arcade includes Special Delivery, The Last Tree Cup, Endless Horde,
    Canopy Rally and Field trials (Loading Bay, Truck chase, Last Post).
    Choose a road and drivers for a solo or split-screen race.
    Press Space or A to start. Drift with brake and use items with wheelie.
    Benchmark runs the time trial automatically and measures frame times.
  - Play Original opens the July 2000 game recreated in Godot. The archive
    executables stay out of this download. The original has its own rules.
EOF
if [ "$ARCH" != "x86_64" ]; then
    sed -i "s/x86_64/$ARCH/g" "$STAGE_DIR/README-PACKAGED.txt"
fi
chmod 0644 "$STAGE_DIR/README-PACKAGED.txt"

echo "[REHEARSAL] Verifying staged bundle excludes historical binaries..."
if find "$STAGE_DIR" -iname "Frodo.exe" -o -iname "*.exe" -o -iname "*.cpp" -o -path "*archive-2000*" | grep -q .; then
    echo "ERROR: Found prohibited historical binary or archive file in staging bundle!" >&2
    exit 1
fi

SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(git -C "$REPO_ROOT" log -1 --format=%ct 2>/dev/null || echo 1700000000)}"
if ! [[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]+$ ]]; then
    SOURCE_DATE_EPOCH="1700000000"
fi
ARCHIVE_PATH="$OUT_DIR/$ARCHIVE_NAME"
tar --sort=name --mtime="@${SOURCE_DATE_EPOCH}" --owner=0 --group=0 --numeric-owner \
    -C "$STAGE_PARENT" -cf - "$ARCHIVE_BASE" | gzip -n > "$ARCHIVE_PATH"

(
    cd "$OUT_DIR"
    sha256sum "$ARCHIVE_NAME" > SHA256SUMS
    sha256sum -c SHA256SUMS
)

ARCHIVE_SHA256="$(awk '{print $1}' "$OUT_DIR/SHA256SUMS")"
ARCHIVE_BYTES="$(wc -c < "$ARCHIVE_PATH" | tr -d ' ')"
PCK_SHA256="$(sha256sum "$STAGE_DIR/when-apes-attack.pck" | awk '{print $1}')"
BIN_SHA256="$(sha256sum "$STAGE_DIR/$GAME_BIN" | awk '{print $1}')"
ARCHIVE_LISTING="$OUT_DIR/archive_members.txt"
tar -tzf "$ARCHIVE_PATH" | sort > "$ARCHIVE_LISTING"

if grep -iE "frodo\.exe|archive-2000" "$ARCHIVE_LISTING"; then
    echo "ERROR: Candidate archive contains prohibited historical binary or archive-2000 entry!" >&2
    exit 1
fi

echo "[REHEARSAL] Unpacking candidate archive into fresh isolated environment..."
ISO_UNPACK="$ISO_ROOT/unpacked"
ISO_HOME="$ISO_ROOT/home"
ISO_DATA="$ISO_ROOT/xdg_data"
ISO_CFG="$ISO_ROOT/xdg_config"
ISO_CACHE="$ISO_ROOT/xdg_cache"
mkdir -p "$ISO_UNPACK" "$ISO_HOME" "$ISO_DATA" "$ISO_CFG" "$ISO_CACHE"

tar -xzf "$ARCHIVE_PATH" -C "$ISO_UNPACK"
BUNDLE_DIR="$ISO_UNPACK/$ARCHIVE_BASE"
ISO_SAVE_PATH="$ISO_DATA/when-apes-attack/rehearsal_save.cfg"

# Check 1: Negative launch / missing-PCK failure check
echo "[REHEARSAL] Running negative launch check (missing when-apes-attack.pck)..."
mv "$BUNDLE_DIR/when-apes-attack.pck" "$BUNDLE_DIR/when-apes-attack.pck.bak"
MISSING_PCK_LOG="$OUT_DIR/missing_pck.stderr.log"
set +e
(
    cd "$BUNDLE_DIR"
    env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
        ./play-linux.sh --headless --audio-driver Dummy -- --smoke-test \
        > "$OUT_DIR/missing_pck.stdout.log" 2> "$MISSING_PCK_LOG"
)
MISSING_PCK_EXIT=$?
set -e
mv "$BUNDLE_DIR/when-apes-attack.pck.bak" "$BUNDLE_DIR/when-apes-attack.pck"

if [ "$MISSING_PCK_EXIT" -eq 0 ]; then
    echo "ERROR: Expected non-zero exit when when-apes-attack.pck is missing!" >&2
    exit 1
fi
if ! grep -q "when-apes-attack.pck" "$MISSING_PCK_LOG"; then
    echo "ERROR: Missing-PCK diagnostic did not name when-apes-attack.pck!" >&2
    cat "$MISSING_PCK_LOG" >&2
    exit 1
fi
if ! grep -iq "re-extract" "$MISSING_PCK_LOG"; then
    echo "ERROR: Missing-PCK diagnostic did not provide actionable re-extract guidance!" >&2
    cat "$MISSING_PCK_LOG" >&2
    exit 1
fi
echo "[REHEARSAL] Missing-PCK negative launch check passed (exit=$MISSING_PCK_EXIT)."

# Check 2: Packaged boot smoke check
echo "[REHEARSAL] Running packaged smoke check from unpacked archive..."
(
    cd "$BUNDLE_DIR"
    timeout 90s env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
        ./play-linux.sh --headless --audio-driver Dummy -- --smoke-test \
        2>&1 | tee "$OUT_DIR/smoke.log"
)
grep -q "\[SMOKE\] ALL SYSTEMS GREEN!" "$OUT_DIR/smoke.log"
check_log_clean "$OUT_DIR/smoke.log" "packaged smoke check"

# Check 3: Packaged Process 1 (Title -> Act 1 -> Hover/Wheelie -> Locked Gate Negative Twin -> Shop -> Act 2 Save -> Museum Isolation)
echo "[REHEARSAL] Running packaged Process 1 (--verify-chapter)..."
mkdir -p "$OUT_DIR/chapter"
(
    cd "$BUNDLE_DIR"
    timeout 120s env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
        ./play-linux.sh --headless --audio-driver Dummy -- \
        --verify-chapter --seed="$SEED" \
        --receipt-dir="$OUT_DIR/chapter" \
        --save-path="$ISO_SAVE_PATH" \
        2>&1 | tee "$OUT_DIR/chapter_verify.log"
)
grep -q "\[CHAPTER-VERIFY\] ALL CHECKS PASSED" "$OUT_DIR/chapter_verify.log"
check_log_clean "$OUT_DIR/chapter_verify.log" "packaged chapter verifier"
for f in chapter_receipt.json chapter_receipt.md chapter_replay.json; do
    test -f "$OUT_DIR/chapter/$f" || { echo "ERROR: Missing packaged chapter receipt: $f" >&2; exit 1; }
done
test -s "$ISO_SAVE_PATH" || { echo "ERROR: Packaged Process 1 did not persist save file at $ISO_SAVE_PATH" >&2; exit 1; }

# Check 4: Packaged Process 2 (Fresh process launch -> Title reflects Act 2 unlock + Act 1 clear -> Museum negative isolation -> Continue to Act 2)
echo "[REHEARSAL] Running packaged Process 2 (--verify-reopen)..."
(
    cd "$BUNDLE_DIR"
    timeout 90s env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
        ./play-linux.sh --headless --audio-driver Dummy -- \
        --verify-reopen \
        --save-path="$ISO_SAVE_PATH" \
        --reopen-out="$OUT_DIR/reopen_receipt.json" \
        2>&1 | tee "$OUT_DIR/reopen_verify.log"
)
grep -q "\[REOPEN-VERIFY\] ALL CHECKS PASSED" "$OUT_DIR/reopen_verify.log"
check_log_clean "$OUT_DIR/reopen_verify.log" "packaged reopen verifier"
test -f "$OUT_DIR/reopen_receipt.json" || { echo "ERROR: Missing packaged reopen_receipt.json" >&2; exit 1; }

# Check 5: Packaged Co-Op Ownership & Pause Oracle (synthetic non-0/1 pad IDs)
echo "[REHEARSAL] Running packaged Co-Op ownership & pause oracle (--verify-coop)..."
(
    cd "$BUNDLE_DIR"
    timeout 90s env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
        ./play-linux.sh --headless --audio-driver Dummy -- \
        --verify-coop \
        --receipt-out="$OUT_DIR/coop_receipt.json" \
        2>&1 | tee "$OUT_DIR/coop_verify.log"
)
grep -q "\[COOP-VERIFY\] ALL CHECKS PASSED" "$OUT_DIR/coop_verify.log"
check_log_clean "$OUT_DIR/coop_verify.log" "packaged co-op verifier"
test -f "$OUT_DIR/coop_receipt.json" || { echo "ERROR: Missing packaged coop_receipt.json" >&2; exit 1; }

for mode in delivery cup reentry; do
    (
        cd "$BUNDLE_DIR"
        timeout 90s env HOME="$ISO_HOME" XDG_DATA_HOME="$ISO_DATA" XDG_CONFIG_HOME="$ISO_CFG" XDG_CACHE_HOME="$ISO_CACHE" \
            ./play-linux.sh --headless --audio-driver Dummy --fixed-fps 60 -- \
            "--verify-$mode" "--receipt-out=$OUT_DIR/${mode}_receipt.json" \
            "--save-path=$ISO_HOME/$mode.cfg" 2>&1 | tee "$OUT_DIR/${mode}_verify.log"
    )
    grep -Fq "[${mode^^}-VERIFY] ALL CHECKS PASSED" "$OUT_DIR/${mode}_verify.log"
    check_log_clean "$OUT_DIR/${mode}_verify.log" "packaged $mode verifier"
    test -s "$OUT_DIR/${mode}_receipt.json"
done

# Emit unified rehearsal_receipt.json and rehearsal_receipt.md
python3 - "$OUT_DIR" "$ARCHIVE_NAME" "$ARCHIVE_SHA256" "$ARCHIVE_BYTES" "$PCK_SHA256" "$BIN_SHA256" \
    "$PRESET_NAME" "$GODOT_VERSION" "$ENGINE_BANNER" "$TARGET_ID" "$SEED" "$MISSING_PCK_EXIT" \
    "$SOURCE_DATE_EPOCH" "$PCK_REPRODUCIBLE" <<'PYEOF'
import json
import os
import sys
from datetime import datetime, timezone

(
    out_dir,
    archive_name,
    archive_sha256,
    archive_bytes,
    pck_sha256,
    bin_sha256,
    preset_name,
    engine_version,
    engine_banner,
    target_id,
    seed_str,
    missing_pck_exit,
    source_date_epoch,
    pck_reproducible,
) = sys.argv[1:15]

with open(os.path.join(out_dir, "chapter", "chapter_receipt.json"), "r", encoding="utf-8") as fh:
    chapter_receipt = json.load(fh)
with open(os.path.join(out_dir, "reopen_receipt.json"), "r", encoding="utf-8") as fh:
    reopen_receipt = json.load(fh)
with open(os.path.join(out_dir, "coop_receipt.json"), "r", encoding="utf-8") as fh:
    coop_receipt = json.load(fh)
with open(os.path.join(out_dir, "missing_pck.stderr.log"), "r", encoding="utf-8") as fh:
    missing_pck_stderr = fh.read().strip()
with open(os.path.join(out_dir, "SHA256SUMS"), "r", encoding="utf-8") as fh:
    sha256sums_line = fh.read().strip()
with open(os.path.join(out_dir, "archive_members.txt"), "r", encoding="utf-8") as fh:
    archive_members = [line.strip() for line in fh if line.strip()]

historical_binary_absent = not any(
    ("frodo.exe" in m.lower() or "archive-2000" in m.lower()) for m in archive_members
)

arcade = {}
for name in ("delivery", "cup", "reentry"):
    with open(os.path.join(out_dir, f"{name}_receipt.json"), encoding="utf-8") as fh:
        run = json.load(fh)
    if run["passed"] is not True or not 0 < run["checks_passed"] == run["checks_total"]:
        raise RuntimeError(f"Invalid arcade receipt for {name}")
    arcade[name] = run["checks_passed"]

all_passed = bool(
    chapter_receipt.get("passed")
    and reopen_receipt.get("passed")
    and coop_receipt.get("passed")
    and int(missing_pck_exit) != 0
    and historical_binary_absent
)

receipt = {
    "issue": 7,
    "suite": "packaged_linux_first_chapter_rehearsal",
    "passed": all_passed,
    "arcade_checks_passed": arcade,
    "timestamp_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "candidate": {
        "archive_filename": archive_name,
        "archive_bytes": int(archive_bytes),
        "archive_sha256": archive_sha256,
        "sha256sums": sha256sums_line,
        "export_preset": preset_name,
        "engine_version": engine_version,
        "engine_banner": engine_banner,
        "target": target_id,
        "external_pck": "when-apes-attack.pck",
        "external_pck_sha256": pck_sha256,
        "pck_reproducible": pck_reproducible == "true",
        "source_date_epoch": int(source_date_epoch),
        "executable_sha256": bin_sha256,
        "members": archive_members,
        "historical_binary_absent": historical_binary_absent,
    },
    "assumptions": {
        "seed": int(seed_str),
        "display_and_audio": "Headless Linux (--headless --audio-driver Dummy) from freshly unpacked archive in isolated HOME/XDG directories outside the git checkout.",
        "keyboard_assumptions": "Standard US QWERTY layout (WASD move, Space jump/hover, Shift wheelie dash, Arrow keys aim/fire, Enter/Esc UI navigation) injected through Godot InputEventKey pipeline.",
        "controller_assumptions": "Packaged co-op ownership/pause oracle uses synthetic non-0/1 Godot joypad device IDs (P1=4, P2=7, wrong=9, replacement=11); physical gamepad hardware was NOT run here.",
    },
    "evidence_classes": {
        "repo_fixture": "separate_ci_job (validate-game exercises repo checkout directly)",
        "packaged_synthetic_input": "passed" if all_passed else "failed",
        "real_controller": "not_run",
        "human_fun_verdict": "not_run",
        "historical_provenance_gate": "separate_gate (archive-2000 binaries excluded from candidate; bundled asset provenance tracked separately)",
        "publish_status": "not_published (local/CI artifact only; itch.io upload remains a separate explicitly approved, credential-scoped step)",
    },
    "missing_pck_launch_failure": {
        "passed": int(missing_pck_exit) != 0 and ("when-apes-attack.pck" in missing_pck_stderr),
        "exit_code": int(missing_pck_exit),
        "stderr": missing_pck_stderr,
    },
    "negative_twin": chapter_receipt.get("negative_twin", {}),
    "chapter_process_1": {
        "passed": bool(chapter_receipt.get("passed")),
        "checks_passed": chapter_receipt.get("checks_passed", 0),
        "checks_total": chapter_receipt.get("checks_total", 0),
        "progression": chapter_receipt.get("chapter_progression", {}),
        "museum_isolation": chapter_receipt.get("museum_isolation", {}),
    },
    "reopen_process_2": {
        "passed": bool(reopen_receipt.get("passed")),
        "checks_passed": reopen_receipt.get("checks_passed", 0),
        "checks_total": reopen_receipt.get("checks_total", 0),
        "persisted_campaign": reopen_receipt.get("persisted_campaign", {}),
        "title_ui": reopen_receipt.get("title_ui", {}),
        "museum_reopen_isolation": reopen_receipt.get("museum_reopen_isolation", {}),
        "continue_campaign": reopen_receipt.get("continue_campaign", {}),
        "save_recovery": reopen_receipt.get("save_recovery", {}),
    },
    "coop_packaged_synthetic": {
        "passed": bool(coop_receipt.get("passed")),
        "checks_passed": coop_receipt.get("checks_passed", 0),
        "checks_total": coop_receipt.get("checks_total", 0),
    },
}

json_path = os.path.join(out_dir, "rehearsal_receipt.json")
with open(json_path, "w", encoding="utf-8") as fh:
    json.dump(receipt, fh, indent=2)
    fh.write("\n")

md_lines = [
    "# Issue #7 - Packaged Linux First-Chapter Rehearsal Receipt",
    "",
    f"- **Verdict:** {'PASS' if all_passed else 'FAIL'}",
    f"- **Timestamp (UTC):** `{receipt['timestamp_utc']}`",
    f"- **Candidate Archive:** `{archive_name}` ({archive_bytes} bytes)",
    f"- **Archive SHA-256:** `{archive_sha256}`",
    f"- **SHA256SUMS:** `{sha256sums_line}`",
    f"- **Export Preset:** `{preset_name}` (`{target_id}`, external PCK `when-apes-attack.pck`)",
    f"- **Engine Version:** `{engine_version}` (`{engine_banner}`)",
    f"- **PCK Reproducible (double-export match):** `{receipt['candidate']['pck_reproducible']}`",
    f"- **SOURCE_DATE_EPOCH:** `{receipt['candidate']['source_date_epoch']}`",
    f"- **Historical Binary Absent (`Frodo.exe` / `archive-2000`):** `{historical_binary_absent}`",
    "",
    "## Evidence Classes (Distinct Gates)",
    f"- **repo_fixture:** `{receipt['evidence_classes']['repo_fixture']}`",
    f"- **packaged_synthetic_input:** `{receipt['evidence_classes']['packaged_synthetic_input']}`",
    f"- **real_controller:** `{receipt['evidence_classes']['real_controller']}`",
    f"- **human_fun_verdict:** `{receipt['evidence_classes']['human_fun_verdict']}`",
    f"- **historical_provenance_gate:** `{receipt['evidence_classes']['historical_provenance_gate']}`",
    f"- **publish_status:** `{receipt['evidence_classes']['publish_status']}`",
    "",
    "## Controller and Keyboard Assumptions",
    f"- **Runtime:** {receipt['assumptions']['display_and_audio']}",
    f"- **Keyboard:** {receipt['assumptions']['keyboard_assumptions']}",
    f"- **Controller:** {receipt['assumptions']['controller_assumptions']}",
    "",
    "## Missing-PCK Launch Failure Proof",
    f"- **Exit Code:** `{missing_pck_exit}` (expected non-zero)",
    f"- **Captured Stderr:** `{missing_pck_stderr}`",
    "",
    "## Packaged Verification Ledger",
    f"- **Process 1 (Title -> Act 1 -> Hover/Wheelie -> Locked Gate -> Shop -> Act 2 Save -> Museum Isolation):** {'PASS' if receipt['chapter_process_1']['passed'] else 'FAIL'} ({receipt['chapter_process_1']['checks_passed']}/{receipt['chapter_process_1']['checks_total']})",
    f"- **Negative Twin (Locked Exit Gate):** `reached_x={receipt['negative_twin'].get('reached_x')}`, `stage_kills={receipt['negative_twin'].get('stage_kills')}`, `locked_gate_blocks={receipt['negative_twin'].get('locked_gate_blocks')}`, `stage_cleared={receipt['negative_twin'].get('stage_cleared')}`",
    f"- **Process 2 (Fresh Reopen -> Title Unlocks -> Museum Isolation -> Continue Act 2 -> Save Recovery):** {'PASS' if receipt['reopen_process_2']['passed'] else 'FAIL'} ({receipt['reopen_process_2']['checks_passed']}/{receipt['reopen_process_2']['checks_total']})",
    f"- **Museum Save Isolation (Process 1 / Process 2):** `p1_file_identical={receipt['chapter_process_1']['museum_isolation'].get('checkpoint_file_identical')}`, `p2_file_identical={receipt['reopen_process_2']['museum_reopen_isolation'].get('save_file_identical')}`",
    f"- **Packaged Co-Op Ownership & Pause Oracle (Synthetic Pads):** {'PASS' if receipt['coop_packaged_synthetic']['passed'] else 'FAIL'} ({receipt['coop_packaged_synthetic']['checks_passed']}/{receipt['coop_packaged_synthetic']['checks_total']})",
    "",
]

md_path = os.path.join(out_dir, "rehearsal_receipt.md")
with open(md_path, "w", encoding="utf-8") as fh:
    fh.write("\n".join(md_lines))

print(f"[REHEARSAL] Wrote {json_path} and {md_path}")
if not all_passed:
    sys.exit(1)
PYEOF

echo "[REHEARSAL] ALL PACKAGED FIRST-CHAPTER REHEARSAL CHECKS PASSED!"
