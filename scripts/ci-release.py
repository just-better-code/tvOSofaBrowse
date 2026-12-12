#!/usr/bin/env python3
"""Validate app versions, release tags and unsigned Apple TV packages without Apple tools."""

import argparse
import json
import pathlib
import plistlib
import re
import stat
import struct
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent


def version(tag=None):
    project = (ROOT / "_Project/Browser.xcodeproj/project.pbxproj").read_text()
    versions = re.findall(r"MARKETING_VERSION = ([^;]+);", project)
    if len(versions) != 2 or len(set(versions)) != 1:
        raise ValueError("Debug and Release must have the same MARKETING_VERSION")
    if not re.fullmatch(r"\d+\.\d+\.\d+", versions[0]):
        raise ValueError("MARKETING_VERSION must use major.minor.patch")
    if tag is not None and (not re.fullmatch(r"v\d+\.\d+\.\d+", tag) or tag != "v" + versions[0]):
        raise ValueError(f"Release tag must be v{versions[0]}")
    print(versions[0])


def verify(path, expected, test_build=None):
    with zipfile.ZipFile(path) as ipa:
        bad = ipa.testzip()
        if bad:
            raise ValueError(f"Corrupt ZIP entry: {bad}")
        names = ipa.namelist()
        prefix = "Payload/Browser.app/"
        if any(not name.startswith("Payload/") for name in names):
            raise ValueError("IPA must contain only Payload")
        apps = {name.split('/')[1] for name in names if name.startswith('Payload/') and len(name.split('/')) > 2}
        if apps != {"Browser.app"}:
            raise ValueError("IPA must contain exactly one app: Browser.app")
        info = plistlib.loads(ipa.read(prefix + "Info.plist"))
        if info.get("CFBundleShortVersionString") != expected:
            raise ValueError("IPA version does not match release")
        if info.get("CFBundleSupportedPlatforms") != ["AppleTVOS"]:
            raise ValueError("IPA must target AppleTVOS, not the Simulator")
        if info.get("CFBundlePackageType") != "APPL" or not info.get("CFBundleIdentifier"):
            raise ValueError("Invalid app identity")
        if test_build is not None:
            if not re.fullmatch(r"\d+\.\d+", test_build):
                raise ValueError("Test build must use run-number.attempt")
            if (info.get("CFBundleIdentifier") != "org.example.tvosofabrowse.test"
                    or info.get("CFBundleDisplayName") != "tvOSofaBrowse Test"
                    or info.get("CFBundleVersion") != test_build):
                raise ValueError("Test IPA must have the separate test identity, name and build number")
        executable = info["CFBundleExecutable"]
        if pathlib.PurePosixPath(executable).name != executable:
            raise ValueError("Invalid executable name")
        binary = ipa.read(prefix + executable)
        # Device binaries are thin little-endian arm64 Mach-O images.
        if len(binary) < 32 or struct.unpack_from("<II", binary) != (0xFEEDFACF, 0x0100000C):
            raise ValueError("App executable must be an arm64 Mach-O")
        if not stat.S_IMODE(ipa.getinfo(prefix + executable).external_attr >> 16) & 0o111:
            raise ValueError("App executable permissions were lost")
        extension_prefix = prefix + "PlugIns/TopShelf.appex/"
        extension = plistlib.loads(ipa.read(extension_prefix + "Info.plist"))
        if (extension.get("CFBundleIdentifier") != info["CFBundleIdentifier"] + ".topshelf"
                or extension.get("CFBundleShortVersionString") != expected
                or extension.get("CFBundleVersion") != info["CFBundleVersion"]
                or extension.get("CFBundleSupportedPlatforms") != ["AppleTVOS"]
                or extension.get("CFBundlePackageType") != "XPC!"
                or extension.get("NSExtension", {}).get("NSExtensionPointIdentifier") != "com.apple.tv-top-shelf"):
            raise ValueError("Top Shelf extension identity, version or platform does not match the app")
        extension_binary = ipa.read(extension_prefix + "TopShelf")
        if len(extension_binary) < 32 or struct.unpack_from("<II", extension_binary) != (0xFEEDFACF, 0x0100000C):
            raise ValueError("Top Shelf extension must be an arm64 Mach-O")
        if not stat.S_IMODE(ipa.getinfo(extension_prefix + "TopShelf").external_attr >> 16) & 0o111:
            raise ValueError("Top Shelf executable permissions were lost")
        banner = "BannerBeta" if test_build is not None else "Banner"
        icon = "Beta App Icon & Top Shelf Image" if test_build is not None else "App Icon & Top Shelf Image"
        if (extension.get("TopShelfAppIconName") != icon
                or ipa.getinfo(extension_prefix + banner + ".jpg").file_size == 0):
            raise ValueError("Top Shelf artwork does not match the app identity")
        rotation_prefix = extension_prefix + "Artwork/"
        artwork_dir = ROOT / "_Project/TopShelf/Artwork"
        if test_build is not None:
            expected_artwork = {"Banner-01-01.jpg": artwork_dir.parent / "BannerBeta.jpg"}
        else:
            catalog = json.loads((artwork_dir / "catalog.json").read_text())
            if (len(catalog) < 8 or any(not re.fullmatch(r"\d{2}-\d{2}", key) for key in catalog)
                    or len(set(catalog.values())) != len(catalog)):
                raise ValueError("Invalid Top Shelf artwork catalog")
            expected_artwork = {
                f"Banner-{key}.jpg": artwork_dir / f"Banner-{key}.jpg"
                for key in catalog
            }
        rotation = set()
        for name in names:
            if not name.startswith(rotation_prefix) or not name.endswith(".jpg"):
                continue
            filename = name[len(rotation_prefix):]
            original = expected_artwork.get(filename)
            if (not re.fullmatch(r"Banner-\d{2}-\d{2}\.jpg", filename)
                    or original is None or ipa.getinfo(name).file_size == 0):
                raise ValueError("Unexpected Top Shelf rotation artwork or app identity")
            if ipa.read(name) != original.read_bytes():
                raise ValueError("Top Shelf rotation image does not match the selected app identity")
            rotation.add(filename)
        if rotation != set(expected_artwork):
            raise ValueError("Incomplete Top Shelf artwork catalog")
        for required in (
            "Frameworks/TVVLCKit.framework/TVVLCKit",
            "ThirdPartyNotices/README.md",
            "ThirdPartyNotices/TVVLCKit-LICENSE.txt",
            "ThirdPartyNotices/libtorrent-LICENSE.txt",
            "ThirdPartyNotices/Boost-LICENSE.txt",
            "ThirdPartyNotices/MPL-2.0.txt",
            "ThirdPartyNotices/uBlock-GPL-3.0.txt",
            "ThirdPartyNotices/uAssets-GPL-3.0.txt",
            "ThirdPartyNotices/CSS-Tree-MIT.txt",
            "ThirdPartyNotices/AdGuard-GPL-3.0.txt",
        ):
            if ipa.getinfo(prefix + required).file_size == 0:
                raise ValueError(f"Empty required file: {required}")
        for name in names:
            if any(part in {"Signing.local.xcconfig", "embedded.mobileprovision", "_CodeSignature"}
                   or part.endswith((".p12", ".p8", ".key")) for part in name.split('/')):
                raise ValueError(f"Unexpected signing material: {name}")
    print(f"Verified AppleTVOS arm64 IPA {expected}: {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("version").add_argument("tag", nargs="?")
    package = commands.add_parser("verify")
    package.add_argument("ipa", type=pathlib.Path)
    package.add_argument("version")
    package.add_argument("--test-build", help="Require the isolated test identity and this build number")
    args = parser.parse_args()
    try:
        if args.command == "version":
            version(args.tag)
        else:
            verify(args.ipa, args.version, args.test_build)
    except (ValueError, KeyError, OSError, zipfile.BadZipFile, plistlib.InvalidFileException) as error:
        parser.exit(1, f"Release validation failed: {error}\n")


if __name__ == "__main__":
    main()
