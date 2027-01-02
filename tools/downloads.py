#!/usr/bin/env python3
"""Read how often each app of the account was downloaded, from App Store Connect. Read only.

The log of this public repository is public, so the report is printed encrypted for REPORT_KEY, an RSA
public key (base64 DER) whose private half stays with whoever asked. Only reports that Apple already
prepares are read; none is requested here.
"""
import base64
import csv
import gzip
import io
import json
import os
import urllib.error
import urllib.request
from collections import Counter

from cryptography.fernet import Fernet
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding

from app_store import API, data, token

lines = []


def first_downloads(request):
    reports = data(f"/v1/analyticsReportRequests/{request}/reports?limit=200") or []
    for report in reports:
        name = report["attributes"]["name"]
        if "Downloads" not in name or "Standard" not in name:
            continue
        days = Counter()
        for instance in data(f"/v1/analyticsReports/{report['id']}/instances?filter[granularity]=DAILY&limit=200") or []:
            for segment in data(f"/v1/analyticsReportInstances/{instance['id']}/segments") or []:
                with urllib.request.urlopen(segment["attributes"]["url"], timeout=60) as response:
                    raw = response.read()
                text = (gzip.decompress(raw) if raw[:2] == b"\x1f\x8b" else raw).decode()
                for row in csv.DictReader(io.StringIO(text), delimiter="\t"):
                    days[row.get("Date"), row.get("Download Type")] += int(float(row.get("Counts") or 0))
        lines.append(f"  {name}: " + json.dumps([[*key, n] for key, n in sorted(days.items(), key=str)]))


def sales_access():
    """Asks for a sales report without a vendor number, to see what App Store Connect says is missing."""
    request = urllib.request.Request(
        API + "/v1/salesReports?filter[frequency]=DAILY&filter[reportSubType]=SUMMARY&filter[reportType]=SALES"
        "&filter[vendorNumber]=0", headers={"Authorization": "Bearer " + token(), "Accept": "application/a-gzip"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return str(response.status)
    except urllib.error.HTTPError as error:
        return f"{error.code} {error.read().decode()[:600]}"


for app in data("/v1/apps?limit=200") or []:
    a = app["attributes"]
    lines.append(f"{a['name']} | {a['bundleId']} | {app['id']}")
    for request in data(f"/v1/apps/{app['id']}/analyticsReportRequests") or []:
        lines.append(f"  reports: {request['attributes']}")
        first_downloads(request["id"])
lines.append("sales reports: " + sales_access())

secret = Fernet.generate_key()
key = serialization.load_der_public_key(base64.b64decode(os.environ["REPORT_KEY"]))
wrapped = key.encrypt(secret, padding.OAEP(padding.MGF1(hashes.SHA256()), hashes.SHA256(), None))
print("REPORT " + base64.b64encode(wrapped).decode() + " " + Fernet(secret).encrypt("\n".join(lines).encode()).decode())
