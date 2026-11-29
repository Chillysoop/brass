"""Author the six-class expansion's original outlined SVG ability illustrations."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets" / "icons"
DEFS = '''<defs>
<linearGradient id="brass" x2="1" y2="1"><stop stop-color="#fff0ae"/><stop offset=".5" stop-color="#dca15b"/><stop offset="1" stop-color="#835438"/></linearGradient>
<linearGradient id="steel" x2="1" y2="1"><stop stop-color="#effaff"/><stop offset=".5" stop-color="#91baca"/><stop offset="1" stop-color="#4b6e82"/></linearGradient>
<linearGradient id="violet" x2="1" y2="1"><stop stop-color="#efe0ff"/><stop offset=".55" stop-color="#ab81d3"/><stop offset="1" stop-color="#5d497c"/></linearGradient>
<linearGradient id="green" x2="0" y2="1"><stop stop-color="#d8ffce"/><stop offset=".5" stop-color="#7fcbb2"/><stop offset="1" stop-color="#397f7c"/></linearGradient>
<linearGradient id="glass" x2="1" y2="1"><stop stop-color="#e6fffc" stop-opacity=".95"/><stop offset=".5" stop-color="#81c8e0" stop-opacity=".85"/><stop offset="1" stop-color="#5681a9" stop-opacity=".9"/></linearGradient>
</defs>'''

ICONS = {
    "fault-cleaver": '''
<path d="m4 51 11-2 7 6 7-5 10 8 3-12 17-1" fill="none" stroke="#cb9962" stroke-width="4"/>
<path d="m17 40 19-27 20-6-8 21-24 20Z" fill="url(#steel)"/>
<path d="m21 43 28-28M34 14l6 7" fill="none" stroke="#f2fbec"/>
<path d="m8 55 11-15 7 6-13 13Z" fill="url(#brass)"/><path d="m12 37 15 13" stroke="#e5b46c" stroke-width="5"/>
<path d="m4 28 10-5m35 17 9-7m-14 20 7 4" stroke="#e8c284"/>''',
    "fracture-driver": '''
<path d="m32 31 23 26-6 5-25-25Z" fill="url(#brass)"/>
<path d="m8 15 17-9 22 20-18 18-21-15Z" fill="url(#steel)"/>
<path d="m8 15 20 14 19-3M28 29l1 15" fill="none" stroke="#e9dfba"/>
<path d="m13 46 10-7 12 8-6 12-12-2Z" fill="#d5a158"/>
<path d="m23 40-3 8 8 3-4 7" fill="none" stroke="#263745" stroke-width="3"/>
<path d="m2 36 9 1M40 8l2 9m8 22 9 1" stroke="#fff1b8" stroke-width="3"/>''',
    "thunder-roll": '''
<path d="M8 40Q5 13 33 8q19-2 25 18M54 39Q43 63 17 52" fill="none" stroke="#c7e7dc" stroke-width="4"/>
<path d="m48 9 10 17-16-2m-20 35-8-8 11-7" fill="url(#brass)"/>
<circle cx="32" cy="33" r="16" fill="url(#steel)"/><circle cx="32" cy="33" r="8" fill="#48636f"/>
<path d="m35 15-13 20h10l-4 17 16-24H33Z" fill="#ffda7f"/>
<path d="m7 56 7-3m36 0 7-7" stroke="#e9b96e" stroke-width="3"/>''',
    "avalanche-maul": '''
<path d="m25 31 22 26 6-5-22-27Z" fill="url(#brass)"/>
<path d="m7 21 9-14 23 1 11 13-14 18-23-2Z" fill="url(#steel)"/>
<path d="m16 7 3 16 20-15M19 23l17 16" fill="none" stroke="#d5d1ae"/>
<path d="m4 44 10-5 7 8-10 6Zm25 8 6-4 7 9-11 3Zm19-18 8-1 4 10-10 3Z" fill="url(#brass)"/>
<path d="m3 58 15-4m22-10 8 6m7-28 5 2" stroke="#fff0b0" stroke-width="3"/>''',
    "twin-hex": '''
<path d="M20 31q10-17 23-1M20 38q13 13 24-1" fill="none" stroke="#95dce1" stroke-width="4"/>
<path d="m4 20 11-9 14 7 2 19-14 12L3 37Z" fill="url(#brass)"/>
<path d="m34 28 13-10 13 9-1 19-13 10-13-10Z" fill="url(#violet)"/>
<path d="m12 23 8-2 3 9-7 8-6-7Zm29 4 8-1 4 10-7 8-7-8Z" fill="#d1f6e8"/>
<path d="m8 7 3-4m37 9 2-6m9 51 1 5" stroke="#e8c7ff"/>''',
    "orbit-lance": '''
<ellipse cx="31" cy="34" rx="25" ry="13" transform="rotate(-29 31 34)" fill="none" stroke="#ba9bde" stroke-width="4"/>
<path d="m12 56 28-35 5 4-28 35Z" fill="url(#brass)"/>
<path d="m35 22 12-16 12-3-2 14-14 13-2-7Z" fill="url(#steel)"/>
<path d="m42 22 12-14" stroke="#e8fdff"/><circle cx="9" cy="40" r="5" fill="url(#violet)"/>
<path d="m39 48 6-4 6 4-6 6Z" fill="#d8bdff"/>''',
    "gravity-exchange": '''
<path d="M8 23Q21 1 47 12l6 6M56 39Q41 62 17 52l-6-6" fill="none" stroke="#a5dbe4" stroke-width="4"/>
<path d="m43 8 11 10-13 1m-20 30-12-5 1 13" fill="url(#brass)"/>
<path d="m8 29 10-5 9 7-1 17-10 4-9-9Z" fill="url(#steel)"/>
<path d="m36 15 10-5 10 6-1 15-10 7-9-8Z" fill="url(#violet)"/>
<path d="m10 35 13 4m17-16 12-3" stroke="#effffc" stroke-width="3"/>
<circle cx="32" cy="34" r="4" fill="#e5beff"/>''',
    "tether-shear": '''
<path d="M5 15q19-12 24 13t29 18M8 52q9-20 23-22T55 8" fill="none" stroke="#b698dc" stroke-width="5"/>
<path d="m15 19 9-7 23 23-7 8Z" fill="url(#steel)"/>
<path d="m19 47-7-9L35 15l8 7Z" fill="url(#brass)"/>
<circle cx="32" cy="30" r="6" fill="#caefe2"/><path d="m28 27 7 7m-7 0 7-7" stroke="#65719a"/>
<path d="m6 5 4 5m45 44 5 4m-5-35 6-1" stroke="#efd4ff" stroke-width="3"/>''',
    "ghost-return": '''
<path d="M47 45Q20 64 9 40q-7-16 9-23" fill="none" stroke="#bb9bdc" stroke-width="5"/>
<path d="m9 16 12-4-2 14" fill="url(#violet)"/>
<path d="m29 39 15-27 13-7-1 17-20 24Z" fill="url(#steel)"/>
<path d="m21 50 9-13 8 8-12 13Z" fill="url(#brass)"/><path d="m23 36 16 12" stroke="#ebd0ff" stroke-width="4"/>
<path d="m39 6-2 14m-10 0-5 12" stroke="#ba8ccf" opacity=".7" stroke-width="3"/>''',
    "horizon-skip": '''
<path d="M5 45q23-37 51-14M10 52q22-23 47-14" fill="none" stroke="#c8b1e8" stroke-width="3"/>
<path d="m23 8 17 3-2 21 13 7 7 10-5 6-25-8-9-10Z" fill="url(#steel)"/>
<path d="m21 28 18 5m-13 4 11 4m-6 6-1 5 22 7 6-5" fill="none" stroke="#edc77f" stroke-width="4"/>
<path d="m14 9 2 13m-8-5 10-3m-12 20 8-2" stroke="#a2e3dd" stroke-width="3"/>''',
    "phase-needle": '''
<path d="M16 44q-9-9 2-23t23-10" fill="none" stroke="#d6b2f0" stroke-width="5"/>
<path d="M23 52q21 1 25-20T36 10" fill="none" stroke="#8ecdd2" stroke-width="3"/>
<path d="m9 53 35-34 16-9-8 17-34 35Z" fill="url(#steel)"/><path d="m19 51 30-29" stroke="#fff5cb"/>
<path d="m6 45 15 14" stroke="#d3a873" stroke-width="5"/>
<path d="m11 10 3 5 6 1-6 2-2 6-2-6-6-2 6-1Z" fill="#d7bded"/>''',
    "mirror-procession": '''
<path d="m3 18 13-7 12 9-2 24-13 8-11-11Z" fill="url(#violet)" opacity=".5"/>
<path d="m19 14 13-7 13 10-2 25-13 10-12-12Z" fill="url(#glass)" opacity=".85"/>
<path d="m36 19 14-7 12 10-1 24-13 12-13-12Z" fill="url(#steel)"/>
<path d="m8 28 10 2m8-7 11 3m6 7 11-2" stroke="#f4d7ff" stroke-width="3"/>
<path d="m10 54 9-2m10 5 10-2" stroke="#b595cf" stroke-width="3"/>''',
    "brass-crescendo": '''
<path d="m5 38 18-12 10 10-20 13Z" fill="url(#brass)"/>
<path d="m23 26 14-6 7-13 13 27-16-3-9 5Z" fill="url(#brass)"/>
<path d="m44 7 13 27-7 4-14-27Z" fill="url(#steel)"/>
<path d="m17 44 9 12 10-2 2-10-5-9" fill="none" stroke="#edc485" stroke-width="6"/>
<path d="m52 11 8-6m-3 15 6-1M37 5l1-4" stroke="#a9e3d7" stroke-width="3"/>''',
    "sustaining-note": '''
<path d="M9 26q5-13 23-17 17 4 23 17l-4 20-19 13-19-13Z" fill="url(#green)"/>
<path d="M25 16v26q-14-5-14 5t17 4q4-2 4-10V23l17 5v-8Z" fill="url(#brass)"/>
<path d="m39 37 7-5 8 4-2 10-9 4-6-6Z" fill="url(#steel)"/>
<path d="m45 35 1 11m-4-6 8 1" stroke="#e2fff4" stroke-width="3"/>''',
    "resonance-bell": '''
<path d="M19 38V26q0-15 13-15t13 15v12l9 8H10Z" fill="url(#brass)"/>
<path d="M13 45h38v6H13Z" fill="url(#steel)"/><path d="M27 51q5 11 11 0" fill="#e6bd74"/>
<circle cx="32" cy="8" r="4" fill="url(#steel)"/><path d="M23 23q0-7 7-8" stroke="#fff4cf" fill="none" stroke-width="3"/>
<path d="M8 19Q1 28 8 36m48-17q7 9 0 17" stroke="#9de3db" fill="none" stroke-width="4"/>''',
    "marching-anthem": '''
<path d="M15 5v54" stroke="#d1a06a" stroke-width="5"/>
<path d="M17 9q14-7 34 1l-2 20q-15-7-32 2Z" fill="url(#green)"/>
<path d="m26 19 9-4 4-5 6 14-7-1-8 4Z" fill="url(#brass)"/>
<path d="m24 41 11-2 3 7-10 2Zm17 9 10-2 4 7-11 3Z" fill="url(#steel)"/>
<path d="m3 36 6 1m-5 8 5 1m45-12 5 3" stroke="#e7cb8d" stroke-width="3"/>''',
    "renewal-dart": '''
<path d="m12 52 17-20 7 7-19 17Z" fill="url(#steel)"/><path d="m9 57 6-6" stroke="#eefcfa" stroke-width="3"/>
<path d="m25 28 15-17 12 11-16 17Z" fill="url(#glass)"/><path d="m28 30 11-11 9 7-12 11Z" fill="url(#green)"/>
<path d="m37 9 7-7 15 14-6 8Z" fill="url(#brass)"/><path d="m22 29 17 15" stroke="#e5b76e" stroke-width="5"/>
<path d="M12 25Q4 12 18 10q8 7 4 15Z" fill="url(#green)"/><path d="m12 15 7 12" stroke="#e3ffb9"/>''',
    "vital-siphon": '''
<path d="M23 8h18v11l8 10v23q-17 12-34 0V29l8-10Z" fill="url(#glass)"/>
<path d="M17 36q15-10 30 0v16q-15 10-30 0Z" fill="url(#green)"/>
<path d="M24 7h16v8H24Z" fill="url(#brass)"/>
<path d="M26 36q-9-7-10 3t16 15q19-14 15-18-6-6-15 2Z" fill="#e0a3b3"/>
<path d="M5 17q1 10 9 12m45-12q0 10-9 13" fill="none" stroke="#b9eed3" stroke-width="4"/>
<path d="m8 23 6 7-9-1m50-5-5 6 9-1" fill="#eaf6bd"/>''',
    "prism-tonic": '''
<path d="M24 5h16v13l15 15-7 22-16 7-16-7-7-22 15-15Z" fill="url(#glass)"/>
<path d="m12 34 20-10 20 10-6 19-14 6-14-6Z" fill="url(#green)"/>
<path d="m32 23 11 14-11 17-11-17Z" fill="url(#violet)"/><path d="m32 23 1 31m-12-17 22 0" stroke="#e6edbd"/>
<path d="M22 7h20v8H22Z" fill="url(#brass)"/><path d="m5 17 3 5m47-9 4 4m-5 30 6-2" stroke="#e6eebd" stroke-width="3"/>''',
    "bloom-flask": '''
<path d="M25 3h14v15l11 12v20q-18 14-36 0V30l11-12Z" fill="url(#glass)"/>
<path d="M17 34q16-8 30 0v15q-15 11-30 0Z" fill="url(#green)"/><path d="M23 5h18v9H23Z" fill="url(#brass)"/>
<path d="M32 34q-10-17-15-6-7 9 9 13-18 2-9 12 8 7 15-7 2 18 13 10 8-8-7-15 17 0 10-10-7-9-16 3Z" fill="#eac0c9"/>
<circle cx="32" cy="41" r="6" fill="#f1d48c"/><path d="m4 39 7-2m43 10 7 3" stroke="#b5e9b6" stroke-width="3"/>''',
    "runic-repeater": '''
<path d="m7 44 20-22 22 7-20 23Z" fill="url(#brass)"/><path d="m11 44 17-16 13 4-15 15Z" fill="url(#steel)"/>
<path d="m8 43-4 11 11 5 11-10" fill="url(#brass)"/>
<path d="m35 23 8-9 7 7-8 9Zm12-13 6-7 7 6-7 8Z" fill="#a6dfec"/>
<path d="m17 35 6 1-2 5 7-1" fill="none" stroke="#92dbe9" stroke-width="3"/>
<path d="m34 48 10-3m0-9 11-3m-40-19 6 4" stroke="#ebcf8d" stroke-width="3"/>''',
    "orbiting-sigil": '''
<ellipse cx="32" cy="33" rx="25" ry="18" transform="rotate(-24 32 33)" fill="none" stroke="#b5dce3" stroke-width="3"/>
<path d="m26 21 11-5 9 15-10 15-14-8Z" fill="url(#brass)"/>
<path d="m32 23 5 4-4 5 6 5-8 2-3-5 3-6Z" fill="#b2ebea"/>
<path d="m5 29 7-6 7 7-6 9-9-3Zm37 18 8-5 9 7-6 10-10-3Zm-6-43 8-2 5 9-8 6-7-5Z" fill="url(#steel)"/>
<path d="m10 29 3 4m35 15 4 4m-13-44 4 4" stroke="#f6e4a8"/>''',
    "keystone-blow": '''
<path d="m27 30 24 23-7 8-24-25Z" fill="url(#brass)"/>
<path d="m5 17 20-12 26 11-9 23-25 1Z" fill="url(#steel)"/>
<path d="m5 17 26 9 20-10M31 26l-5 14" fill="none" stroke="#f0d095"/>
<path d="m14 16 10-5 12 5-9 6Z" fill="#7ab7d7"/><path d="m23 12 1 7m-6-4 10 1" stroke="#e5f9ed"/>
<path d="m4 49 8-4m26 7-6 8m17-17 10 3" stroke="#a4e0e5" stroke-width="3"/>''',
    "lattice-bolt": '''
<path d="m9 44 17-27 26 9-15 26Z" fill="none" stroke="#a1d1df" stroke-width="4"/>
<path d="m13 42 37-14M27 18l9 32m-21-6 20-12" fill="none" stroke="#d5b57d" stroke-width="3"/>
<path d="m3 39 9-7 10 8-8 12-11-6Zm18-28 7-8 10 8-8 12Zm24 8 11-3 6 10-8 10-12-8Zm-17 28 9-7 10 9-9 11-11-4Z" fill="url(#brass)"/>
<path d="m9 39 5 6m12-33 5 1m21 12 4-1m-24 26 6 3" stroke="#b7eff3" stroke-width="3"/>''',
}


def main():
    ROOT.mkdir(exist_ok=True)
    for name, art in ICONS.items():
        svg = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
        svg += DEFS + '<g stroke="#152a35" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">' + art + '</g></svg>\n'
        (ROOT / (name + '.svg')).write_text(svg, encoding='utf-8')
    print(f'Authored {len(ICONS)} distinct original six-class ability SVGs.')


if __name__ == '__main__':
    main()
