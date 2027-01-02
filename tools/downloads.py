#!/usr/bin/env python3
"""Read how often each app of the account was downloaded, from App Store Connect. Read only.

The log of this public repository is public, so the report is printed encrypted for REPORT_KEY, an RSA
public key (base64 DER) whose private half stays with whoever asked. Only reports that Apple already
prepares are read; none is requested here.
"""
import base64
import csv
import datetime
import gzip
import io
import json
import os
import urllib.error
import urllib.request
from collections import Counter
from concurrent.futures import ThreadPoolExecutor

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


def sales(frequency, date):
    """Rows of one sales report, or why there is none."""
    request = urllib.request.Request(
        f"{API}/v1/salesReports?filter[frequency]={frequency}&filter[reportSubType]=SUMMARY&filter[reportType]=SALES"
        f"&filter[vendorNumber]={os.environ['ASC_VENDOR_NUMBER']}&filter[reportDate]={date}",
        headers={"Authorization": "Bearer " + token(), "Accept": "application/a-gzip"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return list(csv.DictReader(io.StringIO(gzip.decompress(response.read()).decode()), delimiter="\t")), ""
    except urllib.error.HTTPError as error:
        text = error.read().decode()
        if error.code != 404:
            raise SystemExit(f"sales report {frequency} {date}: {error.code}")
        return [], json.loads(text)["errors"][0]["detail"]


def sales_lines():
    """Units of each app, product type and day. Types 1, 1F, 1T and F1 are first-time downloads."""
    today = datetime.date.today()
    asked = [("DAILY", str(today - datetime.timedelta(days=n))) for n in range(1, 365)]
    asked += [("YEARLY", str(today.year - n)) for n in range(1, 6)]
    with ThreadPoolExecutor(6) as pool:
        for (frequency, date), (rows, why) in zip(asked, pool.map(lambda one: sales(*one), asked)):
            units = Counter()
            for row in rows:
                units[row["Title"], row["Apple Identifier"], row["Product Type Identifier"]] += int(float(row["Units"]))
            yield json.dumps([frequency, date, why, [[*key, n] for key, n in sorted(units.items())]])


def seal(text):
    """Prints the text encrypted for REPORT_KEY."""
    secret = Fernet.generate_key()
    key = serialization.load_der_public_key(base64.b64decode(os.environ["REPORT_KEY"]))
    wrapped = key.encrypt(secret, padding.OAEP(padding.MGF1(hashes.SHA256()), hashes.SHA256(), None))
    sealed = base64.b64encode(wrapped).decode() + " " + Fernet(secret).encrypt(gzip.compress(text.encode())).decode()
    # A very long line does not survive in the log of a run.
    for start in range(0, len(sealed), 2000):
        print("REPORT|" + sealed[start:start + 2000] + "|", flush=True)


if __name__ == "__main__":
    for app in data("/v1/apps?limit=200") or []:
        a = app["attributes"]
        lines.append(f"{a['name']} | {a['bundleId']} | {app['id']}")
        for request in data(f"/v1/apps/{app['id']}/analyticsReportRequests") or []:
            lines.append(f"  reports: {request['attributes']}")
            first_downloads(request["id"])
    lines.extend(sales_lines())
    seal("\n".join(lines))
