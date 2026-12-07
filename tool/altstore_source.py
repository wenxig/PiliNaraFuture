"""Generate the stable AltStore source from the IPA being published."""

import argparse
import json
import plistlib
import re
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote
from zipfile import ZipFile


def generate(ipa, repository, tag):
    with ZipFile(ipa) as archive:
        [manifest] = [
            path for path in archive.namelist()
            if re.fullmatch(r"Payload/[^/]+\.app/Info\.plist", path)
        ]
        info = plistlib.loads(archive.read(manifest))

    website = f"https://github.com/{repository}"
    base = f"{website}/releases/download/{quote(tag, safe='')}"
    icon = (
        f"https://raw.githubusercontent.com/{repository}/{quote(tag, safe='')}"
        "/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png"
    )
    version = {
        "version": info["CFBundleShortVersionString"],
        "buildVersion": info["CFBundleVersion"],
        "date": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "minOSVersion": info["MinimumOSVersion"],
        "downloadURL": f"{base}/{quote(ipa.name)}",
        "size": ipa.stat().st_size,
    }
    app = {
        "name": "PiliNaraFuture",
        "bundleIdentifier": info["CFBundleIdentifier"],
        "developerName": repository.split("/")[0],
        "localizedDescription": "PiliNaraFuture 第三方哔哩哔哩客户端。",
        "iconURL": icon,
        "versions": [version],
        "appPermissions": {
            "entitlements": [],
            "privacy": {
                key: value for key, value in info.items()
                if key.startswith("NS") and key.endswith("UsageDescription")
            },
        },
    }
    return {
        "name": app["name"],
        "identifier": app["bundleIdentifier"] + ".source",
        "sourceURL": f"{website}/releases/latest/download/altstore.json",
        "website": website,
        "iconURL": icon,
        "apps": [app],
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path)
    parser.add_argument("repository")
    parser.add_argument("tag")
    args = parser.parse_args()
    print(json.dumps(generate(args.ipa, args.repository, args.tag), ensure_ascii=False, indent=2))
