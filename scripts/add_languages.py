"""Puts the texts in scripts/languages into the app's string catalogues, and checks them against the English ones first.

Each file holds one language: the texts in the order of the catalogue, in groups by first letter (#A, #B …), plural forms divided by " | ".
The last group, I2, is the question for the local network. Run it with --write to change the catalogues.
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RESOURCES = f"{ROOT}/Sahra/Resources/"
PLURALS = {"ru": ["one", "few", "many", "other"], "ja": ["other"], "ko": ["other"], "zh-Hans": ["other"]}
LANGUAGES = ["de", "fr", "es", "pt-BR", "ja", "ko", "zh-Hans", "ru"]


def unit(text): return {"stringUnit": {"state": "translated", "value": text}}
def places(text): return sorted(re.findall(r"%(?:\d\$)?(?:lld|@)", text))


def main():
    texts, info = (json.load(open(RESOURCES + name, encoding="utf-8")) for name in ("Localizable.xcstrings", "InfoPlist.xcstrings"))
    strings, problems = texts["strings"], []
    groups = {}
    for key in strings: groups.setdefault(key[0], []).append(key)
    for language in LANGUAGES:
        given, group = {}, None
        for line in open(f"{ROOT}/scripts/languages/{language}.txt", encoding="utf-8").read().split("\n"):
            if line.startswith("#"): group = line[1:]; given[group] = []
            elif line: given[group].append(line)
        info["strings"]["NSLocalNetworkUsageDescription"]["localizations"][language] = unit(given.pop("I2")[0])
        info["strings"]["CFBundleDisplayName"]["localizations"][language] = unit("Merula")
        for group, keys in groups.items():
            values = given.get(group, [])
            if len(values) != len(keys): problems.append(f"{language}: group {group} has {len(values)} texts, not {len(keys)}"); continue
            for key, value in zip(keys, values):
                target = strings[key].setdefault("localizations", {})
                if "variations" in target.get("en", {}):
                    forms, names = [form.strip() for form in value.split(" | ")], PLURALS.get(language, ["one", "other"])
                    if len(forms) != len(names) or any(places(form) != places(key) for form in forms): problems.append(f"{language}: {key} → {value}"); continue
                    target[language] = {"variations": {"plural": {name: unit(form) for name, form in zip(names, forms)}}}
                else:
                    if places(value) != places(key): problems.append(f"{language}: {key} → {value}")
                    target[language] = unit(value)
    if problems: sys.exit("\n".join(problems))
    if "--write" in sys.argv:
        for name, content in (("Localizable.xcstrings", texts), ("InfoPlist.xcstrings", info)):
            json.dump(content, open(RESOURCES + name, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{len(strings)} texts in {len(LANGUAGES) + 2} languages")


if __name__ == "__main__": main()
