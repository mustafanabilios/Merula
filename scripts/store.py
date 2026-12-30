#!/usr/bin/env python3
"""Fills the App Store page from the folder `store`: texts, categories, age rating, review notes, screenshots, and the newest build.

    store.py check   reads and compares, changes nothing
    store.py fill    writes the draft. It never submits anything for review and never touches prices, agreements or contact details.

Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY. Before writing, the present texts are saved to $BACKUP."""
import hashlib, json, os, pathlib, re, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

ROOT = pathlib.Path(__file__).resolve().parent.parent / "store"
LIST = json.loads((ROOT / "listing.json").read_text())
FILL = sys.argv[1:] == ["fill"]
OPEN = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
# Folder in store/screenshots/<language>: Apple's name for the place. iPhone Duo is not in Apple's reference yet, but accepted.
PLACES = {"iphone": "APP_IPHONE_61", "duo": "APP_IPHONE_DUO", "ipad": "APP_IPAD_PRO_3GEN_129"}
notes, trouble = [], []


def key():
    text = os.environ["ASC_PRIVATE_KEY"].replace("\\n", "\n")
    body = re.sub(r"\s+", "", re.search(r"-----BEGIN PRIVATE KEY-----(.*?)-----END PRIVATE KEY-----", text, re.S)[1])
    return "\n".join(["-----BEGIN PRIVATE KEY-----", *(body[i:i + 64] for i in range(0, len(body), 64)), "-----END PRIVATE KEY-----", ""])


KEY, KEY_ID, ISSUER = key(), os.environ["ASC_KEY_ID"].strip(), os.environ["ASC_ISSUER_ID"].strip()


class Refused(Exception):
    pass


def api(method, path, body=None, **query):
    if method != "GET" and not FILL:
        raise SystemExit(f"check must not write: {method} {path}")
    now = int(time.time())
    token = jwt.encode({"iss": ISSUER, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}, KEY, algorithm="ES256", headers={"kid": KEY_ID})
    url = path if path.startswith("https") else "https://api.appstoreconnect.apple.com/v1/" + path + ("?" + urllib.parse.urlencode(query) if query else "")
    request = urllib.request.Request(url, method=method, data=json.dumps({"data": body}).encode() if body is not None else None,
                                     headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=90) as answer:
                return json.loads(answer.read() or b"{}")
        except urllib.error.HTTPError as problem:
            text = problem.read().decode(errors="replace")
            if problem.code in (429, 500, 502, 503) and attempt < 3:
                time.sleep(6 * (attempt + 1))
                continue
            try:
                text = "; ".join(e.get("detail") or e.get("title", "") for e in json.loads(text)["errors"])
            except Exception:
                pass
            raise Refused(f"{method} {path.split('?')[0]} ({problem.code}): {text[:600]}")


def attempt(what, action):
    try:
        result = action()
        notes.append(f"✓ {what}")
        return result
    except Refused as problem:
        trouble.append(f"{what}: {problem}")


def patch(kind, id, attributes=None, relationships=None):
    body = {"type": kind, "id": id}
    if attributes:
        body["attributes"] = attributes
    if relationships:
        body["relationships"] = relationships
    return api("PATCH", f"{kind}/{id}", body)


def create(kind, attributes, **owners):
    return api("POST", kind, {"type": kind, "attributes": attributes, "relationships": {k: {"data": {"type": t, "id": i}} for k, (t, i) in owners.items()}})["data"]


app = next((a for a in api("GET", "apps", **{"filter[bundleId]": LIST["bundleId"]})["data"] if a["attributes"]["bundleId"] == LIST["bundleId"]), None)
if app is None:
    raise SystemExit("::error::This app does not exist in App Store Connect yet")
print("App:", app["attributes"]["name"], "| main language:", app["attributes"]["primaryLocale"], "| SKU:", app["attributes"]["sku"])

versions = api("GET", f"apps/{app['id']}/appStoreVersions", **{"filter[platform]": "IOS", "limit": 20})["data"]
for v in versions:
    print("Version", v["attributes"]["versionString"], v["attributes"].get("appStoreState"), "| release:", v["attributes"].get("releaseType"))
version = next((v for v in versions if v["attributes"].get("appStoreState") in OPEN), None)
builds = api("GET", "builds", **{"filter[app]": app["id"], "sort": "-uploadedDate", "limit": 10, "include": "preReleaseVersion"})
trains = {i["id"]: i["attributes"]["version"] for i in builds.get("included", []) if i["type"] == "preReleaseVersions"}
for b in builds["data"]:
    b["train"] = trains.get(((b["relationships"].get("preReleaseVersion") or {}).get("data") or {}).get("id"))
    print(f"Build {b['train']} ({b['attributes']['version']})", b["attributes"]["processingState"], b["attributes"]["uploadedDate"], "| minimum iOS", b["attributes"].get("minOsVersion"), "| encryption answered:", b["attributes"].get("usesNonExemptEncryption"))

