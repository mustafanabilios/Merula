#!/usr/bin/env python3
"""Prepares an App Store build through the App Store Connect API: the app's identifier, a fresh provisioning
profile for the certificate that was imported, and the next build number. Then points the project at them.

Needs ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY, CERT_SERIAL, TEAM_ID, PROFILE_OUT and GITHUB_ENV."""
import base64, json, os, pathlib, re, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

BUNDLE_ID, PROFILE, PROJECT = "com.mustafanabil.sahra", "Sahra App Store CI", pathlib.Path("Sahra.xcodeproj/project.pbxproj")
RELEASE = "5A44000000000000000000B3"


def fail(message):
    print(f"::error::{message}")
    sys.exit(1)


def private_key():
    text = os.environ["ASC_PRIVATE_KEY"].replace("\\n", "\n")
    found = re.search(r"-----BEGIN PRIVATE KEY-----(.*?)-----END PRIVATE KEY-----", text, re.S)
    if not found:
        fail("ASC_PRIVATE_KEY has to be the whole text of the .p8 file")
    body = re.sub(r"\s+", "", found[1])
    return "\n".join(["-----BEGIN PRIVATE KEY-----", *(body[i:i + 64] for i in range(0, len(body), 64)), "-----END PRIVATE KEY-----", ""])


KEY = private_key()
KEY_ID, ISSUER = os.environ["ASC_KEY_ID"].strip(), os.environ["ASC_ISSUER_ID"].strip()
# altool looks for the key here.
folder = pathlib.Path.home() / ".private_keys"
folder.mkdir(exist_ok=True)
(folder / f"AuthKey_{KEY_ID}.p8").write_text(KEY)


def api(method, path, body=None, **query):
    now = int(time.time())
    token = jwt.encode({"iss": ISSUER, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}, KEY, algorithm="ES256", headers={"kid": KEY_ID})
    url = "https://api.appstoreconnect.apple.com/v1/" + path + ("?" + urllib.parse.urlencode(query) if query else "")
    request = urllib.request.Request(url, method=method, data=json.dumps({"data": body}).encode() if body else None,
                                     headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=60) as answer:
            return json.loads(answer.read() or b"{}")
    except urllib.error.HTTPError as problem:
        fail(f"App Store Connect refused {method} {path} ({problem.code}): {problem.read().decode(errors='replace')[:700]}")


def serial(text):
    return text.lower().replace(":", "").lstrip("0")


apps = api("GET", "apps", **{"filter[bundleId]": BUNDLE_ID})["data"]
app = next((a for a in apps if a["attributes"]["bundleId"] == BUNDLE_ID), None)

ids = api("GET", "bundleIds", **{"filter[identifier]": BUNDLE_ID, "limit": 200})["data"]
bundle = next((b for b in ids if b["attributes"]["identifier"] == BUNDLE_ID), None)
if bundle is None:
    bundle = api("POST", "bundleIds", {"type": "bundleIds", "attributes": {"identifier": BUNDLE_ID, "name": "Sahra", "platform": "IOS"}})["data"]
    print(f"Registered {BUNDLE_ID}")
# Barq joins the Wi-Fi link of an Android phone. The App ID has to allow that before a profile can.
allowed = {c["attributes"]["capabilityType"] for c in api("GET", f"bundleIds/{bundle['id']}/bundleIdCapabilities")["data"]}
if "HOT_SPOT" not in allowed:
    api("POST", "bundleIdCapabilities", {"type": "bundleIdCapabilities", "attributes": {"capabilityType": "HOT_SPOT", "settings": []},
                                         "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}}}})
    print("Hotspot is now a capability of the App ID")
if app is None:
    fail(f"One step only a person can do: in App Store Connect choose Apps, +, New App, and pick the bundle ID {BUNDLE_ID}. Then run this again.")

certificate = next((c for c in api("GET", "certificates", limit=200)["data"] if serial(c["attributes"].get("serialNumber") or "") == serial(os.environ["CERT_SERIAL"])), None)
if certificate is None:
    fail("The certificate in DIST_P12_B64 does not belong to the team of this App Store Connect key, or was revoked.")

for old in api("GET", "profiles", **{"filter[name]": PROFILE, "limit": 200})["data"]:
    if old["attributes"]["name"] == PROFILE:
        api("DELETE", f"profiles/{old['id']}")
profile = api("POST", "profiles", {"type": "profiles", "attributes": {"name": PROFILE, "profileType": "IOS_APP_STORE"}, "relationships": {
    "bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
    "certificates": {"data": [{"type": "certificates", "id": certificate["id"]}]}}})["data"]
pathlib.Path(os.environ["PROFILE_OUT"]).write_bytes(base64.b64decode(profile["attributes"]["profileContent"]))

builds = api("GET", "builds", **{"filter[app]": app["id"], "sort": "-uploadedDate", "limit": 50})["data"]
number = max([int(b["attributes"]["version"]) for b in builds if str(b["attributes"].get("version", "")).isdigit()], default=0) + 1

# Only the app itself is signed by hand. Settings on the command line would also reach the packages, which have no profile.
text = PROJECT.read_text()
start = text.index(RELEASE + " /* Release */ = {")
end = text.index("name = Release;", start)
block = text[start:end].replace("CODE_SIGN_STYLE = Automatic;", f'CODE_SIGN_STYLE = Manual;\n\t\t\t\tCODE_SIGN_IDENTITY = "Apple Distribution";\n\t\t\t\tDEVELOPMENT_TEAM = {os.environ["TEAM_ID"]};\n\t\t\t\tPROVISIONING_PROFILE_SPECIFIER = "{PROFILE}";')
if "Manual" not in block:
    fail("The project's signing settings have moved")
PROJECT.write_text(text[:start] + block + text[end:])

with open(os.environ["GITHUB_ENV"], "a") as out:
    out.write(f"BUILD_NUMBER={number}\nPROFILE_NAME={PROFILE}\nBUNDLE_ID={BUNDLE_ID}\n")
print(f"{app['attributes']['name']}: build {number}")
