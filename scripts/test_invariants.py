"""Repository-wide structural, asset, kinematic reachability, and security invariants."""

import hashlib
import math
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME_DIR = ROOT / "game"

RES_LITERAL_RE = re.compile(r'"(res://[^"]+)"')
CONST_FLOAT_RE = re.compile(r"const\s+([A-Z0-9_]+)\s*:=\s*(-?[0-9]+(?:\.[0-9]+)?)")
RECT2_RE = re.compile(
    r"Rect2\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*\)"
)


def _max_unupgraded_rise_px(jump_v: float, grav: float, thrust: float, grav_scale: float) -> float:
    """Upper bound on vertical rise at 60 Hz using base jump + un-upgraded jetpack."""
    dt = 1.0 / 60.0
    y = 0.0
    vy = jump_v * math.sqrt(grav_scale)
    fuel = 100.0
    min_y = 0.0
    for _ in range(240):
        if vy > -260.0 and fuel > 1.0:
            fuel = max(0.0, fuel - 68.0 * dt)
            vy -= thrust * dt
            vy = max(vy, -330.0)
        vy += grav * grav_scale * dt
        vy = min(vy, 820.0)
        y += vy * dt
        min_y = min(min_y, y)
        if y >= 0.0 and vy > 0.0:
            break
    return -min_y


