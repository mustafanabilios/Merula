#!/usr/bin/env python3
"""The app's texts. The two string catalogues are the only source; English is the key.

  strings.py check              every text exists in all ten languages, with the same places for numbers and names
  strings.py add texts.json     adds or replaces texts: {"English": {"ar": "…", "de": "…", …}}; "@InfoPlist" holds the ones for Info.plist
"""
import json
import pathlib
import re
import sys

RESOURCES = pathlib.Path(__file__).resolve().parents[1] / "Sahra/Resources"
FILES = {"app": RESOURCES / "Localizable.xcstrings", "@InfoPlist": RESOURCES / "InfoPlist.xcstrings"}
LANGUAGES = ["ar", "de", "fr", "es", "pt-BR", "ja", "ko", "zh-Hans", "ru"]
PLACE = re.compile(r"%(?:\d\$)?(?:lld|d|@)")


def places(text): return sorted(re.sub(r"\d\$", "", place) for place in PLACE.findall(text))
def load(path): return json.loads(path.read_text(encoding="utf-8"))
def save(path, table): path.write_text(json.dumps(table, ensure_ascii=False, indent=1), encoding="utf-8")


def values(entry):
    """Every wording of one text in one language: one, or one for each plural form."""
    if "stringUnit" in entry:
        return [entry["stringUnit"]["value"]]
    return [form["stringUnit"]["value"] for form in entry["variations"]["plural"].values()]


def check():
    problems = []
    for name, path in FILES.items():
        for key, text in load(path)["strings"].items():
            found = text.get("localizations", {})
            for language in LANGUAGES + (["en"] if name == "@InfoPlist" else []):
                if language not in found:
                    problems.append(f"{language}: missing {key!r}")
                elif name == "app":
                    for value in values(found[language]):
                        plural = "variations" in found[language]
                        if not value.strip() or places(value) != places(key) and not (plural and not places(value)):
                            problems.append(f"{language}: {key!r} → {value!r}")
    print("\n".join(problems) or f"✓ {len(load(FILES['app'])['strings'])} texts in {len(LANGUAGES) + 1} languages")
    return not problems


def add(path):
    new = load(pathlib.Path(path))
    for name, target in FILES.items():
        texts = new.pop(name, None) if name != "app" else {k: v for k, v in new.items() if not k.startswith("@")}
        if not texts:
            continue
        table = load(target)
        for key, languages in texts.items():
            table["strings"][key] = {"localizations": {language: {"stringUnit": {"state": "translated", "value": value}} for language, value in languages.items()}}
        save(target, table)
    return check()


sys.exit(0 if (add(sys.argv[2]) if sys.argv[1] == "add" else check()) else 1)