infos = api("GET", f"apps/{app['id']}/appInfos")["data"]
info = next((i for i in infos if i["attributes"].get("appStoreState") in OPEN or i["attributes"].get("state") in OPEN), infos[0])
names = {x["attributes"]["locale"]: x for x in api("GET", f"appInfos/{info['id']}/appInfoLocalizations")["data"]}
texts = {x["attributes"]["locale"]: x for x in api("GET", f"appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]} if version else {}
rating = api("GET", f"appInfos/{info['id']}/ageRatingDeclaration")["data"]
backup = {"app": app["attributes"], "names": {k: v["attributes"] for k, v in names.items()}, "texts": {k: v["attributes"] for k, v in texts.items()}, "rating": rating["attributes"]}
if os.environ.get("BACKUP"):
    pathlib.Path(os.environ["BACKUP"]).write_text(json.dumps(backup, ensure_ascii=False, indent=1))
print("Names:", {k: v["attributes"]["name"] for k, v in names.items()})
print("Age rating still open:", [k for k, v in rating["attributes"].items() if v is None])
for locale, item in texts.items():
    sets = api("GET", f"appStoreVersionLocalizations/{item['id']}/appScreenshotSets", include="appScreenshots", limit=50)
    print("Screenshots", locale, {s["attributes"]["screenshotDisplayType"]: len(s["relationships"]["appScreenshots"]["data"]) for s in sets["data"]})
def probe():
    library = api("GET", f"apps/{app['id']}/assetLibrary")
    print("LIBRARY", json.dumps(library)[:1500])
    print("REFDATA", json.dumps(api("GET", "appAssetLibraryRefData"))[:9000])
    print("IMAGES", json.dumps(api("GET", f"appAssetLibraries/{library['data']['id']}/images"))[:3000])
for look in (probe, lambda: print("NOMINATIONS", json.dumps(api("GET", "nominations", **{"filter[state]": "DRAFT,SUBMITTED", "limit": 50}))[:4000])):
    try:
        look()
    except Refused as problem:
        print("PROBE", problem)
if not FILL:
    raise SystemExit(0)

# MARK: Version, names, texts

if version is None:
    version = create("appStoreVersions", {"platform": "IOS", "versionString": LIST["version"]}, app=("apps", app["id"]))
    texts = {x["attributes"]["locale"]: x for x in api("GET", f"appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]}
attempt("version and copyright", lambda: patch("appStoreVersions", version["id"], {"versionString": LIST["version"], "copyright": LIST["copyright"]}))
attempt("categories", lambda: patch("appInfos", info["id"], relationships={
    "primaryCategory": {"data": {"type": "appCategories", "id": LIST["primaryCategory"]}}, "secondaryCategory": {"data": {"type": "appCategories", "id": LIST["secondaryCategory"]}}}))

for locale, words in LIST["locales"].items():
    def name(locale=locale, words=words):
        values = {"name": words["name"], "subtitle": words["subtitle"], "privacyPolicyUrl": LIST["urls"]["privacy"]}
        if locale in names:
            return patch("appInfoLocalizations", names[locale]["id"], values)
        return create("appInfoLocalizations", {"locale": locale, **values}, appInfo=("appInfos", info["id"]))
    attempt(f"name, subtitle and privacy address, {locale}", name)

    def text(locale=locale, words=words):
        values = {k: words[k] for k in ("description", "keywords", "promotionalText")} | {"supportUrl": LIST["urls"]["support"], "marketingUrl": LIST["urls"]["marketing"]}
        # A new language for the name brings its page along.
        texts.update({x["attributes"]["locale"]: x for x in api("GET", f"appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]})
        if locale in texts:
            patch("appStoreVersionLocalizations", texts[locale]["id"], values)
        else:
            texts[locale] = create("appStoreVersionLocalizations", {"locale": locale, **values}, appStoreVersion=("appStoreVersions", version["id"]))
    attempt(f"description, keywords and addresses, {locale}", text)

# MARK: Age rating: answers only what is still open, and everything with "none" or "no". A player for one's own files contains nothing itself.

def rate():
    levels = {"alcoholTobaccoOrDrugUseOrReferences", "contests", "gamblingSimulated", "gunsOrOtherWeapons", "horrorOrFearThemes", "matureOrSuggestiveThemes", "medicalOrTreatmentInformation",
              "profanityOrCrudeHumor", "sexualContentGraphicAndNudity", "sexualContentOrNudity", "violenceCartoonOrFantasy", "violenceRealistic", "violenceRealisticProlongedGraphicOrSadistic"}
    no = {"advertising", "ageAssurance", "datingAndRelationships", "gambling", "healthOrWellnessTopics", "lootBox", "messagingAndChat", "parentalControls", "sharedLocation",
          "socialMedia", "socialMediaAgeRestricted", "unrestrictedWebAccess", "userGeneratedContent"}
    # Not questions, or only for apps made for children.
    skipped = {"kidsAgeBand", "ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride", "developerAgeRatingInfoUrl", "gracRatingClassificationNumber"}
    still_open = {k for k, v in rating["attributes"].items() if v is None} - skipped
    values = {k: "NONE" if k in levels else False for k in still_open & (levels | no)}
    if still_open - levels - no:
        trouble.append("New age rating questions, please answer them yourself: " + ", ".join(sorted(still_open - levels - no)))
    if values:
        patch("ageRatingDeclarations", rating["id"], values)


attempt("age rating questions", rate)

def review():
    try:
        detail = api("GET", f"appStoreVersions/{version['id']}/appStoreReviewDetail")["data"]
    except Refused:
        detail = None
    values = {"notes": LIST["reviewNotes"], "demoAccountRequired": False}
    if detail:
        # Apple wants the contact together with every change, so notes that are already right stay untouched.
        if detail["attributes"].get("notes") != values["notes"]:
            patch("appStoreReviewDetails", detail["id"], values)
        missing = [k for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail") if not detail["attributes"].get(k)]
    else:
        create("appStoreReviewDetails", values, appStoreVersion=("appStoreVersions", version["id"]))
        missing = ["name", "phone", "email"]
    if missing:
        trouble.append("Only you can fill these in, under App Review Information: " + ", ".join(missing))


attempt("notes for App Review", review)

# MARK: Screenshots

def upload(set_id, file):
    data = file.read_bytes()
    shot = create("appScreenshots", {"fileName": file.name, "fileSize": len(data)}, appScreenshotSet=("appScreenshotSets", set_id))
    for part in shot["attributes"]["uploadOperations"]:
        request = urllib.request.Request(part["url"], method=part["method"], data=data[part["offset"]:part["offset"] + part["length"]], headers={h["name"]: h["value"] for h in part["requestHeaders"]})
        urllib.request.urlopen(request, timeout=180).read()
    patch("appScreenshots", shot["id"], {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()})
    return shot["id"]


def pictures(locale, folder, place):
    files = sorted((ROOT / "screenshots" / locale / folder).glob("*.[jp][pn]g"))
    if not files or locale not in texts:
        return
    owner = texts[locale]["id"]
    sets = {s["attributes"]["screenshotDisplayType"]: s for s in api("GET", f"appStoreVersionLocalizations/{owner}/appScreenshotSets", limit=50)["data"]}
    if place in sets:
        present = api("GET", f"appScreenshotSets/{sets[place]['id']}/appScreenshots", limit=50)["data"]
        if [p["attributes"].get("sourceFileChecksum") for p in present] == [hashlib.md5(f.read_bytes()).hexdigest() for f in files]:
            return
        for old in present:
            api("DELETE", f"appScreenshots/{old['id']}")
        target = sets[place]["id"]
    else:
        target = create("appScreenshotSets", {"screenshotDisplayType": place}, appStoreVersionLocalization=("appStoreVersionLocalizations", owner))["id"]
    for shot in [upload(target, f) for f in files]:
        for _ in range(60):
            state = api("GET", f"appScreenshots/{shot}")["data"]["attributes"]["assetDeliveryState"]
            if state["state"] in ("COMPLETE", "FAILED"):
                break
            time.sleep(4)
        if state["state"] != "COMPLETE":
            raise Refused(f"{locale} {folder}: {state}")


for locale in LIST["locales"]:
    for folder, place in PLACES.items():
        if (ROOT / "screenshots" / locale / folder).is_dir():
            attempt(f"screenshots, {locale}, {folder}", lambda l=locale, f=folder, p=place: pictures(l, f, p))

# MARK: Build

ready = next((b for b in builds["data"] if b["train"] == LIST["version"] and b["attributes"]["processingState"] == "VALID" and int(b["attributes"]["version"]) >= LIST["firstBuild"]), None)
if ready:
    attempt(f"build {ready['attributes']['version']} chosen", lambda: api("PATCH", f"appStoreVersions/{version['id']}/relationships/build", {"type": "builds", "id": ready["id"]}))
else:
    trouble.append(f"No processed build {LIST['version']} ({LIST['firstBuild']}) or later yet. Run this again once TestFlight shows it.")

print("\n".join(notes))
summary = os.environ.get("GITHUB_STEP_SUMMARY")
if summary:
    pathlib.Path(summary).write_text("\n".join(["## App Store page", *("- " + n for n in notes), "", "### Still open", *("- " + t for t in trouble or ["nothing"])]))
for problem in trouble:
    print(f"::warning::{problem}")
