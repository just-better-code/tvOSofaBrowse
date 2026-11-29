#!/usr/bin/env python3
"""Publish a verified default-branch Apple TV build as an immutable version."""

import argparse
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import zipfile
from urllib.parse import quote


def gh(*args, payload=None):
    return subprocess.run(
        ["gh", *args, *(["--input", "-"] if payload is not None else [])],
        input=json.dumps(payload) if payload is not None else None,
        text=True, stdout=subprocess.PIPE, check=True,
    ).stdout


def api(endpoint, *, method="GET", payload=None):
    return json.loads(gh("api", "--method", method, endpoint, payload=payload))


def release_notes(repo, tag, version):
    changelog = pathlib.Path(__file__).resolve().parent.parent / "CHANGELOG.md"
    sections = re.split(r"^## ", changelog.read_text(), flags=re.MULTILINE)
    for section in sections[1:]:
        heading, _, body = section.partition("\n")
        if re.fullmatch(rf"{re.escape(version)} - \d{{4}}-\d{{2}}-\d{{2}}", heading):
            if not re.search(r"^### (Changed|Added|Removed|Fixed)$", body, re.MULTILINE):
                break
            base = f"https://github.com/{repo}/blob/{tag}/"
            return re.sub(r"(\]\()((?:docs|assets|scripts)/)", rf"\g<1>{base}\2", body.strip())
    raise ValueError(f"Missing release notes for {version} in CHANGELOG.md")


def check_uploaded_assets(release, expected):
    present = set()
    for asset in release["assets"]:
        name = asset["name"]
        if name not in expected or name in present:
            raise ValueError(f"Unexpected asset in release draft: {name}")
        if (asset["state"], asset.get("digest")) != ("uploaded", expected[name]):
            raise ValueError(f"Asset is incomplete or does not match the verified build: {name}")
        present.add(name)
    return present


def publish(directory):
    repo, version, sha = (os.environ[key] for key in ("GH_REPO", "VERSION", "GITHUB_SHA"))
    branch = os.environ["DEFAULT_BRANCH"]
    if not branch or os.environ["GITHUB_EVENT_NAME"] != "push" or os.environ["GITHUB_REF"] != f"refs/heads/{branch}":
        raise ValueError("Publish only a push to the default branch")
    if not re.fullmatch(r"\d+\.\d+\.\d+", version) or not re.fullmatch(r"[0-9a-f]{40}", sha):
        raise ValueError("Invalid release version or source revision")
    tag = f"v{version}"
    version_key = tuple(map(int, version.split(".")))
    endpoint = f"repos/{repo}/releases"
    pages = json.loads(gh("api", "--paginate", "--slurp", f"{endpoint}?per_page=100"))
    releases = [release for page in pages for release in page]
    matching = [release for release in releases if release["tag_name"] == tag]
    if any(not release["draft"] and not release["prerelease"] for release in matching):
        print(f"Skip publication: {tag} has already been released.")
        return
    if any(not release["draft"] and not release["prerelease"]
           and re.fullmatch(r"v\d+\.\d+\.\d+", release["tag_name"])
           and tuple(map(int, release["tag_name"][1:].split("."))) > version_key
           for release in releases):
        print(f"Skip publication: a newer stable version than {tag} has already been released.")
        return

    if not matching and api(f"repos/{repo}/git/ref/heads/{quote(branch, safe='')}")["object"]["sha"] != sha:
        print("Skip publication: the default branch has advanced past this build.")
        return
    refs = api(f"repos/{repo}/git/matching-refs/tags/{tag}")
    if any(ref["ref"] == f"refs/tags/{tag}" and ref["object"]["sha"] != sha for ref in refs):
        raise ValueError(f"Existing tag {tag} does not point to this build; refusing to move it")

    notes = release_notes(repo, tag, version)
    prefix = f"tvOSofaBrowse-{version}"
    assets = [directory / name for name in
              (f"{prefix}-unsigned.ipa", f"{prefix}-notices.tar.gz", "SHA256SUMS")]
    with zipfile.ZipFile(assets[0]) as ipa:
        if ipa.read("Payload/Browser.app/BuildRevision.txt").decode().strip() != sha:
            raise ValueError("IPA source revision does not match the master build")
    expected = {}
    for path in assets:
        with path.open("rb") as stream:
            expected[path.name] = "sha256:" + hashlib.file_digest(stream, "sha256").hexdigest()

    if matching:
        draft = matching[0]
        if (len(matching) != 1 or not draft["draft"] or draft["prerelease"]
                or draft["target_commitish"] != sha or (draft.get("body") or "").strip() != notes
                or (draft.get("author") or {}).get("login") != "github-actions[bot]"):
            raise ValueError(f"Conflicting release or draft for {tag}; leaving it unchanged")
    else:
        draft = api(endpoint, method="POST", payload={
            "tag_name": tag, "target_commitish": sha, "name": f"tvOSofaBrowse {version}",
            "body": notes, "draft": True, "prerelease": False,
        })
    present = check_uploaded_assets(draft, expected)
    missing = [str(path) for path in assets if path.name not in present]
    if missing:
        gh("release", "upload", tag, *missing, "--repo", repo)

    resource = f"{endpoint}/{draft['id']}"
    if check_uploaded_assets(api(resource), expected) != set(expected):
        raise ValueError(f"Assets are incomplete for {tag}; leaving the release as a draft")
    published = api(resource, method="PATCH", payload={"draft": False, "make_latest": "true"})
    url = published["html_url"]
    print(f"Published stable release: {url}")
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(summary, "a") as stream:
            stream.write(f"## [{tag}]({url})\n\nStable Apple TV release from `{sha}`.\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=pathlib.Path, help="Verified release assets")
    try:
        publish(parser.parse_args().directory)
    except (KeyError, OSError, ValueError, subprocess.CalledProcessError, zipfile.BadZipFile) as error:
        parser.exit(1, f"Stable publication failed: {error}\n")


if __name__ == "__main__":
    main()
