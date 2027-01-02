#!/usr/bin/env python3
"""Prepare and submit a Phin version in App Store Connect.

Steps, run in the order given:
  status   read only: versions, their builds and review submissions
  feedback read only: how much feedback testers sent, from which build and device. What they wrote
           stays in App Store Connect, because the log of this public repository is public
  diff     read only: which texts of each version and language differ from store/listing*.md
  prepare  create the version in project.yml (or rename the open one), set its texts and "What's New"
           from store/listing*.md, attach the newest processed build and keep the review contact
  promo    set only the promotional text, on every version where Apple lets it change (live ones too)
  submit   send that version to App Review
  release  make the approved version that waits for a release by hand public; cannot be undone

A new version keeps the screenshots of the one before it. The price never changes.
Auth comes from the environment: ASC_ISSUER_ID, ASC_KEY_ID, ASC_PRIVATE_KEY (the .p8 text).
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import jwt

API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "net.duyet.phin"
ROOT = Path(__file__).resolve().parent.parent
LISTINGS = {"en": "store/listing.md", "vi": "store/listing.vi.md"}
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
# Old versions. Every other state takes a new promotional text without a review.
CLOSED = {"REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE", "DEVELOPER_REMOVED_FROM_SALE", "NOT_APPLICABLE"}
# App Store Connect field -> heading in store/listing*.md and Apple's limit in characters.
APP_FIELDS = {"name": ("Name", 30), "subtitle": ("Subtitle", 30)}
VERSION_FIELDS = {"keywords": ("Keywords", 100), "promotionalText": ("Promotional text", 170),
                  "description": ("Description", 4000)}
CONTACT = ("contactFirstName", "contactLastName", "contactEmail", "contactPhone")


def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"},
        os.environ["ASC_PRIVATE_KEY"],
        algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"]},
    )


def call(method, path, body=None):
    request = urllib.request.Request(
        path if path.startswith("http") else API + path,
        method=method,
        data=None if body is None else json.dumps(body).encode(),
        headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        details = json.loads(error.read() or b"{}").get("errors", [])
        messages = []
        for item in details:
            messages.append(f"{item.get('code')}: {item.get('detail')}")
            # A refused submission names what is missing only here.
            associated = (item.get("meta") or {}).get("associatedErrors")
            if associated:
                messages.append(json.dumps(associated))
        raise SystemExit(f"{method} {path.split('?')[0]} -> {error.code} {'; '.join(messages) or error.reason}")


def data(path):
    return call("GET", path).get("data")


def resource(kind, attributes=None, relationships=None, identifier=None):
    body = {"type": kind}
    if identifier:
        body["id"] = identifier
    if attributes:
        body["attributes"] = attributes
    if relationships:
        body["relationships"] = {name: {"data": value} for name, value in relationships.items()}
    return {"data": body}


def wanted_version():
    match = re.search(r'^\s*MARKETING_VERSION:\s*"(.+)"', (ROOT / "project.yml").read_text(), re.M)
    if not match:
        raise SystemExit("MARKETING_VERSION not found in project.yml")
    return match[1]


def whats_new(listing, version):
    match = re.search(rf"^## What's new \(version {re.escape(version)}\)\n(.*?)(?=^## |\Z)",
                      (ROOT / listing).read_text(), re.M | re.S)
    if not match or not match[1].strip():
        raise SystemExit(f"{listing} has no \"What's new (version {version})\" section")
    return match[1].strip()


def listing_text(listing, fields):
    page = (ROOT / listing).read_text()
    texts = {}
    for field, (heading, limit) in fields.items():
        match = re.search(rf"^## {heading}(?: \([^\n]*\))?\n(.*?)(?=^## |\Z)", page, re.M | re.S)
        text = match[1].strip() if match else ""
        if field != "description":
            # A note for the reader may follow a field of one line.
            text = text.split("\n\n")[0]
        if not text:
            raise SystemExit(f'{listing} has no "{heading}" section')
        if len(text) > limit:
            raise SystemExit(f'{listing}: "{heading}" has {len(text)} characters, the limit is {limit}')
        texts[field] = text
    return texts


def listing_texts(fields):
    return {language: listing_text(listing, fields) for language, listing in LISTINGS.items()}


def differing(row, wanted):
    return {name: text for name, text in wanted.items() if row["attributes"].get(name) != text}


def app_id():
    apps = data(f"/v1/apps?filter[bundleId]={BUNDLE_ID}")
    if not apps:
        raise SystemExit(f"No app with bundle ID {BUNDLE_ID}")
    return apps[0]["id"]


def versions(app):
    """Newest first."""
    rows = data(f"/v1/apps/{app}/appStoreVersions?filter[platform]=IOS&limit=20") or []
    return sorted(rows, key=lambda row: row["attributes"].get("createdDate") or "", reverse=True)


def status(app):
    for row in versions(app):
        attributes = row["attributes"]
        build = data(f"/v1/appStoreVersions/{row['id']}/build")
        number = build["attributes"].get("version") if build else "none"
        print(f"version {attributes['versionString']}: {attributes.get('appStoreState')}, "
              f"release {attributes.get('releaseType')}, build {number}")
    for row in data(f"/v1/reviewSubmissions?filter[app]={app}&filter[platform]=IOS&limit=5") or []:
        attributes = row["attributes"]
        print(f"review submission: {attributes.get('state')}, submitted {attributes.get('submittedDate')}")


def feedback(app):
    for kind in ("betaFeedbackScreenshotSubmissions", "betaFeedbackCrashSubmissions"):
        answer = call("GET", f"/v1/apps/{app}/{kind}?include=build&sort=-createdDate&limit=200")
        builds = {item["id"]: item["attributes"].get("version") for item in answer.get("included", [])
                  if item["type"] == "builds"}
        rows = answer.get("data") or []
        print(f"{kind}: {len(rows)}{' or more' if (answer.get('links') or {}).get('next') else ''}")
        for row in rows:
            attributes = row["attributes"]
            build = ((row.get("relationships") or {}).get("build") or {}).get("data") or {}
            print(f"  {attributes.get('createdDate')}: build {builds.get(build.get('id'))}, "
                  f"{attributes.get('deviceModel')}, iOS {attributes.get('osVersion')}, "
                  f"comment {'yes' if attributes.get('comment') else 'no'}")


def localizations(path, languages):
    """The localizations that have a listing file. Another language is named and left alone."""
    found = []
    for row in data(f"{path}?limit=50") or []:
        language = row["attributes"]["locale"].split("-")[0]
        if language in languages:
            found.append((language, row))
        else:
            print(f"{row['attributes']['locale']}: no listing file, left alone")
    for language in languages:
        if language not in [item[0] for item in found]:
            print(f"{language}: NOT in App Store Connect, add the language there first")
    return found


def update(kind, row, wanted, label):
    change = differing(row, wanted)
    if change:
        call("PATCH", f"/v1/{kind}/{row['id']}", resource(kind, change, identifier=row["id"]))
    print(f"{label} {row['attributes']['locale']}: {', '.join(change) + ' set' if change else 'already as in the repo'}")


def state(row):
    return row["attributes"].get("appStoreState") or row["attributes"].get("state")


def diff(app):
    wanted = wanted_version()
    app_texts, version_texts = listing_texts(APP_FIELDS), listing_texts(VERSION_FIELDS)
    for info in data(f"/v1/apps/{app}/appInfos") or []:
        for language, row in localizations(f"/v1/appInfos/{info['id']}/appInfoLocalizations", app_texts):
            print(f"app info {state(info)} {row['attributes']['locale']}: "
                  f"{', '.join(differing(row, app_texts[language])) or 'same'}")
    for version in versions(app):
        if state(version) in CLOSED:
            continue
        name = version["attributes"]["versionString"]
        for language, row in localizations(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations",
                                           version_texts):
            texts = dict(version_texts[language])
            if name == wanted:
                texts["whatsNew"] = whats_new(LISTINGS[language], wanted)
            print(f"version {name} {state(version)} {row['attributes']['locale']}: "
                  f"{', '.join(differing(row, texts)) or 'same'}")


def promo(app):
    texts = listing_texts({"promotionalText": VERSION_FIELDS["promotionalText"]})
    refused = []
    for version in versions(app):
        if state(version) in CLOSED:
            continue
        label = f"version {version['attributes']['versionString']} {state(version)}"
        for language, row in localizations(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations", texts):
            try:
                update("appStoreVersionLocalizations", row, texts[language], label)
            except SystemExit as error:
                print(f"{label} {row['attributes']['locale']}: {error}")
                refused.append(label)
    if refused:
        raise SystemExit(f"App Store Connect refused {len(refused)} of the changes above")


def prepare(app):
    wanted = wanted_version()
    # Read the texts before the first write, so a missing one changes nothing.
    app_texts, texts = listing_texts(APP_FIELDS), listing_texts(VERSION_FIELDS)
    for language, listing in LISTINGS.items():
        texts[language]["whatsNew"] = whats_new(listing, wanted)
    rows = versions(app)
    previous = next((row for row in rows if row["attributes"]["versionString"] != wanted), None)
    row = next((row for row in rows if row["attributes"]["versionString"] == wanted), None)
    if row is None:
        row = next((row for row in rows if row["attributes"].get("appStoreState") in EDITABLE), None)
        if row:
            call("PATCH", f"/v1/appStoreVersions/{row['id']}",
                 resource("appStoreVersions", {"versionString": wanted}, identifier=row["id"]))
        else:
            attributes = {"platform": "IOS", "versionString": wanted}
            if previous:
                for name in ("releaseType", "copyright"):
                    if previous["attributes"].get(name):
                        attributes[name] = previous["attributes"][name]
            row = call("POST", "/v1/appStoreVersions", resource(
                "appStoreVersions", attributes, {"app": {"type": "apps", "id": app}}))["data"]
    elif row["attributes"].get("appStoreState") not in EDITABLE:
        raise SystemExit(f"version {wanted} is {row['attributes'].get('appStoreState')} and cannot change")
    version_id = row["id"]
    print(f"version {wanted} ready to edit")

    for language, row in localizations(f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations", texts):
        update("appStoreVersionLocalizations", row, texts[language], f"version {wanted}")
    info = next((row for row in data(f"/v1/apps/{app}/appInfos") or [] if state(row) in EDITABLE), None)
    if info is None:
        raise SystemExit("No app info that can change, so the name and subtitle were not set")
    for language, row in localizations(f"/v1/appInfos/{info['id']}/appInfoLocalizations", app_texts):
        update("appInfoLocalizations", row, app_texts[language], "app info")

    builds = data(f"/v1/builds?filter[app]={app}&filter[preReleaseVersion.version]={wanted}"
                  "&filter[processingState]=VALID&sort=-uploadedDate&limit=1")
    if not builds:
        raise SystemExit(f"No processed build of {wanted} yet. Wait for App Store Connect, then run prepare again.")
    call("PATCH", f"/v1/appStoreVersions/{version_id}/relationships/build",
         {"data": {"type": "builds", "id": builds[0]["id"]}})
    print(f"build {builds[0]['attributes'].get('version')} attached")

    keep_review_contact(version_id, previous)


def keep_review_contact(version_id, previous):
    """The repository is public, so the contact lives only in App Store Connect."""
    if previous is None or data(f"/v1/appStoreVersions/{version_id}/appStoreReviewDetail"):
        return
    old = data(f"/v1/appStoreVersions/{previous['id']}/appStoreReviewDetail")
    if not old:
        print("the version before has no review contact to copy")
        return
    keep = (*CONTACT, "demoAccountRequired", "notes")
    attributes = {name: old["attributes"][name] for name in keep if old["attributes"].get(name) is not None}
    call("POST", "/v1/appStoreReviewDetails", resource(
        "appStoreReviewDetails", attributes,
        {"appStoreVersion": {"type": "appStoreVersions", "id": version_id}}))
    print("review contact and notes copied")


def submit(app):
    wanted = wanted_version()
    row = next((row for row in versions(app) if row["attributes"]["versionString"] == wanted), None)
    if not row or row["attributes"].get("appStoreState") not in EDITABLE:
        raise SystemExit(f"version {wanted} is not waiting to be submitted; run prepare first")
    build = data(f"/v1/appStoreVersions/{row['id']}/build")
    if not build:
        raise SystemExit(f"version {wanted} has no build; run prepare first")
    open_submissions = data(f"/v1/reviewSubmissions?filter[app]={app}&filter[platform]=IOS"
                            "&filter[state]=READY_FOR_REVIEW&limit=1")
    if open_submissions:
        submission = open_submissions[0]["id"]
    else:
        submission = call("POST", "/v1/reviewSubmissions", resource(
            "reviewSubmissions", {"platform": "IOS"}, {"app": {"type": "apps", "id": app}}))["data"]["id"]
    items = data(f"/v1/reviewSubmissions/{submission}/items?include=appStoreVersion&limit=20") or []
    attached = [((item.get("relationships") or {}).get("appStoreVersion") or {}).get("data") for item in items]
    ids = [value["id"] for value in attached if value]
    if items and row["id"] not in ids:
        raise SystemExit("an open review submission holds something else; check App Store Connect")
    if not items:
        call("POST", "/v1/reviewSubmissionItems", resource("reviewSubmissionItems", relationships={
            "reviewSubmission": {"type": "reviewSubmissions", "id": submission},
            "appStoreVersion": {"type": "appStoreVersions", "id": row["id"]}}))
    call("PATCH", f"/v1/reviewSubmissions/{submission}",
         resource("reviewSubmissions", {"submitted": True}, identifier=submission))
    print(f"version {wanted} build {build['attributes'].get('version')} submitted for review")


def release(app):
    """Makes the approved version that waits for a release by hand public. This cannot be undone."""
    waiting = [row for row in versions(app) if state(row) == "PENDING_DEVELOPER_RELEASE"]
    if len(waiting) != 1:
        raise SystemExit(f"{len(waiting)} versions wait for a release by hand; expected 1")
    call("POST", "/v1/appStoreVersionReleaseRequests", resource(
        "appStoreVersionReleaseRequests",
        relationships={"appStoreVersion": {"type": "appStoreVersions", "id": waiting[0]["id"]}}))
    print(f"version {waiting[0]['attributes']['versionString']} released to the App Store")


STEPS = {"status": status, "feedback": feedback, "diff": diff, "prepare": prepare, "promo": promo, "submit": submit, "release": release}

if __name__ == "__main__":
    names = sys.argv[1:] or ["status"]
    unknown = [name for name in names if name not in STEPS]
    if unknown:
        raise SystemExit(f"Unknown step: {', '.join(unknown)}. Steps: {', '.join(STEPS)}")
    app = app_id()
    for name in names:
        print(f"== {name}")
        STEPS[name](app)
