import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class BrandingTests(unittest.TestCase):
    def test_shell_syntax(self):
        for script in [ROOT / "build/zork-builder.sh", ROOT / "build/zork-remaster.sh", ROOT / "installer/build-debs.sh",
                       *(ROOT / "branding").glob("*.sh")]:
            subprocess.run(["bash", "-n", str(script)], check=True)

    def test_grub_config(self):
        for name in ("grub.cfg", "loopback.cfg"):
            text = (ROOT / "branding/grub" / name).read_text()
            self.assertIn("/casper/vmlinuz", text)
            self.assertIn("/casper/initrd", text)
            self.assertNotIn("acpi=off", text)
            if shutil.which("grub-script-check"):
                subprocess.run(["grub-script-check", str(ROOT / "branding/grub" / name)], check=True)
        self.assertIn("export theme", (ROOT / "branding/grub/grub.cfg").read_text())

    def test_plasma_metadata(self):
        data = json.loads((ROOT / "branding/plasma/metadata.json").read_text())
        self.assertEqual(data["KPlugin"]["Id"], "org.zork.mainline.desktop")

    def test_iso_checksums(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            overlay = root / "overlay"
            overlay.mkdir()
            (overlay / "casper").mkdir()
            payload = b"new squashfs"
            (overlay / "casper/filesystem.squashfs").write_bytes(payload)
            original = root / "original"
            original.write_text("0" * 32 + "  ./casper/filesystem.squashfs\n" +
                                "1" * 32 + "  ./casper/vmlinuz\n")
            subprocess.run(["python3", str(ROOT / "scripts/update-iso-checksums.py"),
                            str(original), str(overlay)], check=True)
            sums = (overlay / "md5sum.txt").read_text()
            self.assertIn(hashlib.md5(payload).hexdigest() + "  ./casper/filesystem.squashfs", sums)
            self.assertIn("1" * 32 + "  ./casper/vmlinuz", sums)

    def test_casper_layer_order(self):
        script = (ROOT / "build/zork-remaster.sh").read_text()
        self.assertIn('/cdrom/casper/zz-zork.squashfs', script)
        self.assertLess("filesystem.squashfs", "zz-zork.squashfs")
        self.assertLess(script.index('source: "/cdrom/casper/filesystem.squashfs"'),
                        script.index('source: "/cdrom/casper/zz-zork.squashfs"'))

    def test_animated_loading_theme(self):
        script = (ROOT / "branding/plymouth/zork-mainline.script").read_text()
        self.assertIn('Image("loading-scene.png")', script)
        self.assertIn('Image("loading-glint.png")', script)
        self.assertIn("Plymouth.SetRefreshFunction(refresh)", script)
        self.assertIn("Plymouth.SetDisplayPasswordFunction", script)

    def test_install_into_overlay(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "root"
            art = Path(tmp) / "art"
            (root / "etc/calamares/modules").mkdir(parents=True)
            (root / "usr/share/wayland-sessions").mkdir(parents=True)
            (root / "usr/share/wayland-sessions/kubuntu-live-environment.desktop").touch()
            (root / "etc/calamares/settings.conf").write_text("sequence: []\nbranding: kubuntu\n")
            (root / "etc/calamares/modules/welcome.conf").write_text("showSupportUrl: true\n")
            (root / "etc/calamares/modules/partition.conf").write_text("name: kubuntu_2610\n")
            art.mkdir()
            for name in ("logo.png", "icon.png", "welcome.png", "slide.png",
                         "zork-wallpaper.png", "grub-background.png", "loading-scene.png",
                         "loading-glint.png", "prompt-panel.png"):
                (art / name).write_bytes(b"art")
            env = dict(os.environ, ZORK_ROOT=str(root), ZORK_SOURCE=str(ROOT / "branding"),
                       ZORK_ART=str(art))
            subprocess.run(["bash", str(ROOT / "branding/install.sh")], env=env, check=True)
            self.assertIn("branding: zork-mainline", (root / "etc/calamares/settings.conf").read_text())
            self.assertIn("sequence: []", (root / "etc/calamares/settings.conf").read_text())
            self.assertIn("ZORK-MAINLINE", (root / "etc/os-release").read_text())
            self.assertTrue((root / "usr/share/grub/themes/zork/theme.txt").exists())
            self.assertTrue((root / "etc/alternatives/default.plymouth").is_symlink())
            self.assertIn("ConditionKernelCommandLine=!boot=casper",
                          (root / "etc/systemd/system/ldconfig.service.d/10-zork-live.conf").read_text())

    @unittest.skipUnless(shutil.which("rsvg-convert"), "rsvg-convert unavailable")
    def test_render(self):
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["python3", str(ROOT / "branding/render.py"), tmp], check=True)
            from PIL import Image
            for name, size in (("zork-wallpaper.png", (1920, 1080)),
                               ("grub-background.png", (1280, 800)),
                               ("logo.png", (512, 512)), ("loading-scene.png", (1600, 900)),
                               ("loading-glint.png", (72, 8))):
                with Image.open(Path(tmp) / name) as image:
                    self.assertEqual(image.size, size)


if __name__ == "__main__":
    unittest.main()
