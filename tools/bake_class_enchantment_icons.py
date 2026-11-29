"""Original vector equipment sigils for the 24 class-inspired enchantments.

No external art service or downloaded icon set is used. Each silhouette describes
its own mechanic; gradients match the established brass, steel and aether UI.
"""
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1] / "assets" / "icons"
DEFS = '''<defs>
<linearGradient id="gold" x2="1" y2="1"><stop stop-color="#fff0b3"/><stop offset=".5" stop-color="#daa45b"/><stop offset="1" stop-color="#85513c"/></linearGradient>
<linearGradient id="steel" x2="1" y2="1"><stop stop-color="#f3fff1"/><stop offset=".5" stop-color="#aacdd4"/><stop offset="1" stop-color="#517b92"/></linearGradient>
<linearGradient id="aether" x2="1" y2="1"><stop stop-color="#dcfff5"/><stop offset=".5" stop-color="#71dcd5"/><stop offset="1" stop-color="#5178bc"/></linearGradient>
<linearGradient id="rose" x2="1" y2="1"><stop stop-color="#ffe4c7"/><stop offset=".5" stop-color="#ebaaa6"/><stop offset="1" stop-color="#a65785"/></linearGradient>
<linearGradient id="fire" x2="1" y2="1"><stop stop-color="#fff0ab"/><stop offset=".5" stop-color="#f4a45b"/><stop offset="1" stop-color="#c74c67"/></linearGradient>
</defs>'''
ICONS = {
    "oathseal": '<path d="m12 10 18-5 17 7-2 24-16 19-16-20Z" fill="url(#steel)"/><path d="m19 15 11-3 10 4-2 17-9 11-9-12Z" fill="url(#aether)"/><path d="M30 17v18m-7-12 7-4 7 4m-7 12 7-4" fill="none" stroke="#eaffe9" stroke-width="3"/><path d="m41 40 11-4 8 7-3 12-12 5-7-8Z" fill="url(#gold)"/>',
    "ringing_plate": '<path d="m15 18 18-6 16 6-2 20-15 19-16-20Z" fill="url(#gold)"/><path d="m22 23 11-4 9 4-2 13-8 10-9-11Z" fill="url(#steel)"/><path d="M10 18Q2 28 9 39m45-21q9 11 1 22M17 9q15-10 30 1" fill="none" stroke="#9ce6df" stroke-width="4"/>',
    "steadfast": '<path d="m14 10 18-5 17 7-2 24-15 18-17-19Z" fill="url(#steel)"/><path d="m22 16 10-4 10 5-2 16-8 12-9-13Z" fill="url(#aether)"/><path d="M18 52h28l7 9H10Z" fill="url(#gold)"/><path d="m4 25 12 7-12 7m56-14-12 7 12 7" fill="none" stroke="#e9ca83" stroke-width="3"/>',
    "last_plate": '<path d="m8 12 18-6 15 6-2 20-15 18L10 34Z" fill="url(#steel)"/><path d="m25 13-5 12 11 4-10 15" fill="none" stroke="#253941" stroke-width="4"/><path d="M45 34c-10-13-22 0-12 10l12 13 13-13c9-11-3-22-13-10Z" fill="url(#rose)"/><path d="M45 37v13m-6-6h12" stroke="#fff0c9" stroke-width="3"/>',
    "ferric_shards": '<path d="m8 8 23-3 9 18-17 21L7 29Z" fill="url(#steel)"/><path d="m18 8 9 13-9 11m16-17-7 6 6 11" fill="none" stroke="#253941" stroke-width="4"/><path d="m41 31 16-7 3 15-12 8Zm-9 18 12-7 3 15-10 4ZM13 46l12-5-1 16-14-1Z" fill="url(#gold)"/>',
    "split_fault": '<path d="m7 49 18-18 4 4-17 20Z" fill="url(#gold)"/><path d="m17 15 12-9 20 8 8 14-12 9-20-8Z" fill="url(#steel)"/><path d="m34 11-4 9 8 5-5 8" fill="none" stroke="#e9fcf0" stroke-width="3"/><path d="m31 40-7 9 10 2-5 11m15-21 8 9-6 8" fill="none" stroke="#f6bd85" stroke-width="4"/>',
    "clearing_wake": '<path d="m5 52 35-30 4 4L9 57Z" fill="url(#gold)"/><path d="m34 23 8-15 19-5-9 18-13 6Z" fill="url(#steel)"/><path d="M8 25q8-17 25-17M7 25l-4-9m4 9 10-3M37 55q15-2 19-15m0 0 4 8m-4-8-8 3" fill="none" stroke="#9edfd7" stroke-width="4"/>',
    "rallypoint": '<path d="M20 60 31 6l5 1-11 54Z" fill="url(#gold)"/><path d="m33 12 22 1-9 10 5 10-23-4Z" fill="url(#rose)"/><path d="M13 35c-8-9-17 0-9 8l10 10 10-10c8-8-3-17-11-8Z" fill="url(#aether)"/><path d="m34 44 9-4 9 4-1 9-8 8-8-8Z" fill="url(#steel)"/>',
    "parting_edge": '<path d="m4 52 10-10 5 5-10 11Z" fill="url(#rose)"/><path d="m13 41 31-32 16-6-6 16-35 28Z" fill="url(#steel)"/><path d="M23 39 51 11" stroke="#f3fff1" stroke-width="3"/><path d="m34 44 9 3 12-7m-12 7 8 11m-8-11-6 12" fill="none" stroke="#e7b276" stroke-width="4"/>',
    "closing_cut": '<path d="m19 52 31-37 11-6-1 13-35 36Z" fill="url(#steel)"/><path d="m15 48 13 12-5 4-13-12Z" fill="url(#gold)"/><path d="M4 20h28l-8-8m8 8-9 9M4 34h16M6 43h7" fill="none" stroke="#e8aaa8" stroke-width="4"/>',
    "rearward_round": '<path d="M31 8h10v29H31Zm-3 29h16l-3 18H31Z" fill="url(#gold)"/><path d="m32 8 4-6 4 6" fill="url(#steel)"/><path d="M24 24H4m0 0 9-8m-9 8 9 8m34 10h12m-5-7 6 7-6 7" fill="none" stroke="#a7dfeb" stroke-width="4"/>',
    "threading": '<path d="M5 32h51l-9-8m9 8-9 8" fill="none" stroke="#f2cb88" stroke-width="4"/><path d="m12 20 8-5 8 5v24l-8 5-8-5Zm22-5 8-5 8 5v34l-8 5-8-5Z" fill="url(#steel)"/><path d="M14 31h12m10 0h12" stroke="#6bdacd" stroke-width="5"/>',
    "gravemark": '<path d="M11 17q20-21 42 1M9 44q22 19 45-2" fill="none" stroke="#84dbd7" stroke-width="4"/><path d="m13 12-3 8 9-1m34 27 2-8-8 1" fill="none" stroke="#d7eee9" stroke-width="3"/><path d="m23 25 9-16 9 16-9 9Zm-6 13 15-8 15 8-15 17Z" fill="url(#aether)"/><path d="M32 35v14" stroke="#fff0c3" stroke-width="3"/>',
    "reelstep": '<path d="M10 21q23-18 43 5M45 17l9 10-14 1" fill="none" stroke="#8bded9" stroke-width="4"/><path d="m22 30 10 4-2 12 8 7-1 7H15l-2-9 7-7Z" fill="url(#steel)"/><path d="m39 35 13-1-4-6m4 6-4 8M5 43h9" fill="none" stroke="#f0ca84" stroke-width="3"/>',
    "phase_pocket": '<path d="M8 32C8 6 31 4 31 32S8 60 8 32Z" fill="url(#aether)"/><path d="M14 32c0-17 11-17 11 0s-11 18-11 0" fill="#304a65"/><path d="m36 20 10-6 12 8-1 21-11 13-11-15Z" fill="url(#steel)"/><path d="M32 32h13m-9-6-6 6 6 6" fill="none" stroke="#edc480" stroke-width="4"/>',
    "evasive_step": '<path d="m32 5 17 11-3 19-14 9-15-9-3-19Z" fill="url(#aether)"/><path d="m32 13 10 7-3 12-7 5-8-5-3-12Z" fill="#314e65"/><path d="m18 39 11 1-1 11 13 5-3 6H10l-1-8Z" fill="url(#steel)"/><path d="M47 43h13m-6-6 6 6-6 6" fill="none" stroke="#efc585" stroke-width="3"/>',
    "steadfast_note": '<path d="m7 14 18-7 18 7-2 24-17 19L9 37Z" fill="url(#steel)"/><path d="M30 17v23c-10-5-15 7-6 9 6 1 10-3 10-9V22l10 3v-6Z" fill="url(#gold)"/><path d="m53 13 6 11-6 11m0-22v22" fill="none" stroke="#91e5db" stroke-width="4"/>',
    "shelter_chime": '<path d="M18 35V23c0-19 28-19 28 0v12l8 7H10Z" fill="url(#gold)"/><path d="M27 44q5 12 11 0" fill="url(#steel)"/><path d="M7 54q25-14 50 0M9 60h46" fill="none" stroke="#96e9dc" stroke-width="4"/><path d="M22 31V23q1-10 10-11" fill="none" stroke="#fff0c3" stroke-width="3"/>',
    "rescue_dose": '<path d="M17 7h21v8H17Zm4 8h13v10l12 19q5 13-9 15H17Q3 57 9 44l12-19Z" fill="url(#aether)"/><path d="M14 41h26l4 10-8 4H19l-8-4Z" fill="url(#rose)"/><path d="M27 33v16m-7-8h14M46 22h14m-6-6 6 6-6 6" fill="none" stroke="#fff0bd" stroke-width="3"/>',
    "restorative_reserve": '<path d="m16 7 16-4 17 5v44l-17 9-16-9Z" fill="url(#gold)"/><path d="M23 14h18v34l-9 6-9-6Z" fill="url(#aether)"/><path d="M32 22v17m-7-8h14" stroke="#f4fff2" stroke-width="4"/><path d="M6 22V10h7M58 41v13h-7" fill="none" stroke="#d7aaa9" stroke-width="3"/>',
    "prism_rail": '<path d="m17 10 15-5 14 7-5 20-10 12-13-14Z" fill="url(#aether)"/><path d="m17 10 14 14 15-12M31 24v20" fill="none" stroke="#e6fff4" stroke-width="2"/><path d="M6 50 31 25l26 26m-1 0-1-10m1 10-11-1" fill="none" stroke="#f4ce8e" stroke-width="4"/><path d="m4 43 7 7-7 7m46-43 8 8-8 8" fill="url(#steel)"/>',
    "mirror_rune": '<path d="m13 8 20-5 18 8-1 38-19 12-19-13Z" fill="url(#gold)"/><path d="m20 15 13-4 11 5-1 29-12 8-12-9Z" fill="url(#aether)"/><path d="m23 39 17-19m-10 25 11-12" stroke="#ecfff2" stroke-width="3"/><path d="M5 26h14l-5-6m5 6-5 6M46 42h14l-5-6m5 6-5 6" fill="none" stroke="#d3b1ce" stroke-width="3"/>',
    "cinder_crown": '<path d="m9 26 5 23 36 1 6-24-14 11-10-18-10 18Z" fill="url(#gold)"/><path d="M16 20c-10-9 4-13 2-21 12 10 8 18-2 21m16 0c-11-10 6-13 2-20 13 10 8 18-2 20m17 0c-9-9 4-12 3-18 10 7 8 14-3 18" fill="url(#fire)"/><path d="M18 54h28" stroke="#eaa77f" stroke-width="4"/>',
    "phoenix_wake": '<path d="M31 11 26 27 8 17l8 19-12 8 22-2 5 17 9-17 20 3-12-12 8-17-21 11Z" fill="url(#fire)"/><path d="m30 30 3-8 4 9-5 15Z" fill="url(#steel)"/><path d="m8 52 10 5m24 1 12-5M8 7l9 5m31 1 10-7" fill="none" stroke="#f6c980" stroke-width="3"/>',
}

for name, drawing in ICONS.items():
    svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">' + DEFS
    svg += '<g stroke="#253941" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">' + drawing + '</g></svg>\n'
    ET.fromstring(svg)
    (ROOT / f"enchant-{name.replace('_', '-')}.svg").write_text(svg, encoding="utf-8")
print(f"Authored {len(ICONS)} class-enchantment SVG sigils.")
