"""Original vector HUD illustrations for the eight discovery relics and folios."""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1] / "assets" / "icons"
DEFS = '''<defs>
<linearGradient id="brass" x2="1" y2="1"><stop stop-color="#fff0b1"/><stop offset=".5" stop-color="#d8a15e"/><stop offset="1" stop-color="#845339"/></linearGradient>
<linearGradient id="glass" x2="1" y2="1"><stop stop-color="#e5fff6"/><stop offset=".5" stop-color="#8bd6d2"/><stop offset="1" stop-color="#447e97"/></linearGradient>
<linearGradient id="violet" x2="1" y2="1"><stop stop-color="#f1ddff"/><stop offset=".5" stop-color="#b28bdd"/><stop offset="1" stop-color="#665184"/></linearGradient>
<linearGradient id="green" x2="1" y2="1"><stop stop-color="#e1ffd6"/><stop offset=".5" stop-color="#8ed4b0"/><stop offset="1" stop-color="#428a80"/></linearGradient>
<linearGradient id="rose" x2="1" y2="1"><stop stop-color="#ffe8ce"/><stop offset=".5" stop-color="#e3a4b5"/><stop offset="1" stop-color="#9c638c"/></linearGradient>
</defs>'''
ICONS = {
    "wakehook-spool": '''<path d="M25 14v-5h11v7" fill="url(#brass)"/><ellipse cx="27" cy="30" rx="18" ry="20" fill="url(#brass)"/><ellipse cx="27" cy="30" rx="11" ry="13" fill="url(#glass)"/><path d="M15 22q23 5 23 14M15 29q20 4 20 12M27 29q31-8 29 11v8q0 13-12 11-8-1-5-9l5 5" fill="none" stroke="#93dbd7" stroke-width="4"/><circle cx="27" cy="30" r="4" fill="#f7dc99"/><path d="m8 44 8 9m-9-37 7-7" stroke="#efd394"/>''',
    "overflow-lantern": '''<path d="M22 18q-8-14 8-14 17 0 10 14M20 21h23l6 25-8 12H20L12 46Z" fill="url(#brass)"/><path d="m23 26-5 21 6 6h14l5-8-6-19Z" fill="url(#green)"/><path d="M30 48q-9-12 6-16-2 10-6 16M42 22q12-13 14-11-1 12-14 11M45 31q11-4 13-1-4 9-13 1" fill="#cffff0"/><path d="M23 20h15M26 26v22" stroke="#fff0bc"/>''',
    "mercy-distiller": '''<path d="M9 19h14v7q12 17 4 25H7q-7-7 2-25ZM41 32h13v7q9 11 3 18H37q-5-7 4-18Z" fill="url(#glass)"/><path d="M9 19v-7h14v7M41 32v-6h13v6M3 47h29m2 5h26" fill="none" stroke="#d9ae70" stroke-width="4"/><path d="M23 15h10q12 0 14 10" fill="none" stroke="#e1bc79" stroke-width="5"/><path d="M46 15q-7 8 0 11 7-3 0-11Z" fill="url(#rose)"/><path d="m10 34 7-3 7 4-6 8Z" fill="url(#green)"/>''',
    "echo-prism": '''<path d="m31 4 29 51H3Z" fill="none" stroke="#d6ac6f" stroke-width="5"/><path d="m30 13 13 17-11 20-14-19Z" fill="url(#violet)"/><path d="m30 13 2 22 11-5M18 31l14 4" fill="none" stroke="#f4dfff"/><path d="M41 32q17 2 12-12" fill="none" stroke="#b3cbe8" stroke-width="3"/><path d="m53 11 8 10-8 10-7-11Z" fill="url(#glass)"/><circle cx="31" cy="6" r="4" fill="url(#brass)"/>''',
    "palimpsest-seal": '''<path d="M21 7q10-7 16 1l-1 15 9 8-8 10-23-10 5-8Z" fill="url(#brass)"/><path d="m14 31 23 10 7-6-23-11Z" fill="#f3d69c"/><path d="M23 37q12-5 19 6l-1 12-11 6-14-6-2-11Z" fill="url(#violet)"/><path d="m28 43 9 3-5 8-8-5Z" fill="#e7ddff"/><path d="M42 37q10-3 17 7l-1 9-10 5" fill="none" stroke="#95c6e4" stroke-width="3"/>''',
    "cadence-wheel": '''<circle cx="32" cy="32" r="26" fill="url(#brass)"/><circle cx="32" cy="32" r="20" fill="#273d4b"/><path d="M32 14a18 18 0 0 1 16 28L34 34Z" fill="url(#glass)"/><path d="M47 45a18 18 0 0 1-31-4l13-7Z" fill="url(#violet)"/><path d="M15 37a18 18 0 0 1 13-23l2 15Z" fill="url(#green)"/><circle cx="32" cy="32" r="6" fill="#e7fff9"/><path d="M32 5V1m27 29h4M5 30H1m31 29v4" stroke="#f8d68a" stroke-width="3"/>''',
    "breakwater-seed": '''<path d="m31 5 22 10 3 23-24 24L8 38l3-23Z" fill="url(#brass)"/><path d="m31 12 12 12-3 17-10 10-9-13 1-15Z" fill="url(#green)"/><path d="m10 18 14 22 7 20-17-14-6-12Zm44 0L42 41 32 60l19-14 7-12Z" fill="url(#glass)"/><path d="M29 43q-7-17 8-22-1 13-8 22" fill="#e0ffe2"/><path d="m5 9 5 3m43 42 6 3" stroke="#e6cd94"/>''',
    "sanctuary-censer": '''<path d="M31 2v8m-1 4v7M18 23 9 36l9 18h28l9-18-10-13Z" fill="url(#brass)"/><path d="M10 35h44M18 50h27M22 55v5h19v-5" fill="none" stroke="#f3d8a7" stroke-width="3"/><path d="M21 26q-13-10 0-15M37 26q15-8 6-17M28 24q-5-8 3-12" fill="none" stroke="#e2badc" stroke-width="4"/><path d="m25 35-3 7 9 6 9-7-5-6Z" fill="url(#rose)"/>''',
}

for name, tint in [("motion", "glass"), ("restoration", "green"), ("resonance", "violet"), ("cadence", "rose")]:
    ICONS[name + "-folio"] = f'''<path d="M10 7h38l6 6v44H10q-5 0-5-6V13q0-6 5-6Z" fill="#34515a"/>
<path d="M11 7v44h42M11 51q-6 0-6 5m8-39h30m-30 27h30" fill="none" stroke="#e2bc79" stroke-width="3"/>
<path d="m31 18 12 12-12 12-12-12Z" fill="url(#{tint})"/><path d="m31 22 4 8-4 8-4-8Z" fill="#fff4d5"/>'''

for name, drawing in ICONS.items():
    text = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">' + DEFS
    text += '<g stroke="#24333d" stroke-width="2.1" stroke-linejoin="round" stroke-linecap="round">' + drawing + '</g></svg>\n'
    ET.fromstring(text)
    (ROOT / f"{name}.svg").write_text(text, encoding="utf-8")
print(f"Authored {len(ICONS)} discovery relic and folio SVG icons.")
