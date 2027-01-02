#!/usr/bin/env python3
"""Read the App Store text of every app of the account, as JSON, encrypted like tools/downloads.py. Read only."""
import json

from app_store import data
from downloads import seal


def rows(path):
    return [{"id": row["id"], **row["attributes"]} for row in data(path) or []]


apps = rows("/v1/apps?limit=200")
for app in apps:
    app["infos"] = rows(f"/v1/apps/{app['id']}/appInfos")
    for info in app["infos"]:
        info["texts"] = rows(f"/v1/appInfos/{info['id']}/appInfoLocalizations?limit=50")
    app["versions"] = rows(f"/v1/apps/{app['id']}/appStoreVersions?limit=5")
    for version in app["versions"]:
        version["texts"] = rows(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations?limit=50")
        for text in version["texts"]:
            text["screenshots"] = {}
            for group in rows(f"/v1/appStoreVersionLocalizations/{text['id']}/appScreenshotSets?limit=50"):
                shots = rows(f"/v1/appScreenshotSets/{group['id']}/appScreenshots?limit=20")
                text["screenshots"][group["screenshotDisplayType"]] = [
                    [shot.get("fileName"), (shot.get("imageAsset") or {}).get("templateUrl")] for shot in shots]
seal(json.dumps(apps))
