"""Documentation links, version alignment, and packaging safety checks."""

from pathlib import Path
import re
import tempfile
import unittest
import zipfile

if __package__:
    from . import rehearse_packaged_desktop as desktop
else:
    import rehearse_packaged_desktop as desktop

ROOT = Path(__file__).resolve().parents[1]
LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
HEADING_RE = re.compile(r"^\s{0,3}#{1,6}\s+(.+?)\s*$", re.MULTILINE)


def _github_slug(heading: str) -> str:
    text = re.sub(r"`+", "", heading).strip().lower()
    # GitHub anchors strip punctuation except spaces/hyphens, then convert spaces to '-'
    # without collapsing consecutive hyphens from ' - ' or ' | '.
    cleaned = []
    for ch in text:
        if ch.isalnum() or ch in (" ", "-", "_"):
            cleaned.append(ch)
    return "".join(cleaned).replace(" ", "-")


def _heading_slugs(path: Path) -> set[str]:
    counts: dict[str, int] = {}
    slugs: set[str] = set()
    for match in HEADING_RE.finditer(path.read_text(encoding="utf-8")):
        base = _github_slug(match.group(1))
        idx = counts.get(base, 0)
        counts[base] = idx + 1
        slugs.add(base if idx == 0 else f"{base}-{idx}")
    return slugs


class DocsAndPackagingTest(unittest.TestCase):
    def test_markdown_links_and_anchors_resolve(self):
        md_files = [ROOT / "README.md", *sorted((ROOT / "docs").glob("*.md"))]
        md_files.append(ROOT / "scripts/relay_lab/README.md")
        slug_cache: dict[Path, set[str]] = {}
        for doc in md_files:
            text = doc.read_text(encoding="utf-8")
            for raw_target in LINK_RE.findall(text):
                if raw_target.startswith(("http://", "https://", "mailto:")):
                    continue
                if raw_target.startswith("#"):
                    target_path = doc
                    anchor = raw_target[1:]
                elif "#" in raw_target:
                    rel, anchor = raw_target.split("#", 1)
                    target_path = (doc.parent / rel).resolve()
                else:
                    target_path = (doc.parent / raw_target).resolve()
                    anchor = ""
                with self.subTest(doc=doc.relative_to(ROOT).as_posix(), target=raw_target):
                    self.assertTrue(
                        target_path.exists(),
                        f"Broken relative link {raw_target!r} in {doc}",
                    )
                    if anchor and target_path.suffix == ".md":
                        if target_path not in slug_cache:
                            slug_cache[target_path] = _heading_slugs(target_path)
                        self.assertIn(
                            anchor,
                            slug_cache[target_path],
                            f"Missing anchor #{anchor} in {target_path.name}",
                        )

    def test_project_and_rehearsal_version_match(self):
        godot_cfg = (ROOT / "game/project.godot").read_text(encoding="utf-8")
        linux_sh = (ROOT / "scripts/rehearse_packaged_linux.sh").read_text(encoding="utf-8")
        m_cfg = re.search(r'^config/version="([^"]+)"', godot_cfg, re.MULTILINE)
        m_sh = re.search(r"When Apes Attack ([0-9]+\.[0-9]+\.[0-9]+) \| Linux x86_64", linux_sh)
        self.assertIsNotNone(m_cfg)
        self.assertIsNotNone(m_sh)
        self.assertEqual(m_cfg.group(1), m_sh.group(1))

    def test_safe_extract_zip_blocks_traversal_and_extracts_valid(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            evil_zip = root / "evil.zip"
            dest = root / "out"
            dest.mkdir()
            with zipfile.ZipFile(evil_zip, "w") as zf:
                zf.writestr("../escape.txt", "owned")
            with self.assertRaises(RuntimeError):
                desktop._safe_extract_zip(evil_zip, dest)
            self.assertFalse((root / "escape.txt").exists())

            good_zip = root / "good.zip"
            good_dest = root / "good_out"
            good_dest.mkdir()
            with zipfile.ZipFile(good_zip, "w") as zf:
                zf.writestr("sub/hello.txt", "world")
            desktop._safe_extract_zip(good_zip, good_dest)
            self.assertEqual((good_dest / "sub/hello.txt").read_text(encoding="utf-8"), "world")

    def test_deterministic_zip_matches_across_mtimes_and_preserves_exec(self):
        import os

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            a = root / "a" / "bundle"
            b = root / "b" / "bundle"
            (a / "sub").mkdir(parents=True)
            (b / "sub").mkdir(parents=True)
            for base, mtime in ((a, 1700000000), (b, 1765000000)):
                run_sh = base / "play.sh"
                run_sh.write_text("#!/bin/sh\necho hi\n", encoding="utf-8")
                data = base / "sub" / "pack.pck"
                data.write_bytes(b"PCKDATA")
                os.utime(run_sh, (mtime, mtime))
                os.utime(data, (mtime + 99, mtime + 99))
            zip_a = root / "a.zip"
            zip_b = root / "b.zip"
            desktop.write_deterministic_zip(
                a, zip_a, epoch=1700000123, executable_paths={a / "play.sh"}
            )
            desktop.write_deterministic_zip(
                b, zip_b, epoch=1700000123, executable_paths={b / "play.sh"}
            )
            self.assertEqual(zip_a.read_bytes(), zip_b.read_bytes())
            with zipfile.ZipFile(zip_a) as zf:
                play_info = zf.getinfo("bundle/play.sh")
                data_info = zf.getinfo("bundle/sub/pack.pck")
                self.assertEqual((play_info.external_attr >> 16) & 0o777, 0o755)
                self.assertEqual((data_info.external_attr >> 16) & 0o777, 0o644)
                self.assertEqual(play_info.date_time, (2023, 11, 14, 22, 15, 22))


if __name__ == "__main__":
    unittest.main()
