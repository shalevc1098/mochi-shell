#!/usr/bin/env python3
"""Installs plugins from the catalog into mochi's plugins folder (standard library only).

usage: catalog.py install <plugins dir> <id> <owner/repo> <ref> <path in repo> <version>
       catalog.py remove <plugins dir> <id>
       catalog.py list <plugins dir>

install downloads the repo's GitHub archive at <ref>, takes the folder at <path> (it must hold a
plugin.json) and puts it in <plugins dir>/<id>, swapping out an older copy only once the new one
is complete. It notes where it came from in <id>/.catalog.json, which `list` reads back as
{"<id>": "<version>"} for the plugins installed from the catalog. Prints {"ok": true} or
{"error": "..."}.
"""

import http.client
import io
import json
import os
import re
import shutil
import sys
import tarfile
import urllib.error
import urllib.parse
import urllib.request
import zlib

MAX_ARCHIVE = 64 * 1024 * 1024  # a whole repo's archive, of which one folder is kept
ID = re.compile(r"^[a-z0-9][a-z0-9_-]{0,63}$")
REPO = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")
REF = re.compile(r"^[A-Za-z0-9_./-]+$")


def done(result):
    print(json.dumps(result))
    sys.exit(0 if "ok" in result else 1)


def clean_path(p):
    """A relative path inside the repo, as parts (none may climb out)."""
    parts = [x for x in p.strip("/").split("/") if x not in ("", ".")]
    if any(x == ".." for x in parts):
        raise ValueError("bad path")
    return parts


def fetch(repo, ref):
    url = f"https://codeload.github.com/{repo}/tar.gz/{urllib.parse.quote(ref, safe='/')}"
    req = urllib.request.Request(url, headers={"User-Agent": "mochi-shell"})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read(MAX_ARCHIVE + 1)
    if len(data) > MAX_ARCHIVE:
        raise ValueError("the archive is too big")
    return data


def extract(data, path, into):
    """Writes the archive's folder at `path` into `into`: plain files and folders only."""
    want = clean_path(path)
    found = False
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tar:
        for m in tar:
            # GitHub archives put everything under one "<repo>-<ref>/" folder
            parts = clean_path(m.name)[1:]
            if parts[: len(want)] != want or len(parts) == len(want):
                continue
            rel = parts[len(want):]
            target = os.path.join(into, *rel)
            if m.isdir():
                os.makedirs(target, exist_ok=True)
            elif m.isfile():
                os.makedirs(os.path.dirname(target), exist_ok=True)
                src = tar.extractfile(m)
                with open(target, "wb") as out:
                    shutil.copyfileobj(src, out)
                os.chmod(target, 0o644)
                found = found or rel == ["plugin.json"]
            # links, devices and the like are left out
    if not found:
        raise ValueError("no plugin.json in that folder")


def install(plugins, pid, repo, ref, path, version):
    if not ID.match(pid) or not REPO.match(repo) or not REF.match(ref) or ".." in ref:
        done({"error": "That catalog entry doesn't look right"})
    os.makedirs(plugins, exist_ok=True)
    temp = os.path.join(plugins, f".new-{pid}-{os.getpid()}")
    old = os.path.join(plugins, f".old-{pid}-{os.getpid()}")
    dest = os.path.join(plugins, pid)
    try:
        data = fetch(repo, ref)
        os.makedirs(temp)
        extract(data, path, temp)
        with open(os.path.join(temp, ".catalog.json"), "w") as f:
            json.dump({"repo": repo, "ref": ref, "path": path, "version": version}, f)
        if os.path.isdir(dest):
            os.rename(dest, old)
        try:
            os.rename(temp, dest)
        except OSError:
            if os.path.isdir(old):
                os.rename(old, dest)  # the copy that worked goes back
            raise
        shutil.rmtree(old, ignore_errors=True)
    except urllib.error.HTTPError as e:
        shutil.rmtree(temp, ignore_errors=True)
        done({"error": f"Download failed ({e.code})"})
    except (urllib.error.URLError, TimeoutError, OSError) as e:
        shutil.rmtree(temp, ignore_errors=True)
        done({"error": f"Couldn't install it: {getattr(e, 'reason', e)}"})
    # (a download cut short ends as any of the last three)
    except (ValueError, tarfile.TarError, EOFError, zlib.error, http.client.HTTPException) as e:
        shutil.rmtree(temp, ignore_errors=True)
        done({"error": f"Couldn't install it: {e}"})
    done({"ok": True})


def remove(plugins, pid):
    if not ID.match(pid):
        done({"error": "Not a plugin name"})
    dest = os.path.join(plugins, pid)
    if os.path.isdir(dest) and not os.path.islink(dest):
        shutil.rmtree(dest)
    done({"ok": True})


def listing(plugins):
    out = {}
    try:
        names = os.listdir(plugins)
    except OSError:
        names = []
    for name in names:
        try:
            with open(os.path.join(plugins, name, ".catalog.json")) as f:
                out[name] = str(json.load(f).get("version", ""))
        except (OSError, ValueError):
            pass
    print(json.dumps(out))


def main(argv):
    if len(argv) == 8 and argv[1] == "install":
        install(*argv[2:])
    elif len(argv) == 4 and argv[1] == "remove":
        remove(argv[2], argv[3])
    elif len(argv) == 3 and argv[1] == "list":
        listing(argv[2])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
