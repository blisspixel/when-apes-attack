# Packaged First-Chapter Release Rehearsal (Issue #7)

This document defines the reproducible desktop packaging and isolated rehearsal workflow for **When Apes Attack (2026+ Edition)** before any public store upload (such as itch.io).

The goal is to qualify an actual exported candidate archive from a clean unpack outside the git checkout, rather than relying only on repo-checkout test fixtures.

---

## 1. Claimed Target and Export Configuration

- **Target:** Linux Desktop (`linux-x86_64`)
- **Engine Version:** Official Godot `4.7.2-stable` (`Godot_v4.7.2-stable_linux.x86_64.zip`) + official export templates (`Godot_v4.7.2-stable_export_templates.tpz`), both verified against official SHA-512 checksums from `godotengine/godot` `4.7.2-stable/SHA512-SUMS.txt`.
- **No External Images or Delivery Tools:** Reuses the existing GitHub Actions `ubuntu-latest` runner and official Godot binaries directly. No third-party `godot-ci` Docker image, no itch.io Butler, no store tokens, and no uploads are run by this workflow.
- **Export Preset:** `Linux Desktop` in `game/export_presets.cfg`, configured with `binary_format/embed_pck=false` so the release exports an executable (`when-apes-attack.x86_64`) alongside an external resource pack (`when-apes-attack.pck`).
- **Packaged Archive Layout (`when-apes-attack-linux-x86_64.tar.gz`):**
  - `when-apes-attack-linux-x86_64/play-linux.sh` (from `scripts/packaged-linux-launcher.sh`)
  - `when-apes-attack-linux-x86_64/when-apes-attack.x86_64`
  - `when-apes-attack-linux-x86_64/when-apes-attack.pck`
  - `when-apes-attack-linux-x86_64/README-PACKAGED.txt`

---

## 2. What the Rehearsal Proves

Running `scripts/rehearse_packaged_linux.sh` executes the full qualification pipeline:

1. **Checksum-Verified Export and Packaging:** Exports `Linux Desktop` release artifacts, bundles `play-linux.sh` and `README-PACKAGED.txt`, verifies zero historical `Frodo.exe` or `archive-2000/` files are bundled, builds `when-apes-attack-linux-x86_64.tar.gz`, and writes + verifies `SHA256SUMS`.
2. **Fresh Isolated Unpack:** Extracts `when-apes-attack-linux-x86_64.tar.gz` into a new temporary directory outside the repository, with empty `HOME`, `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, and `XDG_CACHE_HOME`.
3. **Missing-File Launch Failure Check:** Temporarily moves `when-apes-attack.pck` aside and runs `./play-linux.sh --headless --audio-driver Dummy -- --smoke-test`. Verifies exit code `2` and an actionable `stderr` message naming `when-apes-attack.pck` and instructing the user to re-extract the complete archive, then restores the `.pck`.
4. **Packaged Smoke Probe:** Runs `./play-linux.sh --headless --audio-driver Dummy -- --smoke-test` from the unpacked bundle.
5. **Packaged Process 1 (`--verify-chapter`):** Drives the unpacked bundle from Title through the Negative Twin (locked Act 1 exit gate blocks early skip), Act 1 Hover/Wheelie teaching encounter, Act 1 objective + Palm-Cannon Silverback mid-boss, unlocked Exit Gate -> Bananalator Scrap Shop -> Act 2 save checkpoint, and isolated July 2000 Museum entry/return.
6. **Packaged Process 2 (`--verify-reopen`):** Launches a completely separate fresh process of the unpacked bundle against the persisted save file written by Process 1. Verifies:
   - Title screen (`HighScoreLabel`, `CampaignProgressLabel`, `ContinueCampaignBtn`) and Stage Select reflect Act 2 unlocked, Act 1 cleared, and persisted score.
   - Fresh negative Museum check: opening and playing July 2000 Museum Mode in the reopened process leaves the campaign save byte-for-byte identical (SHA-256 verified).
   - Activating `ContinueCampaignBtn` via ordinary UI input loads Act 2 directly with preserved checkpoint score, kills, upgrades, and the Shotgun crate.
   - Missing, corrupt-syntax, and malformed-value save files recover cleanly to safe defaults with zero script errors.
7. **Packaged Co-Op Ownership & Pause Oracle (`--verify-coop`):** Runs the per-seat controller ownership, wrong-seat isolation, either-seat pause, and disconnect/reassign verifier from the unpacked bundle using synthetic non-0/1 device IDs.
8. **Unified Receipts:** Writes `rehearsal_receipt.json` and `rehearsal_receipt.md` containing the archive filename, size, SHA-256, `SHA256SUMS`, preset, engine version, target, keyboard/controller assumptions, negative twin result, missing-PCK failure output, Museum isolation proofs, and explicit evidence classes.

---

## 3. Evidence Classes (Kept Strictly Separate)

Automated rehearsal receipts explicitly separate evidence classes so no signal is overstated:

| Evidence Class | Meaning | Status in CI Rehearsal |
| :--- | :--- | :--- |
| `repo_fixture` | Verification suites executed directly against the repository checkout (`validate-game` CI job). | Passed in `validate-game` |
| `packaged_synthetic_input` | Verification suites executed from a freshly unpacked `when-apes-attack-linux-x86_64.tar.gz` in isolated `HOME`/`XDG` directories using synthetic keyboard/joypad `InputEvent` injection. | Passed in `packaged-rehearsal` |
| `real_controller` | Manual playtest using physical Xbox / PlayStation / Steam Deck / DualSense controllers on target desktop hardware. | `not_run` (tracked separately) |
| `human_fun_verdict` | Subjective human playtest evaluation of feel, pacing, audio, and readability. | `not_run` (never replaced by automation) |
| `historical_provenance_gate` | Legal/provenance verification of historical July 2000 binaries (`archive-2000/Frodo.exe`) and bundled assets. | `separate_gate` (`Frodo.exe` excluded from candidate) |
| `publish_status` | Public store listing, credentials, and upload (such as itch.io). | `not_published` (local/CI artifact only) |

---

## 4. Historical Binary and Asset Provenance Gate

- The repository retains untouched July 2000 DigiPen camp materials under `archive-2000/` for historical preservation.
- The desktop export preset (`game/export_presets.cfg`) and staging script (`scripts/rehearse_packaged_linux.sh`) explicitly exclude `archive-2000/` and assert that `Frodo.exe` is absent from both the staging directory and the packaged `.tar.gz` listing.
- The in-game **2000 OG Museum Mode** runs natively in Godot and is verified across both Process 1 (`--verify-chapter`) and reopened Process 2 (`--verify-reopen`) to never mutate 2026+ campaign saves.
- Provenance review for bundled art/audio assets and any future historical archive distribution remains an independent pre-release gate.

---

## 5. Local Reproduction

On Linux or WSL2 (`x86_64`):

```bash
bash scripts/rehearse_packaged_linux.sh --out-dir /tmp/packaged-rehearsal
```

Inspect the generated outputs in `/tmp/packaged-rehearsal/`:
- `when-apes-attack-linux-x86_64.tar.gz`
- `SHA256SUMS`
- `rehearsal_receipt.json`
- `rehearsal_receipt.md`

On CI, the `packaged-rehearsal` job runs this exact script and uploads `/tmp/packaged-rehearsal` as the private workflow artifact `packaged-linux-rehearsal`. Publishing to itch.io or any external storefront remains a separate, explicitly approved, credential-scoped step.
