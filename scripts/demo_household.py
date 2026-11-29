#!/usr/bin/env python3

"""Writes the demo household the app bundles, into Demo/Household.

"Try the Demo" (any build) shows a made-up home from these files with no
network: the entities, the People card's history, the Security timeline and
its key frames, the Music tab's Recents and Browse, and their artwork. They
come from the same functions scripts/screenshots.py uses, timed as of the
app's fixed reference (DemoMode.reference, 2001-01-01 12:00 UTC); the app
moves every timestamp to now as it reads them, and fills in `{{DEMO}}` with
the folder.

    scripts/demo_household.py           # rewrite Demo/Household
    scripts/demo_household.py --check   # fail if it's out of date (CI)

Run it after changing the household in scripts/screenshots.py.
"""

import argparse
import filecmp
import json
import shutil
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import screenshots  # noqa: E402

HOUSEHOLD = screenshots.DEMO
REFERENCE = datetime(2001, 1, 1, 12, 0, tzinfo=timezone.utc)
# Hand-made files the script leaves alone.
KEPT = {"demo-config.yaml", "living-room.png"}


def write(folder: Path) -> None:
    screenshots.CLOCK = REFERENCE
    uri = folder.as_uri()

    def dump(name, value):
        text = json.dumps(value, indent=1, ensure_ascii=False, sort_keys=True).replace(uri, "{{DEMO}}")
        (folder / name).write_text(text + "\n", encoding="utf-8")

    screenshots.album_art(folder / "album.png")
    entities = screenshots.music_state(screenshots.entities(REFERENCE, (folder / "album.png").as_uri()), "single")
    dump("demo-entities.json", entities)
    dump("demo-history.json", screenshots.history(REFERENCE))
    dump("demo-timeline.json", screenshots.timeline(folder, today=REFERENCE.replace(hour=0)))
    dump("demo-browse.json", screenshots.browse(folder))
    dump("demo-recents.json", screenshots.recents(folder))


def generated(folder: Path) -> set:
    return {p.relative_to(folder) for p in folder.rglob("*") if p.is_file() and p.name not in KEPT}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="Compare instead of writing")
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as scratch:
        fresh = Path(scratch)
        write(fresh)
        if args.check:
            # Images are drawn with PIL, whose PNG bytes can differ between
            # versions, so only the JSON and the file list are compared.
            stale = [str(p) for p in generated(fresh) ^ generated(HOUSEHOLD)]
            stale += [str(p) for p in generated(fresh) & generated(HOUSEHOLD)
                      if p.suffix == ".json" and not filecmp.cmp(fresh / p, HOUSEHOLD / p, shallow=False)]
            if stale:
                sys.exit("Demo/Household is out of date; run scripts/demo_household.py: " + ", ".join(sorted(stale)))
            print("Demo/Household is up to date")
            return
        for path in generated(HOUSEHOLD):
            (HOUSEHOLD / path).unlink()
        for path in generated(fresh):
            (HOUSEHOLD / path).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(fresh / path, HOUSEHOLD / path)
    print(f"wrote {HOUSEHOLD.relative_to(screenshots.REPO)}")


if __name__ == "__main__":
    main()
