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

    def test_build_workflow_includes_liquorix_for_installed_system(self):
        workflow = (ROOT / ".github/workflows/build-iso.yml").read_text()
        self.assertIn("Download Liquorix kernel packages", workflow)
        self.assertIn('sudo env INSTALL_LIQUORIX=1 SQUASH_JOBS="$SQUASH_JOBS"', workflow)
        self.assertIn("SQUASH_JOBS: '4'", workflow)
        self.assertIn("Kernel live**: Liquorix", workflow)
        self.assertIn("Kernel do sistema instalado**: Liquorix", workflow)

    def test_builder_replaces_live_cdrom_apt_sources(self):
        script = (ROOT / "build/zork-builder.sh").read_text()
        self.assertIn("CD-ROM entry", script)
        self.assertIn("find /etc/apt/sources.list.d", script)
        self.assertIn("deb http://archive.ubuntu.com/ubuntu stonking", script)
        self.assertIn('unsquashfs -no-progress -processors "${SQUASH_JOBS:-1}"', script)
        self.assertIn('-processors "${SQUASH_JOBS:-1}"', script)
        self.assertIn("mkinitramfs -o /boot/zork-live-initrd-liquorix", script)
        self.assertIn('"$OVERLAY/casper/vmlinuz-liquorix"', script)
        self.assertIn('"$OVERLAY/casper/initrd-liquorix"', script)
        self.assertIn("apt-get update", script)
        self.assertIn('rm -f "$WORK/base.squashfs"', script)

    def test_zork_desktop_uses_current_spectacle_package_name(self):
        control = (ROOT / "installer/deb-src/zork-desktop/DEBIAN/control").read_text()
        self.assertIn("kde-spectacle", control)
        self.assertNotIn("  spectacle,", control)

    def test_grub_config(self):
        for name in ("grub.cfg", "loopback.cfg"):
            text = (ROOT / "branding/grub" / name).read_text()
            self.assertIn("/casper/vmlinuz", text)
            self.assertIn("/casper/initrd", text)
            self.assertIn("/casper/vmlinuz-liquorix", text)
            self.assertIn("/casper/initrd-liquorix", text)
            self.assertLess(text.index("Liquorix"), text.index("Experimentar ou instalar"))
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
            os_release = (root / "etc/os-release").read_text()
            self.assertIn("ZORK-MAINLINE", os_release)
            self.assertNotRegex(os_release, r"(?m)^[A-Z_]*URL=")
            about_distro = (root / "etc/xdg/kcm-about-distrorc").read_text()
            self.assertNotIn("http://", about_distro)
            self.assertNotIn("https://", about_distro)
            self.assertTrue((root / "usr/share/grub/themes/zork/theme.txt").exists())
            self.assertTrue((root / "etc/alternatives/default.plymouth").is_symlink())
            self.assertIn("ConditionKernelCommandLine=!boot=casper",
                          (root / "etc/systemd/system/ldconfig.service.d/10-zork-live.conf").read_text())
            fix_script = root / "usr/lib/zork/liquorix-grub-fix.sh"
            self.assertTrue(fix_script.exists())
            self.assertTrue(os.access(fix_script, os.X_OK))
            shellprocess = (root / "etc/calamares/modules/shellprocess_zork_liquorix_grub.conf").read_text()
            self.assertIn("dontChroot: false", shellprocess)
            self.assertIn("/usr/lib/zork/liquorix-grub-fix.sh", shellprocess)

    def test_install_registers_liquorix_grub_step_after_bootloader(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "root"
            art = Path(tmp) / "art"
            (root / "etc/calamares/modules").mkdir(parents=True)
            (root / "usr/share/wayland-sessions").mkdir(parents=True)
            (root / "usr/share/wayland-sessions/kubuntu-live-environment.desktop").touch()
            (root / "etc/calamares/settings.conf").write_text(
                "instances:\n"
                "- id: logs\n"
                "  module: shellprocess\n"
                "  config: shellprocess_logs.conf\n"
                "\n"
                "sequence:\n"
                "- exec:\n"
                "  - bootloader\n"
                "  - umount\n"
                "branding: kubuntu\n")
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
            settings = (root / "etc/calamares/settings.conf").read_text()
            self.assertIn("- id: zork_liquorix_grub", settings)
            self.assertIn("config: shellprocess_zork_liquorix_grub.conf", settings)
            self.assertLess(settings.index("- bootloader"),
                            settings.index("- shellprocess@zork_liquorix_grub"))
            self.assertLess(settings.index("- shellprocess@zork_liquorix_grub"),
                            settings.index("- umount"))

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
