"""Gathers the UI tests' screenshots from the exported attachments, smaller and with readable names."""
import glob, json, os, re, subprocess
os.makedirs("shots", exist_ok=True)
for manifest in glob.glob("shots-*/manifest.json"):
    folder = os.path.dirname(manifest)
    for test in json.load(open(manifest)):
        for shot in test.get("attachments", []):
            name = re.sub(r"_\d+_[0-9A-F-]{36}\.\w+$", "", shot.get("suggestedHumanReadableName", shot["exportedFileName"]))
            source = os.path.join(folder, shot["exportedFileName"])
            if source.lower().endswith((".png", ".heic", ".jpg", ".jpeg")) and re.match(r"(iphone|ipad)-", name):
                subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "80", "-Z", "1400", source, "--out", f"shots/{name}.jpg"], capture_output=True)
print(sorted(os.listdir("shots")))
