"""Merula's first website. Since 31 December 2026 the pages live at https://mnapp.pages.dev/merula, with all of Mustafa's apps.

Version 1.0 of the app, and whoever kept the old address, still come here. These pages send them on, to Arabic if that is the language of
their device. The pictures in `assets` stay: the nomination for the App Store and the README show them."""
import pathlib
HERE = pathlib.Path(__file__).parent
NEW = "https://mnapp.pages.dev"

for folder, title, path in (("", "Merula", "/merula"), ("privacy", "Privacy policy | Merula", "/merula/privacy"), ("support", "Help and contact | Merula", "/merula/support")):
    up = "../" if folder else ""
    (HERE / folder).mkdir(exist_ok=True)
    (HERE / folder / "index.html").write_text(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<link rel="canonical" href="{NEW}{path}">
<link rel="icon" href="{up}assets/favicon.png">
<meta name="color-scheme" content="light dark">
<script>location.replace("{NEW}" + (/^ar/.test(navigator.language) ? "/ar" : "") + "{path}")</script>
<noscript><meta http-equiv="refresh" content="0; url={NEW}{path}"></noscript>
<style>body {{ font: 17px/1.6 -apple-system, system-ui, sans-serif; margin: 20vh auto; max-width: 26em; padding: 0 24px; text-align: center }} a {{ color: #8A5200 }} @media (prefers-color-scheme: dark) {{ a {{ color: #FFB200 }} }}</style>
</head>
<body>
<p>This page has moved: <a href="{NEW}{path}">{NEW.removeprefix("https://")}{path}</a></p>
<p lang="ar" dir="rtl">انتقلت هذه الصفحة: <a href="{NEW}/ar{path}" dir="ltr">{NEW.removeprefix("https://")}/ar{path}</a></p>
</body>
</html>
''')
