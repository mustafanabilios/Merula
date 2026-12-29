"""Gathers the UI tests' screenshots from the exported attachments, smaller and with readable names."""
import glob, json, os, re, subprocess


def turn(name, source):
    """A picture taken in landscape can come out standing."""
    size = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", source], capture_output=True, text=True).stdout
    width, height = (int(re.search(rf"pixel{side}: (\d+)", size)[1]) for side in ("Width", "Height"))
    return ["-r", "270"] if name.endswith("-wide") and height > width else []


os.makedirs("shots", exist_ok=True)
for manifest in glob.glob("shots-*/manifest.json"):
    folder = os.path.dirname(manifest)
    for test in json.load(open(manifest)):
        for shot in test.get("attachments", []):
            name = re.sub(r"_\d+_[0-9A-F-]{36}\.\w+$", "", shot.get("suggestedHumanReadableName", shot["exportedFileName"]))
            source = os.path.join(folder, shot["exportedFileName"])
            if source.lower().endswith((".png", ".heic", ".jpg", ".jpeg")) and name.startswith("store-"):
                # Raw material for the App Store pictures: every pixel counts.
                subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "93", *turn(name, source), source, "--out", f"shots/{name}.jpg"], capture_output=True)
            elif source.lower().endswith((".png", ".heic", ".jpg", ".jpeg")) and re.match(r"(iphone|ipad)-", name):
                subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "80", "-Z", "1400", *turn(name, source), source, "--out", f"shots/{name}.jpg"], capture_output=True)
print(sorted(os.listdir("shots")))
