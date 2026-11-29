"""Author the twelve original regional boss relic HUD sigils as native SVGs.

These compact vectors share the game's existing outlined metal/jewel palette.
The separate painted relic portraits are native image_gen PNG outputs.
"""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1] / "assets" / "icons"
DEFS = '''<defs>
<linearGradient id="brass" x2="1" y2="1"><stop stop-color="#fff0b3"/><stop offset=".5" stop-color="#d9a15c"/><stop offset="1" stop-color="#86503a"/></linearGradient>
<linearGradient id="steel" x2="1" y2="1"><stop stop-color="#f3ffef"/><stop offset=".5" stop-color="#9ebfc6"/><stop offset="1" stop-color="#4e778a"/></linearGradient>
<linearGradient id="teal" x2="1" y2="1"><stop stop-color="#d6fff2"/><stop offset=".5" stop-color="#65d6ce"/><stop offset="1" stop-color="#337c9b"/></linearGradient>
<linearGradient id="ivory" x2="1" y2="1"><stop stop-color="#fff8d8"/><stop offset=".5" stop-color="#dfd6b5"/><stop offset="1" stop-color="#a99a84"/></linearGradient>
<linearGradient id="violet" x2="1" y2="1"><stop stop-color="#f1d9ff"/><stop offset=".5" stop-color="#aa87d5"/><stop offset="1" stop-color="#644880"/></linearGradient>
<linearGradient id="jade" x2="1" y2="1"><stop stop-color="#e0f5d8"/><stop offset=".5" stop-color="#83bca3"/><stop offset="1" stop-color="#37786e"/></linearGradient>
<linearGradient id="wood" x2="1" y2="1"><stop stop-color="#e2c69d"/><stop offset=".5" stop-color="#b08764"/><stop offset="1" stop-color="#6e5249"/></linearGradient>
</defs>'''

