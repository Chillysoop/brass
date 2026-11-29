"""Original vector emblems for the Warden, Bulwark and Lancer masteries."""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1] / "assets" / "icons"
DEFS = '''<defs>
<linearGradient id="brass" x2="1" y2="1"><stop stop-color="#fff0b3"/><stop offset=".5" stop-color="#d9a15c"/><stop offset="1" stop-color="#86503a"/></linearGradient>
<linearGradient id="steel" x2="1" y2="1"><stop stop-color="#f3ffef"/><stop offset=".5" stop-color="#9ebfc6"/><stop offset="1" stop-color="#4e778a"/></linearGradient>
<linearGradient id="teal" x2="1" y2="1"><stop stop-color="#d6fff2"/><stop offset=".5" stop-color="#65d6ce"/><stop offset="1" stop-color="#337c9b"/></linearGradient>
<linearGradient id="rose" x2="1" y2="1"><stop stop-color="#ffe2ca"/><stop offset=".5" stop-color="#e8a3a0"/><stop offset="1" stop-color="#a5536e"/></linearGradient>
</defs>'''
ICONS = {
    "counterweight": '''<path d="M10 9 28 4l17 7-2 24-16 19L11 35Z" fill="url(#steel)"/><path d="m16 13 12-4 11 5-2 18-10 13-10-13Z" fill="url(#teal)"/><path d="M28 14v23m-8-14h16" stroke="#eafdf1" stroke-width="3"/><path d="M48 16v22m-7-16 14-4M47 36l-7 16 7 8 11-5-1-15Z" fill="url(#brass)"/><path d="m45 43 8 3m-11 5 11 4" stroke="#fff1b7"/>''',
    "shieldcast": '''<path d="m9 10 18-5 15 7-2 23-15 18-15-20Z" fill="url(#brass)"/><path d="m15 14 12-3 9 5-2 16-9 12-9-14Z" fill="url(#teal)"/><path d="m26 19 19 8-13 5Z" fill="#f5fff4"/><path d="m43 9 9 4-2 13 10 7-11 9-1 14-9 4" fill="none" stroke="#88e0d7" stroke-width="4"/><path d="m49 27 11 6-11 9" fill="url(#steel)"/>''',
    "shelter-reprisal": '''<path d="m5 13 16-7 14 8-2 23-14 17L6 36Z" fill="url(#steel)"/><path d="m10 16 10-4 9 5-2 16-8 10-8-11Z" fill="url(#rose)"/><path d="m30 8 16-4 13 9-2 21-13 17-12-18Z" fill="url(#brass)"/><path d="m36 14 10-3 7 5-2 15-7 10-7-12Z" fill="url(#teal)"/><path d="M19 52h24V43l17 12-17 8v-7H19Z" fill="url(#rose)"/>''',
    "wardline": '''<path d="M14 22 32 14l18 8M14 42l18 8 18-8" fill="none" stroke="#a2e8d8" stroke-width="4"/><path d="m3 20 11-4 10 5-1 15-10 12L4 35Zm19-13 10-4 11 5-1 15-10 12-9-13Zm18 14 11-5 10 5-2 15-9 12-9-13Z" fill="url(#brass)"/><path d="m8 23 6-2 5 3-1 10-5 6-5-7Zm19-13 5-2 6 3-1 10-5 6-5-7Zm18 14 6-3 5 3-1 10-5 6-5-7Z" fill="url(#teal)"/><path d="m26 48 6-4 7 4-7 11Z" fill="url(#steel)"/>''',
    "farpoint": '''<path d="M4 49 43 17l4 5L8 55Z" fill="url(#brass)"/><path d="m38 19 5-13 18-5-8 18-11 5Z" fill="url(#steel)"/><path d="m43 17 18-16" stroke="#eafff4" stroke-width="2"/><path d="m12 25 10-8 9 10-10 8Zm20 18 10-9 10 10-11 8Z" fill="url(#teal)"/><path d="m6 38 14-12m12-1 13-11m1 24 11-9" fill="none" stroke="#90ddd9" stroke-width="3"/>''',
    "escort-pennant": '''<path d="M14 59 38 7l4 2-23 52Z" fill="url(#brass)"/><path d="m34 15 11-12 3 17-7 2Z" fill="url(#steel)"/><path d="M37 13q-13-7-21 0l-8 1 7 8-8 10q18-4 24 2l7-15Z" fill="url(#rose)"/><path d="m12 17 17-2m-15 11 13-2" stroke="#f5db9d" stroke-width="3"/><path d="m38 36 9-5 9 5-1 11-8 11-8-10Zm-18 8 7-4 7 4-1 9-6 8-7-9Z" fill="url(#teal)"/><path d="m44 38 3-1 3 2-1 7-3 4-2-5" fill="#edfff0"/>''',
}

for name, drawing in ICONS.items():
    svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">' + DEFS
    svg += '<g stroke="#253941" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">' + drawing + '</g></svg>\n'
    ET.fromstring(svg)
    (ROOT / f"{name}.svg").write_text(svg, encoding="utf-8")
print(f"Authored {len(ICONS)} vanguard mastery SVG emblems.")