class RepoInvariantTests(unittest.TestCase):
    def test_all_res_asset_paths_exist(self):
        files = [*sorted(GAME_DIR.rglob("*.gd")), *sorted(GAME_DIR.rglob("*.tscn"))]
        for file_path in files:
            text = file_path.read_text(encoding="utf-8")
            for literal in RES_LITERAL_RE.findall(text):
                if "%" in literal or literal.startswith("res://../"):
                    continue
                target = GAME_DIR / literal.removeprefix("res://")
                with self.subTest(source=file_path.relative_to(ROOT).as_posix(), res=literal):
                    self.assertTrue(
                        target.exists(),
                        f"Missing res:// target {literal} referenced in {file_path}",
                    )

    def test_no_forbidden_binaries_or_archive_in_game(self):
        forbidden_suffixes = {".exe", ".dll", ".so", ".dylib", ".cpp", ".h"}
        for path in GAME_DIR.rglob("*"):
            if path.is_file():
                self.assertNotIn(
                    path.suffix.lower(),
                    forbidden_suffixes,
                    f"Prohibited binary/source file under game/: {path}",
                )
        presets = (GAME_DIR / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertNotIn("frodo.exe", presets.lower())
        includes = re.findall(r'^include_filter="([^"]*)"', presets, re.MULTILINE)
        excludes = re.findall(r'^exclude_filter="([^"]*)"', presets, re.MULTILINE)
        self.assertEqual(len(includes), 5)
        self.assertEqual(len(excludes), 5)
        for inc, exc in zip(includes, excludes):
            self.assertNotIn("archive-2000", inc)
            self.assertIn("archive-2000/*", exc)

    def test_analytical_platform_reachability(self):
        player_src = (GAME_DIR / "scripts/entities/player.gd").read_text(encoding="utf-8")
        consts = {m.group(1): float(m.group(2)) for m in CONST_FLOAT_RE.finditer(player_src)}
        jump_v = consts["JUMP_VELOCITY"]
        base_g = consts["BASE_GRAVITY"]
        thrust = consts["JETPACK_THRUST"]

        gd_src = (GAME_DIR / "scripts/autoload/game_data.gd").read_text(encoding="utf-8")
        stages_block = gd_src.split("const STAGES: Array[Dictionary] = [", 1)[1].split("const LORE_LOGS", 1)[0]
        chunks = re.split(r'\n\t\{\n\t\t"index":\s*\d+,', stages_block)[1:]
        self.assertEqual(len(chunks), 6)

        for idx, chunk in enumerate(chunks):
            name = re.search(r'"name":\s*"([^"]+)"', chunk).group(1)
            gy = float(re.search(r'"ground_y":\s*([0-9.]+)', chunk).group(1))
            gs = float(re.search(r'"gravity_scale":\s*([0-9.]+)', chunk).group(1))
            plat_section = chunk.split('"platforms":', 1)[1].split('"conveyors":', 1)[0]
            plats = [
                (float(x), float(y), float(w), float(h))
                for x, y, w, h in RECT2_RE.findall(plat_section)
            ]
            max_rise = _max_unupgraded_rise_px(jump_v, base_g, thrust, gs)
            # Every platform top must be below viewport ceiling (40 px) and reachable either from
            # ground directly or via stepping up from another platform within un-upgraded rise.
            reachable_floors = {gy}
            remaining = list(plats)
            progressed = True
            while progressed and remaining:
                progressed = False
                next_rem = []
                for x, y, w, h in remaining:
                    self.assertGreater(y, 40.0, f"{name} platform too high: y={y}")
                    self.assertLess(y, gy, f"{name} platform below ground: y={y}")
                    if any(support_y - y <= max_rise for support_y in reachable_floors):
                        reachable_floors.add(y)
                        progressed = True
                    else:
                        next_rem.append((x, y, w, h))
                remaining = next_rem
            self.assertFalse(
                remaining,
                f"{name} has unreachable platform(s) {remaining} (max_rise={max_rise:.1f} px)",
            )

    def test_gdscript_lifecycle_and_offline_security(self):
        disallowed_apis = ("OS.execute", "OS.create_process", "HTTPRequest", "JavaScriptBridge")
        for gd in sorted((GAME_DIR / "scripts").rglob("*.gd")):
            text = gd.read_text(encoding="utf-8")
            rel = gd.relative_to(ROOT).as_posix()
            with self.subTest(script=rel):
                for api in disallowed_apis:
                    self.assertNotIn(api, text, f"Unexpected external/network call {api} in {rel}")
                if "SeatInput.register_gameplay_owner(self)" in text:
                    self.assertIn("SeatInput.unregister_gameplay_owner(self)", text)
                if "/autoload/" not in rel and "SeatInput.seat_" in text and ".connect(" in text:
                    self.assertIn(".disconnect(", text)

    def test_pause_b_handlers_enforce_seat_ownership(self):
        for rel in (
            "game/scripts/ui/hud.gd",
            "game/scripts/ui/arcade_actions.gd",
            "game/scripts/ui/cutscene_overlay.gd",
        ):
            text = (ROOT / rel).read_text(encoding="utf-8")
            with self.subTest(script=rel):
                self.assertIn("SeatInput.is_device_active_for_current_mode(", text)

    def test_boss_knockback_never_zero_sign(self):
        raw_sign_re = re.compile(r"take_damage\(.*signf\(")
        for rel in (
            "game/scripts/entities/boss_bananalator.gd",
            "game/scripts/entities/mini_boss.gd",
            "game/scripts/entities/enemy_monkey.gd",
        ):
            text = (ROOT / rel).read_text(encoding="utf-8")
            self.assertIsNone(raw_sign_re.search(text), f"Raw signf() in take_damage in {rel}")

    def test_downed_player_consumes_seat_inputs(self):
        player_src = (GAME_DIR / "scripts/entities/player.gd").read_text(encoding="utf-8")
        downed_block = player_src.split("if is_downed:", 1)[1].split("var inp := _read_inputs()", 1)[0]
        self.assertIn("SeatInput.consume_seat_controls(player_id)", downed_block)

    def test_playtest_note_guards_all_save_suffixes(self):
        note_src = (GAME_DIR / "scripts/autoload/playtest_note.gd").read_text(encoding="utf-8")
        self.assertIn("Guard.direct_path(", note_src)
        for suffix in (".bak", ".tmp", ".ghost", ".ghost.tmp", ".depot", ".depot.tmp"):
            self.assertIn(suffix, note_src)
        self.assertIn('si.get("MOVE_ZONES")', note_src)
        self.assertIn('si.get("AIM_ZONES")', note_src)
        self.assertNotIn('"labels"', note_src)

    def test_audio_engine_uses_stream_playback_for_music(self):
        audio_src = (GAME_DIR / "scripts/autoload/audio_engine.gd").read_text(encoding="utf-8")
        self.assertIn("PLAYBACK_TYPE_STREAM", audio_src)

    def test_playtest_form_keeps_session_manual(self):
        tpl = (ROOT / ".github/ISSUE_TEMPLATE/playtest.yml").read_text(encoding="utf-8")
        note_src = (GAME_DIR / "scripts/autoload/playtest_note.gd").read_text(encoding="utf-8")
        fields = re.findall(r"^    id: (\w+)$", tpl, re.MULTILINE)
        self.assertEqual(fields, [
            "build", "os", "mode", "seats", "rank", "finished_uncoached",
            "explained_shortcut", "chose_another_run", "trial_group",
            "pair_divided_jobs", "pair_swapped_jobs", "stuck_state",
            "observations", "session_note",
        ])
        self.assertNotIn("required: true", tpl.split("id: session_note")[1])
        self.assertNotIn("uri_encode(", note_src)
        self.assertNotIn("build_issue_url", note_src)
        self.assertIn('return ISSUE_FORM_BASE + "?template=playtest.yml"', note_src)

    def test_trial_ghost_read_and_write_use_direct_path(self):
        ghost_src = (GAME_DIR / "scripts/modes/trial_ghost.gd").read_text(encoding="utf-8")
        read_block = ghost_src.split("func read_best(", 1)[1].split("func _validate(", 1)[0]
        promote_block = ghost_src.split("func promote(", 1)[1].split("func sample(", 1)[0]
        self.assertIn("Guard.direct_path(", read_block)
        self.assertIn("Guard.direct_path(", promote_block)

    def test_endless_horde_isolated_from_campaign_saves(self):
        gd_src = (GAME_DIR / "scripts/autoload/game_data.gd").read_text(encoding="utf-8")
        reset_block = gd_src.split("func reset_run(", 1)[1].split("func discover_lore(", 1)[0]
        self.assertIn("endless_wave = 1", reset_block)
        self.assertIn("endless_overclock_waves = 0", reset_block)
        self.assertIn("if endless_mode or practice_mode:", gd_src)

    def test_shell_scripts_lf_only_and_no_secrets(self):
        for sh in sorted((ROOT / "scripts").glob("*.sh")):
            self.assertNotIn(b"\r\n", sh.read_bytes(), f"CRLF found in {sh.name}")
        secret_res = [
            re.compile(r"\bsk_[A-Za-z0-9]{16,}"),
            re.compile(r"\bghp_[A-Za-z0-9]{20,}"),
            re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}"),
            re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
        ]
        for folder in (GAME_DIR, ROOT / "scripts"):
            for src in folder.rglob("*"):
                if src.is_file() and src.suffix in {".gd", ".py", ".sh", ".bat", ".cjs", ".html"}:
                    text = src.read_text(encoding="utf-8", errors="ignore")
                    for pat in secret_res:
                        self.assertIsNone(pat.search(text), f"Secret-like token matched in {src}")

    def test_archive_2000_cryptographic_preservation(self):
        expected_tree = "c00d885110d4ccd31bf84f8d796ab8f6d6be4156"
        expected_exe_sha = "77b9dc89e66ae07d408ed2a421e32c0530b350eb5c421f91cfef0b2a8e7d697b"
        if (ROOT / ".git").exists():
            tree = subprocess.check_output(
                ["git", "rev-parse", "HEAD:archive-2000"], cwd=ROOT, text=True
            ).strip()
            self.assertEqual(tree, expected_tree)
        for rel in ("archive-2000/frodo/Frodo.exe", "archive-2000/frodo/Debug/Frodo.exe"):
            digest = hashlib.sha256((ROOT / rel).read_bytes()).hexdigest()
            self.assertEqual(digest, expected_exe_sha, f"SHA-256 mismatch for {rel}")
        wav_pairs = (
            ("monkeydie.wav", "monkeydie.wav"),
            ("Pistolshot.wav", "pistolshot.wav"),
            ("herohit.wav", "herohit.wav"),
            ("healthup.wav", "healthup.wav"),
        )
        for arch_name, game_name in wav_pairs:
            orig = (ROOT / "archive-2000/frodo/data/Sounds" / arch_name).read_bytes()
            copied = (GAME_DIR / "assets/sfx" / game_name).read_bytes()
            self.assertEqual(copied, orig, f"Preserved WAV diverged: {game_name}")

    def test_ci_and_web_supply_chain_security(self):
        ci_text = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
        self.assertIn("permissions:\n  contents: read\n", ci_text)
        self.assertNotIn("contents: write", ci_text)
        self.assertNotIn("pages: write", ci_text)
        checkout_blocks = re.findall(
            r"uses:\s*actions/checkout@[^\n]+(?:\n(?:[ \t]+.*))*?(?=\n\s*- |\n\s{0,2}\w+:|\Z)",
            ci_text,
        )
        self.assertGreaterEqual(len(checkout_blocks), 1)
        for block in checkout_blocks:
            self.assertIn("persist-credentials: false", block)

        web_py = (ROOT / "scripts/rehearse_web.py").read_text(encoding="utf-8")
        m_sha = re.search(r'WEB_TEMPLATE_SHA512\s*=\s*\(\s*"([0-9a-f]+)"', web_py)
        self.assertIsNotNone(m_sha)
        self.assertEqual(len(m_sha.group(1)), 128)

    def test_wave1_static_regression_guards(self):
        player_src = (GAME_DIR / "scripts/entities/player.gd").read_text(encoding="utf-8")
        beam_block = player_src.split("func _fire_laser_beam(", 1)[1].split("func on_air_kill_refuel(", 1)[0]
        self.assertIn('"power_sockets"', beam_block)
        self.assertIn("set_last_attacker", beam_block)

        museum_src = (GAME_DIR / "scripts/modes/classic_museum.gd").read_text(encoding="utf-8")
        death_block = museum_src.split("if _lives <= 0:", 1)[1].split("# --- 7. DrawDeadMonkeys()", 1)[0]
        self.assertIn("return", death_block)

    def test_v0190_security_and_cleanup_guards(self):
        gd_src = (GAME_DIR / "scripts/autoload/game_data.gd").read_text(encoding="utf-8")
        parse_block = gd_src.split("func parse_save_from_path(", 1)[1].split("func _save_data(", 1)[0]
        self.assertIn("Guard.direct_path(path)", parse_block)
        replace_block = gd_src.split("func _replace_save(", 1)[1].split("func _load_save(", 1)[0]
        self.assertGreaterEqual(replace_block.count("DirAccess.remove_absolute(temp)"), 4)

        ft_src = (GAME_DIR / "scripts/ui/field_tests.gd").read_text(encoding="utf-8")
        local_block = ft_src.split("static func local_page(", 1)[1].split("static func launch(", 1)[0]
        self.assertIn("get_error()", local_block)
        self.assertIn("DirAccess.remove_absolute(pending)", local_block)

        ghost_src = (GAME_DIR / "scripts/modes/trial_ghost.gd").read_text(encoding="utf-8")
        promo_block = ghost_src.split("func promote(", 1)[1].split("func sample(", 1)[0]
        self.assertIn("get_error()", promo_block)
        self.assertIn("DirAccess.remove_absolute(pending)", promo_block)

        hud_src = (GAME_DIR / "scripts/ui/hud.gd").read_text(encoding="utf-8")
        exit_block = hud_src.split("func _exit_tree(", 1)[1].split("func _on_weapon_changed(", 1)[0]
        self.assertIn("_intro_tween.kill()", exit_block)
        self.assertIn("_lore_tween.kill()", exit_block)

        lin_sh = (ROOT / "scripts/rehearse_packaged_linux.sh").read_text(encoding="utf-8")
        self.assertIn('sed -i "s/x86_64/$ARCH/g" "$STAGE_DIR/README-PACKAGED.txt"', lin_sh)


if __name__ == "__main__":
    unittest.main()