ICONS = {
    "overrun-flywheel": '''
<path d="m26 5 12 0 2 6 7 3 6-2 7 11-4 5v8l4 4-7 11-7-2-6 4-2 6H26l-2-6-6-4-7 2-7-11 4-5v-7l-4-5 7-11 7 2 6-3Z" fill="url(#brass)"/>
<circle cx="32" cy="32" r="18" fill="#253941"/><circle cx="32" cy="32" r="12" fill="url(#steel)"/>
<path d="M30 15h5v34h-5ZM15 30h34v5H15Z" fill="url(#brass)"/>
<circle cx="32" cy="32" r="7" fill="url(#teal)"/><path d="m43 43 13-3 4 8-10 8-8-3Z" fill="url(#steel)"/><path d="m47 46 8 2-6 5" fill="none" stroke="#d9f5e6"/>
''',
    "wreckseed-dynamo": '''
<path d="M29 10 21 3 12 11l4 16L5 23 3 36l13 10 4 13 12-4 12 4 5-13 12-10-2-13-11 4 3-16-9-8-8 7Z" fill="url(#brass)"/>
<path d="m31 9-11 12 4 19 8 13 8-13 4-19-11-12Z" fill="url(#steel)"/>
<path d="m32 17-9 12 9 17 9-17Z" fill="url(#teal)"/><path d="m32 20 0 21m-10-10-9 5m29-5 9 5" stroke="#edfff2" fill="none"/>
<path d="m15 11 7 11-6 5m33-16-7 11 6 5M18 45l8-4m20 4-8-4" fill="none" stroke="#fff0b3"/>
''',
    "counterweight-gantry": '''
<path d="M6 55 25 8h9L17 55Zm41 0L31 8h9l19 47Z" fill="url(#brass)"/>
<path d="M10 18h44v7H10Z" fill="url(#steel)"/><circle cx="33" cy="18" r="6" fill="url(#teal)"/>
<path d="M33 24v16m14-16v9" stroke="#e6edcf" stroke-width="3"/>
<path d="m23 39 20-3 1 10-20 3Z" fill="url(#brass)"/><path d="m29 48 2 10 7-1-1-10M42 32h10l2 12H40Z" fill="url(#steel)"/>
<path d="M3 56h20m19 0h19" stroke="#d9a15c" stroke-width="4"/><path d="m27 41 12-2" stroke="#fff0b3"/>
''',
    "prism-orrery": '''
<path d="m24 55 5-12h6l5 12Z" fill="url(#brass)"/><path d="M18 57h28" stroke="#d9a15c" stroke-width="5"/>
<ellipse cx="32" cy="27" rx="23" ry="14" fill="none" stroke="#a8c7d0" stroke-width="5" transform="rotate(-31 32 27)"/>
<ellipse cx="32" cy="27" rx="23" ry="14" fill="none" stroke="#d9a15c" stroke-width="4" transform="rotate(49 32 27)"/>
<circle cx="32" cy="27" r="8" fill="url(#ivory)"/>
<path d="m12 18 6-10 6 10-6 9Zm30-9 6-7 5 9-6 8Zm1 32 7-9 7 9-6 10Z" fill="url(#teal)"/>
<path d="m18 11 0 11m29-16 0 9m3 21 0 10" stroke="#edfff5"/>
''',
    "refraction-fork": '''
<path d="M13 5h11v23q0 8 8 8t8-8V5h11v25q0 17-13 20v10H26V50Q13 47 13 30Z" fill="url(#steel)"/>
<path d="m18 3-6 11 6 12 7-12Zm28 0-7 11 7 12 6-12Z" fill="url(#teal)"/>
<path d="M27 48h10v12H27Z" fill="url(#ivory)"/><path d="M25 46h14v6H25Z" fill="url(#brass)"/>
<path d="M18 7v14m28-14v14" stroke="#e9ffef"/><path d="m30 27 3-7 3 7-3 8Z" fill="url(#violet)"/>
''',
    "mercury-casket": '''
<path d="m6 32 27-10 25 10-26 13Z" fill="url(#violet)"/><path d="M6 32v18l26 11V45Zm26 13v16l26-11V32Z" fill="url(#steel)"/>
<path d="M8 29 12 8l24-5 22 10v19L34 22Z" fill="url(#steel)"/>
<path d="m14 12 21-4 17 8v11l-18-8-22 6Z" fill="url(#teal)"/>
<path d="M23 34q0-6 9-14 9 8 9 14a9 7 0 0 1-18 0Z" fill="url(#steel)"/><path d="m28 28-2 6" stroke="#f7fff5" stroke-width="3"/>
<path d="M29 44h7v10h-7ZM8 34v7m48-7v7" fill="url(#brass)"/>
''',
    "processional-standard": '''
<path d="M15 10h5v50h-5Z" fill="url(#brass)"/><path d="m17 1-6 8 6 8 6-8Z" fill="url(#violet)"/>
<path d="M21 12q12-9 31 0l-4 17 8 13q-22-10-35-1Z" fill="url(#ivory)"/>
<path d="M28 9q9-1 17 2l-4 17 6 10q-9-2-19 1Z" fill="url(#violet)"/>
<path d="m27 14 17 0m-17 20h16" fill="none" stroke="#f2cd85" stroke-width="3"/>
<path d="m34 18-5 8 6 6 5-8Z" fill="url(#brass)"/><path d="M8 60h20" stroke="#d9a15c" stroke-width="4"/>
''',
    "threefold-sceptre": '''
<path d="m11 57 24-35 6 5-23 35Z" fill="url(#ivory)"/>
<path d="m28 31 8-12-2-12 6-3 5 12 11-4 5 5-10 9-9 10Z" fill="url(#brass)"/>
<path d="m36 4-4 7 5 8 6-7Zm19 5-6 6 4 8 7-6ZM30 19l-8 4 2 9 9-3Z" fill="url(#violet)"/>
<path d="m21 42 8 6m-13 1 8 6m9-25 9 6" fill="none" stroke="#d9a15c" stroke-width="4"/>
<path d="m36 9 1 5m18 0-1 4m-26 6-1 4" stroke="#f9eaff"/>
''',
    "crown-of-safe-passage": '''
<path d="M8 44 5 15l12 10L32 8l15 17 12-10-3 29Z" fill="url(#brass)"/>
<path d="M13 41V30q0-14 9-14 10 0 10 25 0-25 10-25 9 0 9 14v11" fill="none" stroke="#fff2cf" stroke-width="5"/>
<path d="M8 41q24 7 48 0v12q-24 7-48 0Z" fill="url(#ivory)"/>
<path d="m32 35-7 10 7 11 7-11Z" fill="url(#violet)"/>
<circle cx="15" cy="48" r="3" fill="url(#brass)"/><circle cx="49" cy="48" r="3" fill="url(#brass)"/>
<path d="M12 56q20 5 40 0" stroke="#d9a15c" stroke-width="3" fill="none"/>
''',
    "keelstone-anchor": '''
<path d="M7 42q2-15 18-19 17-7 28 8 10 13-1 23-13 9-33 5Q4 55 7 42Z" fill="#596864"/>
<path d="m12 43 12-13 21 2 8 15-8 7-22 1Z" fill="#7d9185"/>
<circle cx="32" cy="10" r="7" fill="url(#brass)"/><circle cx="32" cy="10" r="3" fill="#253941"/>
<path d="M28 17h8v26q10-1 16-10l-1-8 11 9-3 13-5-6q-7 15-22 18Q17 56 10 41l-5 6-3-13 11-9-1 8q6 9 16 10Z" fill="url(#brass)"/>
<path d="M21 25h22v6H21Z" fill="url(#jade)"/><circle cx="32" cy="48" r="4" fill="url(#ivory)"/>
''',
    "parting-conch": '''
<path d="m7 45 4-15 10-15L34 5l14 3 9 12 3 18-7 14-14 7-19-2Z" fill="url(#jade)"/>
<path d="m10 32 10 2 3-15m0 15 11-4V9m2 24 12-5-4-15" fill="none" stroke="#dcebd0" stroke-width="3"/>
<path d="M55 25q-16-10-26 3-11 14 2 24 10 8 19-1 7-7 1-14-5-5-10-1-3 4 1 6" fill="none" stroke="#f7eedb" stroke-width="7"/>
<path d="M24 37q8-9 17-4 13 7 6 19L30 58 18 50Z" fill="url(#ivory)"/>
<path d="m21 43 9 3 6 9" fill="none" stroke="#b88758" stroke-width="4"/><path d="m27 41 8 6 7-1-6-6Z" fill="url(#teal)"/>
''',
    "ferrymans-oar": '''
<path d="m30 28 23-24 6 6-24 24Z" fill="url(#wood)"/>
<path d="m36 23 6 6m3-15 6 6" stroke="#d9a15c" stroke-width="5"/>
<path d="M35 30q2 12-12 22L4 61 9 42q9-17 22-15Z" fill="url(#jade)"/>
<path d="M32 31 9 56m21-19q-10 0-16 9m11-4-5 10" stroke="#e7f2cf" fill="none"/>
<path d="m26 27 10 4-2 6-11-5Z" fill="url(#brass)"/>
<path d="m49 5 6-3 7 6-2 6-8-1Z" fill="url(#ivory)"/><circle cx="57" cy="7" r="4" fill="url(#ivory)"/>
''',
}


def bake() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    for name, drawing in ICONS.items():
        svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">' + DEFS
        svg += '<g stroke="#253941" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">'
        svg += drawing + '</g></svg>\n'
        ET.fromstring(svg)
        (ROOT / f"{name}.svg").write_text(svg, encoding="utf-8")
    print(f"Authored {len(ICONS)} regional boss relic SVG sigils.")


if __name__ == "__main__":
    bake()
