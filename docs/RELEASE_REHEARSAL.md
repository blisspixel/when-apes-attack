# Desktop release rehearsal

The [Linux](https://github.com/blisspixel/when-apes-attack/issues/7), [Windows and macOS](https://github.com/blisspixel/when-apes-attack/issues/8) rehearsals exercise the exported game from a fresh unpack outside the checkout. The CI workflow has read-only repository access. Tags trigger verification and staging only. Publishing a release, attaching assets and uploading to a store remain separate decisions.

## Download and play a candidate

In GitHub Actions, choose a successful **CI** run for the intended commit and download **desktop-candidates**. Extract the outer artifact to get five archives (four desktop plus the single-threaded Web bundle) and `SHA256SUMS`. Verify your archive before opening it. Stop if a checksum differs or if you cannot establish where the file came from.

| System and preset | Archive | Start after extracting the complete archive |
| --- | --- | --- |
| Windows x86_64, `Windows Desktop` | `when-apes-attack-windows-x86_64.zip` | Run `play-windows.bat` in the extracted folder. Keep the EXE and PCK together. |
| Intel or Apple silicon, `macOS` | `when-apes-attack-macos-universal.zip` | Open `When Apes Attack.app`. The terminal launcher is `play-macos.command`. |
| Linux x86_64, `Linux Desktop` | `when-apes-attack-linux-x86_64.tar.gz` | Run `./play-linux.sh` in the extracted directory. |
| Linux ARM64, `Linux ARM64 Desktop` | `when-apes-attack-linux-arm64.tar.gz` | Run `./play-linux.sh` in the extracted folder. |
| Web (single-threaded), `Web` | `when-apes-attack-web.zip` | Serve the extracted folder over HTTP (for example `python3 -m http.server 8000 --bind 127.0.0.1`) and open `http://127.0.0.1:8000/`. Supports `?trial=switch_belt`, `open_belt`, `loading_bay`, `handoff`, `power_steal`, `tree_cup_spring`, `tree_cup_plain`, `truck_chase`, `last_post` or `original`. |

**Windows PowerShell** checks the ZIP against the matching entry in the manifest.

```powershell
$zip = 'when-apes-attack-windows-x86_64.zip'
$hash = (Get-FileHash -Algorithm SHA256 $zip).Hash
if ((Get-Content SHA256SUMS) -notcontains "$hash  $zip") { throw 'Checksum mismatch' }
Expand-Archive $zip -DestinationPath .
```

**macOS** uses `shasum -a 256 -c SHA256SUMS` followed by `ditto -x -k when-apes-attack-macos-universal.zip .` after all checks pass. **Linux** uses `sha256sum -c SHA256SUMS` followed by `tar -xzf` with the name of your archive after all checks pass.

Windows builds are unsigned and [SmartScreen may warn](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation). macOS builds have an ad hoc signature without Developer ID or notarization. [Gatekeeper can block downloaded apps](https://support.apple.com/en-us/102445). Leave system protections enabled. A checksum confirms the archive matches its manifest and cannot establish the publisher's identity.

## Verify publisher provenance and reproducibility

The `desktop-candidates` job keeps repository contents read-only and adds `id-token: write` and `attestations: write` solely to sign Sigstore build provenance with `actions/attest@v4`. Published GitHub Releases are immutable. Verify any downloaded file with GitHub CLI:

```sh
gh attestation verify when-apes-attack-linux-x86_64.tar.gz -R blisspixel/when-apes-attack
gh release verify v0.19.0 -R blisspixel/when-apes-attack
gh release verify-asset v0.19.0 when-apes-attack-linux-x86_64.tar.gz -R blisspixel/when-apes-attack
```

GitHub mints immutable release attestations asynchronously a few seconds after a release is published; wait briefly before running `gh release verify` and `gh release verify-asset`.

- **Linux x86_64, Linux ARM64, Windows x86_64, and Web:** `game/scenes/main.tscn` stores `unique_id=1`, `rehearse_packaged_linux.sh` double-exports the PCK and fails on mismatch, and archive builders normalize permissions, ownership, ordering, and `SOURCE_DATE_EPOCH` timestamps (`gzip -n` / deterministic `ZipInfo`). Rebuilding the same tagged commit with the same Godot 4.8 binary and export templates reproduces identical archive bytes.
- **macOS universal:** Attested by `actions/attest@v4`; ad hoc `codesign` signatures may differ across rebuilds.
- **GitHub Pages (optional, not enabled in CI):** `ci.yml` keeps `contents: read` without `pages: write`, leaving public web hosting as a separate owner decision.

## Native Windows and macOS rehearsals

Run from the repository root on the target OS with Python 3.11 or newer and curl. On macOS install the Command Line Tools for `lipo`. Choose an empty output directory each time. The optional download cache avoids refetching the large templates.

```powershell
python scripts/rehearse_packaged_desktop.py --cache-dir "$env:TEMP/waa-downloads" --out-dir builds/windows-rehearsal
```

```bash
python3 scripts/rehearse_packaged_desktop.py --cache-dir "$HOME/Library/Caches/waa-downloads" --out-dir builds/macos-rehearsal
```

The script verifies the editor and template archives against pinned [Godot 4.8 SHA-512 values](https://github.com/godotengine/godot/releases/download/4.8-stable/SHA512-SUMS.txt), including cache hits. It imports a temporary copy of the game, exports a release, packages the launcher and game, then compares the unpacked executable and data pack with the originals. On macOS it verifies both `arm64` and `x86_64` slices in the [universal app](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html).

The launchers check for missing data before a native dialog can block a headless run. Removing the PCK must produce exit code 2, the pack name and instructions to re-extract. After restoring the PCK the script runs the smoke test, chapter, reopen, co-op, delivery, Cup and road verifiers (the existing `reentry` command covers the trial and the split-screen race). Only chapter and reopen share a save. The output directory contains the ZIP, `SHA256SUMS`, logs, chapter replay and JSON receipts. Check `rehearsal_receipt.json` for the final result.

The `native-desktop` jobs run on `windows-latest` and `macos-15` for tags, manual dispatch, and changes to `game/`, `scripts/` or the CI workflow on main and pull requests targeting main. The Linux jobs also run on unrelated changes. Each platform keeps its own `packaged-<platform>-rehearsal` artifact. The final job checks all four manifests and the combined manifest before uploading `desktop-candidates` to Actions.

## Source toolchain on main

[Godot 4.8 stable](https://github.com/godotengine/godot/releases/tag/4.8-stable) and matching templates build the 0.11.0 candidates. The separate loopback lab under `scripts/` stays out of all exports. The v0.6.0 downloads have their own embedded runtime. The [migration guide](https://docs.godotengine.org/en/4.8/tutorials/migrating/upgrading_to_godot_4.8.html) covers the new built-in fullscreen binding. This project disables it so the existing handler owns both F11 and Alt+Enter and updates the label. Check one state change per press with Settings open, in a race and after a pause. Test the export as well as the editor on each OS.

The macOS editor download follows the host CPU. Both editor digests are pinned and the exported app still needs both architectures. Linux verifies the extracted editor and release template on a warm cache too. The official Linux binaries reference GLIBC_2.34. On older distributions the launcher gives a compatibility message. Do not replace the system C library to run a game.

## Linux rehearsal and shared gameplay checks

Running `scripts/rehearse_packaged_linux.sh` executes the full qualification pipeline:

1. **Checksum-Verified Export and Packaging:** Exports `Linux Desktop` release artifacts, bundles `play-linux.sh` and `README-PACKAGED.txt`, verifies zero historical `Frodo.exe` or `archive-2000/` files are bundled, builds `when-apes-attack-linux-x86_64.tar.gz`, and writes + verifies `SHA256SUMS`.
2. **Fresh Isolated Unpack:** Extracts `when-apes-attack-linux-x86_64.tar.gz` into a new temporary directory outside the repository, with empty `HOME`, `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, and `XDG_CACHE_HOME`.
3. **Missing-File Launch Failure Check:** Temporarily moves `when-apes-attack.pck` aside and runs `./play-linux.sh --headless --audio-driver Dummy -- --smoke-test`. Verifies exit code `2` and an actionable `stderr` message naming `when-apes-attack.pck` and instructing the user to re-extract the complete archive, then restores the `.pck`.
4. **Packaged Smoke Probe:** Runs `./play-linux.sh --headless --audio-driver Dummy -- --smoke-test` from the unpacked bundle.
5. **Packaged Process 1 (`--verify-chapter`):** Drives the unpacked bundle from Title through the Negative Twin (locked Act 1 exit gate blocks early skip), Act 1 Hover/Wheelie teaching encounter, Act 1 objective + Palm-Cannon Silverback mid-boss, unlocked Exit Gate -> Bananalator Scrap Shop -> Act 2 save checkpoint, an isolated July 2000 Museum visit and a round trip through Act 1 practice with the checkpoint intact.
6. **Packaged Process 2 (`--verify-reopen`):** Launches a completely separate fresh process of the unpacked bundle against the persisted save file written by Process 1. Verifies:
   - Continue shows Act 2 and the saved score. Stage Practice shows the Act 1 clear and Act 2 checkpoint.
   - Fresh negative Museum check: opening and playing July 2000 Museum Mode in the reopened process leaves the campaign save byte-for-byte identical (SHA-256 verified).
   - Activating `ContinueCampaignBtn` via ordinary UI input loads Act 2 directly with preserved checkpoint score, kills, upgrades, and the Shotgun crate.
   - Missing, corrupt-syntax, and malformed-value save files recover cleanly to safe defaults with zero script errors.
7. **Packaged Co-Op Ownership & Pause Oracle (`--verify-coop`):** Runs the per-seat controller ownership, wrong-seat isolation, either-seat pause, and disconnect/reassign verifier from the unpacked bundle using synthetic non-0/1 device IDs.
8. **Unified Receipts:** Writes `rehearsal_receipt.json` and `rehearsal_receipt.md` containing the archive filename, size, SHA-256, `SHA256SUMS`, preset, engine version, target, keyboard/controller assumptions, negative twin result, missing-PCK failure output, Museum isolation proofs, and explicit evidence classes.

---

## Evidence classes

Automated rehearsal receipts explicitly separate evidence classes so no signal is overstated:

| Evidence Class | Meaning | Status in CI Rehearsal |
| :--- | :--- | :--- |
| `repo_fixture` | Verification suites executed directly against the repository checkout. | See `validate-game` |
| `packaged_synthetic_input` | Verification from a fresh unpack with synthetic keyboard and joypad events and isolated saves. | See the target platform's receipt |
| `real_controller` | Manual playtest using physical Xbox / PlayStation / Steam Deck / DualSense controllers on target desktop hardware. | `not_run` (tracked separately) |
| `human_fun_verdict` | Subjective human playtest evaluation of feel, pacing, audio, and readability. | `not_run` (never replaced by automation) |
| `historical_provenance_gate` | Legal/provenance verification of historical July 2000 binaries (`archive-2000/Frodo.exe`) and bundled assets. | `separate_gate` (`Frodo.exe` excluded from candidate) |
| `publish_status` | Public store listing, credentials, and upload (such as itch.io). | `not_published` (local/CI artifact only) |

---

## Arcade and source automation

Each desktop job also runs `--verify-delivery`, `--verify-cup` and `--verify-reentry` from the unpacked archive. Inspect `delivery_receipt.json`, `cup_receipt.json` and `reentry_receipt.json`. Source CI runs [the playthrough harness](PLAYTESTING.md) with temporary profiles. It rejects a missing scratch save for direct chapter and reopen calls.

## Historical binary and asset provenance

- The repository retains untouched July 2000 DigiPen camp materials under `archive-2000/` for historical preservation.
- The export presets exclude historical files. Packaging rejects `archive-2000/` entries and executables such as `Frodo.exe`. Windows includes only the exported game EXE.
- The in-game **Play Original** mode runs natively in Godot and is verified across both Process 1 (`--verify-chapter`) and reopened Process 2 (`--verify-reopen`) to never mutate 2026+ campaign saves.
- Provenance review for bundled art/audio assets and any future historical archive distribution remains an independent pre-release gate.

---

## Local Linux reproduction

On Linux or WSL2. The script packages for the machine it runs on, `x86_64` or `arm64`:

```bash
bash scripts/rehearse_packaged_linux.sh --out-dir /tmp/packaged-rehearsal
```

Choose a fresh directory. Without `--out-dir`, the script creates one and prints its name. The example writes these files under `/tmp/packaged-rehearsal/`.
- `when-apes-attack-linux-x86_64.tar.gz` or `when-apes-attack-linux-arm64.tar.gz`
- `SHA256SUMS`
- `rehearsal_receipt.json`
- `rehearsal_receipt.md`

The `packaged-rehearsal` job runs this script and uploads `/tmp/packaged-rehearsal` as the Actions artifact `packaged-linux-rehearsal`.

## Local single-threaded Web export rehearsal

```bash
python3 scripts/rehearse_web.py --out-dir /tmp/web-rehearsal
```

The script verifies the Godot 4.8 binary and `web_nothreads_release.zip` template against pinned SHA-512 digests, exports the `Web` preset from a disposable copy, rejects prohibited historical files, injects the strictly allowlisted `?trial=` deep-link helper into `index.html`, builds a deterministic `when-apes-attack-web.zip` with `SHA256SUMS`, serves it on `127.0.0.1`, and boots it in headless Chromium (failing on any exception, `SCRIPT ERROR:`, `Parse Error:`, `cannot be sampled` audio warning, or missing asset HTTP error).
