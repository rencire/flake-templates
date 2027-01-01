"""Synchronize trusted per-skill links in the current checkout."""

import fcntl
import json
import os
from pathlib import Path
import re
import sys
from tempfile import TemporaryDirectory


def managed(link):
    # Match the raw target even after GC. Store membership alone is insufficient.
    if not link.is_symlink():
        return False
    target = link.readlink()
    return target.name == link.name and re.fullmatch(
        r"/nix/store/[a-z0-9]{32}-agent-skills-bundle", str(target.parent)
    )


def plan(dest, bundle):
    if dest.is_absolute() or ".." in dest.parts or not dest.parts:
        sys.exit(f"Unsafe skill destination: {dest}")
    for path in (*reversed(dest.parents), dest):
        if path.is_symlink():
            sys.exit(f"Refusing to install through symlink: {path}")

    expected = {dest / skill.name: skill for skill in bundle.iterdir()}
    for link in expected:
        if os.path.lexists(link) and not managed(link):
            sys.exit(f"Skill conflict: move the existing {link} before retrying")
    return dest, expected


def sync(dest, expected):
    dest.mkdir(parents=True, exist_ok=True)
    for link, skill in expected.items():
        if not os.path.lexists(link):
            link.symlink_to(skill)
        elif link.readlink() != skill:
            # Publish updates atomically so readers never see a missing skill.
            with TemporaryDirectory(dir=dest) as staging:
                tmp = Path(staging) / link.name
                tmp.symlink_to(skill)
                tmp.replace(link)
    for link in dest.iterdir():
        if link not in expected and managed(link):
            link.unlink()


def main(targets):
    # Lock the checkout itself: no lock file to follow or recover after a crash.
    checkout = os.open(".", os.O_RDONLY | os.O_DIRECTORY)
    try:
        fcntl.flock(checkout, fcntl.LOCK_EX)
        plans = [plan(Path(t["dest"]), Path(t["bundle"])) for t in targets]
        for dest, expected in plans:
            sync(dest, expected)
    finally:
        os.close(checkout)


if __name__ == "__main__":
    try:
        main(json.loads(sys.argv[1]))
    except OSError as error:
        sys.exit(f"worktree-init: {error}")
