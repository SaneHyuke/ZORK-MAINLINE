#!/usr/bin/env python3
"""Update the base ISO's md5sum.txt for files replaced by the overlay."""
import hashlib
import sys
from pathlib import Path

original, overlay = map(Path, sys.argv[1:3])
entries = {}
for line in original.read_text().splitlines():
    digest, name = line.split(maxsplit=1)
    entries[name.removeprefix("./")] = digest
for path in overlay.rglob("*"):
    if not path.is_file() or path.name == "md5sum.txt":
        continue
    name = path.relative_to(overlay).as_posix()
    h = hashlib.md5()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(8 * 1024 * 1024), b""):
            h.update(chunk)
    entries[name] = h.hexdigest()
(overlay / "md5sum.txt").write_text("".join(f"{digest}  ./{name}\n" for name, digest in sorted(entries.items())))
