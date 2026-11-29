# Brass & Aether

The Windows playtest includes Easy, Medium, and Hard expeditions in Brass Frontier, Glass Foundry, Crown Relay, and Moonwreck Docks, plus a separate practice arena. Open `project.godot` in Godot 4.7.2 and press F5.

## Playtest

From the title screen, choose **New Expedition**, select **Brass Frontier**, and start on **Easy** to draft a hero, relic, and starting tile. You can enter an optional seed on the difficulty screen. Win the opening fight, pick rewards, then travel a seeded route through battles, elites, shops, events, and a rest site. Health, relics, gold, and tile layouts carry between stops. The game saves between fights and after loadout changes. **Continue** picks up from the saved checkpoint.

**New Expedition** starts a run with the active slot's unlocks and Aether Marks. **Save Slots** switches among three independent profiles. Choose **Reset Save Slot** on an occupied slot to clear its progress and start a fresh Brass Frontier Easy expedition. Earlier saves open in Slot 1.

Each class has its own combat reward deck. Use **View class deck** on a hero or recruit card to inspect each tile and the class's signature Uncommon. After the victory animation, click a reward to equip it on its hero's timeline when it fits, or put it in shared storage otherwise. You can also drag rewards into position. Rewards resolve for each hero in party order. Rerolls start at 5 gold and double in price with each use until the next act. The expedition saves after each pick. After choosing a recruit, the run seed offers two starting kits from their class. Warden, Bulwark and Lancer have three kits; the other nine classes have four. Choose one to put both tiles on the new hero's timeline. Saved earlier kit choices keep their original IDs and tile order.

Warden, Bulwark, Lancer, and Duelist each replace four shared Commons with four exclusive ability roots while retaining a 20-Common deck. Warden/Bulwark now share 6 roots instead of 14. With Duelist's additional sword school below, Lancer/Duelist share 4 instead of 13. Their existing Uncommon cards and original starter choices remain available.

| Class | New Common roots | Combat identity |
| --- | --- | --- |
| Warden | Rivet Rebuke, Shieldwheel, Gatecrash, Oathstrike | Shield strikes, answers to blocked hits, knockback, and openings for another attack. |
| Bulwark | Shelter Blow, Bastion Pulse, Guardian Hook, Citadel Step | Ally protection, wards, interception, and advancing with shared Guard. |
| Lancer | Running Lance, Vaulting Spear, Turning Spear, Banner Pierce | Movement-powered thrusts, curved approaches, return charges, and sweeping a charge path. |
| Duelist | Measured Cut, Pursuit Point, Dueling Flourish, Victor's Feint | Sustained focus, precise approaches, surrounding blade sweeps, and carrying a finishing blow into a new duel. |

These sixteen roots have 144 forms in total: each uses the shared **1–2–2–2–2** forge structure from Common through Legendary. Each rarity introduces or changes a combat rule, and either path remains available at the next rarity. Existing owned tiles from the earlier decks remain usable in saved runs.

Duelist's samurai-inspired **Ronin** archetype adds eight more sword families: **Reed Cut**, **Crossed Steel**, **Crescent Cut**, **Windstep Cut**, **Counterdraw**, **Still Moon**, **Petal Storm**, and **Moonfall**. They replace eight generic draft roots, keeping the deck at twenty Commons and preserving saved equipment. Their 72 forms include quick cuts, genuine multi-cut flurries, dash-through cleaves, counters, and long prepared finishers. Every upgrade tier adds or changes a combat rule, with both paths open at each rarity. Reed Cut and Windstep Cut join the rotating Medium/Hard starter options; the original starters remain available.

All cuts in a flurry resolve at the tile's exact right edge. The first cut receives class, critical, mastery, and relic bonuses; later cuts deal their listed fixed damage and stop when the target falls. Tile sword icons show the full base damage, with a breakdown on hover and in the ability description. Dedicated katana icons and steel-white/crimson textured slash effects distinguish the sword school.

Ronin techniques now select five new physical Sprite Fusion katana actions: quick cut, flurry, overhead cleave, counter, and draw attack. Each uses a reviewed starting pose and per-frame hand/blade anchors. Wider tiles stretch preparation across their full width; release stays at the exact right edge. A shorter flurry variant follows early kills, and Duelist holds a katana-ready stance after a Ronin cast. Existing movement, hit reactions, defeats, other classes, and ordinary Duelist attacks keep their established clips.

Starshot adds **Ricochet Round**, **Comet Fan**, **Slipstream Volley**, and **Killshot**. Rounds bounce between different targets, fan into nearby foes, fire a burst before retreating, or gain a fixed follow-up on a critical hit. Cinder Mage adds **Cinder Dash**, **Ember Chain**, **Furnace Orb**, and **Pyreheart**: rush through an enemy, chain ignitions, launch a burning blast, or build a larger impact from already burning enemies. Existing Burn remains active. These eight exclusive families replace eight shared draft roots and provide 72 forms, each with meaningful effects through the same **1–2–2–2–2** forge structure. Starshot retains twenty Commons and Cinder Mage retains twenty-one, including Sear; owned equipment from older decks remains usable.

Four new Sprite Fusion body actions support aimed and burst fire, an advancing flame attack, and a raised-orb cast, with per-frame weapon and palm anchors. Family-specific textured effects follow the actual contacts. Remaining volley visuals and sound stop when the target falls; its sword value shows the complete base burst damage, with a round-by-round breakdown on hover. Only the first round rolls criticals or receives primary-hit bonuses. New class-exclusive tiles carry their class-of-origin badge in storage.

Combat now has original synthesized sound for shots, slashes, fire, impacts, Guard, criticals, healing, and movement. Wide abilities build a cancellable preparation cue, then release at the real tile endpoint. Sound follows simulation events, so repeating a render or seeking does not repeat hits. A bounded voice pool and fixed pitch keep three-hero battles controlled at 3× speed. **Combat sound** and a volume slider live in the existing top-right game menu; the preference is saved separately from expedition slots. Rebuild the original WAV instruments with `python tools/bake_combat_audio.py`; asset recipes and source measurements are in [audio provenance](assets/audio/provenance.json).

Breaker, Hexwright, Wayfarer, Cantor, Apothecary and Rune Smith each add four exclusive Common families, replacing four shared roots. Their **216 forms** use the same **1–2–2–2–2** forge: every tier adds or changes a rule, and either next-tier path remains available. Each class also gains two alternate starters, two masteries, and a fourth recruit kit. Original starters, kits, mastery IDs and saved owned tiles remain usable. Five of these classes retain twenty Commons; Breaker now has twenty-one after the defensive-access addition below.

| Class | New families | Build possibilities | Recruit kit |
| --- | --- | --- | --- |
| Breaker | Fault Cleaver, Fracture Driver, Thunder Roll, Avalanche Maul | Cleave actual travel paths, bank broken enemy Guard, move enemies and punish the arena edge. | Earthshaker |
| Hexwright | Twin Hex, Orbit Lance, Gravity Exchange, Tether Shear | Link separate targets, sidestep through a firing route, exchange enemy positions and cut a tether. | Threadweaver |
| Wayfarer | Ghost Return, Horizon Skip, Phase Needle, Mirror Procession | Return from a blink, carry travelled distance into a later hit, alternate attack sides and blink between targets. | Veilrunner |
| Cantor | Brass Crescendo, Sustaining Note, Resonance Bell, Marching Anthem | Coordinate different heroes, pass healing notes, bank absorbed Guard and extend later attacks' reach. | Resonant |
| Apothecary | Renewal Dart, Vital Siphon, Prism Tonic, Bloom Flask | Turn unused healing into damage or Guard, heal from actual damage, triage the party and bloom around an impact. | Physician |
| Rune Smith | Runic Repeater, Orbiting Sigil, Keystone Blow, Lattice Bolt | Echo an earlier strike, install limited sparks, combine different tile widths and detonate marks with later wide attacks. | Glyphwright |

Twelve new native Sprite Fusion body actions use 138 reviewed frames with per-frame hand and weapon anchors. Twenty-four original SVG icons and textured effect families distinguish the new tiles. Primary hits and fixed follow-ups land at the tile's exact right edge; stored links, notes and marks respond at the later triggering tile's edge. They retain their original source credit without replaying a body action or weapon-release sound. Thirteen original synthesized instruments expand combat audio to thirty-six. Rebuild the new vector icons with `python tools/bake_six_class_icons.py`.

At **3×**, brief positive Guard and healing gains combine by recipient to reduce number clutter. Damage, critical hits, blocked hits and Guard absorption remain separate. The totals still match combat stats, and 1×/2× feedback is unchanged. Map environmental work remains paused.

The Aether Chart now has **Foundations**, **Relic Folios**, and **Enchantments** tabs. Relic folios unlock eight new shared relics in pairs, adding them to future starter drafts, shops and elite rewards. These are independent content purchases using earned Marks, with no stat-upgrade prerequisite. Purchases remain available only between expeditions. Hover or focus a folio to inspect its complete rules before spending Marks.

| Folio | Marks | Relics |
| --- | --- | --- |
| Motion | 10 | **Wakehook Spool** pulls another foe toward an enemy you recently displaced. **Breakwater Seed** turns actual stripped enemy Guard into nearby healing. |
| Restoration | 10 | **Overflow Lantern** turns surplus tile healing into temporary reach. **Mercy Distiller** relays part of actual healing to a different injured hero. |
| Resonance | 12 | **Echo Prism** forks damage from eligible stored effects. **Palimpsest Seal** passes a phantom mark after a primary kill of a marked or linked foe. |
| Cadence | 12 | **Cadence Wheel** rewards completing three different tile widths with a later extra strike. **Sanctuary Censer** lets a non-damaging tile prime a later splash. |

Relic effects use actual movement, healing and damage, with finite charges and per-loop limits. Their extra strikes cannot crit or trigger themselves. Stored effects keep their source tile's combat-stat credit; relic flourishes do not restart weapon or body animations. Eight original painted portraits, eight HUD illustrations and four folio icons distinguish them. The portrait prompts and built-in imagegen provenance are in [discovery art provenance](assets/relics/discovery-portraits-provenance.json), including its linked four-portrait supplement.

Breaker can now find **Iron Vow** in its Common deck and rotating alternate starter options. It grants Guard while attacking, giving the class a defensive direction before finding higher-rarity equipment. All twenty earlier Commons, saved items and starter/recruit kit IDs remain available. Class passives and baseline health were not changed.

Ordinary random drafts favor different same-tier trees and avoid immediately repeating unowned choices when eligible alternatives exist. Higher-tier rewards from an owned tree and third-copy opportunities remain available. Paid rerolls avoid charging for an unchanged lone-owned card when alternatives exist; held-pair third copies remain eligible. Shop substitutions preserve the original rarity. Histories remember only the last displayed draft per hero and the last shop stock; an update never rerolls offers already saved. Warden, Hexwright and Starshot no longer reserve named follow-up pairs, leaving combinations to the player.

Warden's once-per-loop Guard passive now recognizes Bash, shield strikes, and Guard-granting melee hits. Duelist keeps focus on the primary target when an attack also splashes nearby enemies. Follow-ups that require an earlier dash or teleport read the movement history from before the current ability activates, preserving that history through the ability's own movement.

Storage, sequence, and forge tiles share the same illustrated ability preview. Fitting reward combinations apply when you choose the next-tier path and continue to the next hero's draft or the map after saving. Rest-site upgrades return to the empty arena for further arrangement. Boss Legendary drafts and paid rerolls prefer different base tile upgrade trees whenever the class pool allows it.

Tile and relic descriptions show their complete text without internal scroll areas. Tile choices use framed rarity cards; relic choices keep their separate portrait treatment. Shops use a merchant stock display, coin prices, and a separate services counter. Purchased stock remains visible and marked **Purchased**.

During a run, relics sit at the top left and the top-right game menu holds utility actions such as **Save & title**, **Tile storage**, and **Combat stats**. Primary battle and Continue controls remain directly available in the same right-hand cluster. Tile rewards focus the receiving hero's sequence; storage opens as a right-side drawer so full ability text has room. **Skip** for gold and paid **Reroll** remain directly beneath the reward cards, including when inventory is full. A failed placement explains the adjacent space required without hiding the choices or those actions.

The [24 November 2026 playtest record](tests/playtest_2026_11_24.json) separates three UI-only fresh-profile Easy victories from the supplemental model audits and regression checks. Warden finished at 92 HP, Starshot at 13 HP, and Hexwright at 25 HP without stat meta upgrades. These were Act I clears, the only difficulty initially available on each empty profile. Compact party layouts retain the existing targeting controls and full-size inventory tiles, with party scrolling for dense arrangements.

The [28 November 2026 playtest record](tests/playtest_2026_11_28.json) records full UI victories on Medium (Warden and Duelist, finishing at 59/77 HP) and Hard (Duelist, Apothecary, and Lancer, finishing at 85/100/100 HP), plus a targeted Rune Smith opening and compact-window check. These were informed tests on copies of previously earned progression, without stat meta upgrades or selected masteries. The record separates them from 96 automated class audits and rendering/regression checks.

The separate [Ronin playtest record](tests/ronin_playtest_2026_11_28.json) covers a fresh-profile Duelist Easy victory at 67 HP, natural Windstep rewards and shop stock, storage transfers, and its rest-site upgrade. It also records all 73 regression suites passing, 72-form mechanics/GPU checks, and isolated packed-runtime verification. This was an informed implementation check; only Windstep's family was acquired in the live run.

The follow-up [Ronin depth playtest record](tests/ronin_depth_playtest_2026_11_28.json) covers the five new native katana actions, four shared relics, and two additional masteries. All 76 regression suites pass after fixing a compact shop counter overflow; GPU checks cover all 72 Ronin forms, exact tile-end release at 1×/3×, and the isolated exported pack. The UI-only Medium and Hard attempts both cleared Act I and lost to Repairmaster in Act II. Hard naturally acquired Flurry Spindle and Windthread Spool. These informed tests used copies of earned progression without stat meta upgrades; three-hero coverage comes from separate rendering and mechanics fixtures, not a claimed live clear.

The [Stellar/Cinder playtest record](tests/stellar_cinder_playtest_2026_11_28.json) covers the eight new tile families, four masteries, four native body actions and original combat audio. All 81 regression suites pass, alongside 72-form mechanics/GPU checks and isolated packed-runtime verification. A UI-only Hard run cleared all three acts with Starshot, Cinder Mage and Bulwark, finishing at 100/100/73 HP. Cinder Mage fell at Repairmaster and recovered at an Act III shop; the run exercised new-family reward combinations, a single-tile rest upgrade, save/resume, audio settings and final mastery unlocks. This was an informed test on copied earned progression without stat meta upgrades or selected masteries. The record separately preserves the 192 comparative model attempts, including weaker candidate outcomes, rather than claiming a general balance improvement.

The [six-class playtest record](tests/six_class_playtest_2026_11_28.json) covers this batch's 216 forms, twelve native actions, twelve masteries and six recruit kits. All 86 headless suites, eight required GPU/mixer controls and three additional compact/integration GPU suites pass, with separate isolated package verification. A UI-only Hard Breaker attempt cleared an elite and lost to the Tollkeeper; a Medium Cantor/Rune Smith run cleared both acts at 97/93 HP, finishing in the exported package after a save/resume. It exercised reward combines, rest upgrades, storage, sliding placement, the new Glyphwright kit and final mastery unlocks. These were informed checks on copied earned progression, without stat meta upgrades or selected masteries. The 448-run baseline/candidate comparison found mixed variety and weaker heuristic win rates; it does not establish improved balance. Map environmental work remains paused.

The [shared-relic and viability record](tests/relic_variety_playtest_2026_11_28.json) covers the eight relics, four independent folio unlocks, original portraits and icons, exact-endpoint passive effects, and Breaker's additional defensive option. All 91 headless suites pass, with separate actual-package GPU checks for progression, native hover popups, all eight relic effects, audio and the full tile catalog. Live testing caught misleading shop revival copy, a clipped compact Buy button and oversized native folio tooltips; these are corrected.

The separate [reward freshness audit](tests/reward_freshness_audit_2026_11_28.json) compares 384 real model attempts per version with unchanged policies across all twelve leads. Avoidable immediate unowned repeats fell from 1.84% to 1.08% of offered slots, and avoidable consecutive shop repeats fell from 72 to zero. Third-copy offer frequency was effectively unchanged. Completed combines fell from 623 to 591, both versions offered 144 distinct families, and the results do not establish a general balance improvement.

Three informed UI-only Medium attempts used isolated copies of earned progression without stat meta upgrades or selected masteries. Baseline Breaker/Hexwright and Hexwright/Breaker runs won at 0/100 and 65/59 HP. Rune Smith lost to the first Tollkeeper in the candidate build after purchasing all four folios through the menu. Sanctuary Censer was naturally offered and equipped but stayed dormant without a non-damaging tile, so its live proc is not claimed. The [live viability record](tests/viability_live_playtest_2026_11_28.json) preserves all three outcomes; the final chart-only tooltip correction was verified separately in the exported package.

Restored small windows now use a matching logical canvas; larger windows keep the original aspect-preserving scale. Compact title commands remain reachable, region selection browses whole cards in a responsive grid, and difficulty choices retain their descriptions, locks, start buttons, and seed entry. Ability and relic descriptions keep their full text. Dense tile choices retain at least 13px text; measured reward height keeps full copy, placement feedback and Skip/Reroll visible while the existing party scroller preserves timeline controls.

In **Brass Frontier Medium and Hard**, the lead hero's first tile draft offers their familiar class starter, a shared or relic-linked tile, and an alternate attack from their class deck. The seed determines which alternate appears. Starshot can see Backdraft Bolt, Parallax Shot, Ricochet Round or Slipstream Volley, and Lancer can see Phalanx Charge or Recoil Thrust. Duelist rotates among Pinpoint Lunge, Vanishing Cut, Reed Cut, and Windstep Cut. Take an alternate and the first combat draft favors new tiles while still offering a third copy when you can combine it.

On **Brass Frontier Hard**, each of the first two regular battles after the opening can offer a new attack from your class deck with different timing or effects from those on your timeline. It takes the place of a second-copy offer or an ordinary roll of the same rarity. Third-copy offers can still complete a forge upgrade.

In **Brass Frontier Medium**, opening rewards come from each hero's class deck and the existing signature and copy rules. Earlier fixed pairs such as an opening attack followed by a particular named combo tile have been removed.

Each new Brass Frontier expedition has one of three optional rewards at an Act I mystery node, including on Easy. **Salvage Bench** copies a Common you own. **Traveling Smith** upgrades an eligible tile for free. **Class Cache** offers an Uncommon from your hero's deck after you choose a category.

The Bellmaker alternates a close shockwave and a shot at the position it marked during its windup. On Easy, the Tollkeeper may fight alone or with a Repair Drone. Separate them, hit the drone during its windup, or destroy it first.

Enemies fill a charge gauge above their heads before an attack. Tiles show damage and fire on their right edge. Each hero's timeline shows a portrait, live health, and targeting buttons. The left and right arrows select nearest and farthest. The solid and hollow hearts select highest and lowest HP. The **All** buttons apply the same rule to compatible tiles on the lane.

Tiles pulse in their hero's color when they fire. Critical hits appear as larger gold damage numbers. Direct tile hits have a 5% chance to deal 1.5 times damage before Guard. Starshot's ranged attacks have a 15% chance, rising to 30% beyond 210 units. A ranged critical hit can trigger a backstep once each loop.

Attacks have a ready pose and a release effect that follows their actual timing. Bash lunges, Slam drives down into a ripple, Shot recoils, Pull draws a tether, and Blink leaves a trail between its start and landing point. Tile upgrades vary the effect. Enemy windups and impacts distinguish moves such as charges, volleys, shields, and heals.

Sprite Fusion supplies the combat character art and animated effects. Wider tiles build up through longer, more elaborate weapon and spell preparations. Their impacts release when the playhead reaches the tile's right edge.

All twelve heroes select class-appropriate native action poses and have animated hit reactions and defeats. The complete Act I enemy roster has native movement and attack cycles. Per-frame hand, weapon and muzzle landmarks attach effects to the displayed pose; distance-driven strides, target-facing backpedaling and layered recoil keep movement and impacts connected to the characters. Weapon recovery follows its own animation clock while longer spell effects finish playing.

Each combat tile combines Sprite Fusion contact art with original animated pixel particles. Authored emitters give abilities distinct material, motion and timing; forge paths reshape their particle wakes without wireframe overlays.

The sixteen new class roots have authored effect recipes and select suitable native shield, lance, dueling, and support actions from the existing Sprite Fusion sheets. Their effects follow weapon and hand anchors, vary across forge paths and rarities, and release at the tile's exact right edge.

The custom particle atlas contains twelve shaded materials and twelve lifecycle frames per material. Rebuild it with `node tools/bake_combat_particle_textures.mjs`.

Tile rarity runs gray, green, blue, purple, and gold from Common to Legendary. Hero badges identify who has a tile equipped or who receives a reward. In shared storage, a signature tile's badge identifies its class of origin.

Open **Combat stats** from the game menu during or after a fight. Its semi-transparent window floats over the arena without shrinking the battlefield. The sword, joined arrows, skull, and healing cross select damage, assists, kills, and healing; hover or focus a tab for its name and explanation. Tiles receive one assist per enemy they damage or move before a different tile kills it. **Retry in Practice** replays the original encounter with an editable copy of your equipment and pre-fight health.

Defeat the Act I boss on Easy, either the Tollkeeper or the Bellmaker, to bank Aether Marks and unlock **Medium**. Open the **Aether Chart** from the title or after a run to inspect prerequisites and spend Marks on permanent upgrades between expeditions.

Warden, Hexwright, Apothecary, Starshot, and Duelist are available from the start. In **Aether Chart → Class roster**, spend Marks between expeditions to unlock the other seven classes for future hero and recruit drafts. After your first Brass Frontier clear, **Choose from roster** on the opening draft lets you pick any class you have unlocked. Starter relic and tile drafts follow either choice.

Clearing an expedition unlocks four **Class mastery** options for each hero in your party. All twelve classes now have four choices. In a later run, use **Choose mastery** on that hero's card or open the mastery options while equipping the hero. A mastery adds a bonus alongside the original passive, and the gold star next to the hero's name shows the active mastery. Only one mastery is active per hero. The selection shows complete descriptions in two columns.

Warden, Bulwark and Lancer each add two masteries while retaining their original two IDs and order. Previously earned class-victory unlocks expose the additions automatically, with no new Mark purchase. Each hero still equips only one mastery.

| Class | New masteries | Build possibilities |
| --- | --- | --- |
| Warden | **Counterweight**, **Shieldcast** | Store actual damage absorbed by Guard for a later heavy hit, or follow a non-damaging Guard tile with an extended melee strike and a hit behind its target. |
| Bulwark | **Shelter Reprisal**, **Wardline** | Turn recipients blocking after your protection into a later counterattack, or time their attacks to relay Guard to another nearby hero. |
| Lancer | **Farpoint**, **Escort Pennant** | Pierce a foe behind the target of a long charge, or protect heroes along the charge's actual route. |

These bonuses use real Guard gains, blocked damage, finite preparation windows and actual charge paths. They never spend existing Guard. Fixed follow-up strikes cannot crit or recursively trigger additional effects, and stored effects retain the original tile's combat-stat credit. Six original SVG emblems and separate textured passive cues identify the choices without replacing heroes' normal attack animations. The [vanguard mastery record](tests/vanguard_mastery_playtest_2026_11_28.json) separates automated coverage from the informed UI attempt.

Riposte, Counterwall, Iron Rebuke, Last Stand and Warden's three Reckoning signature upgrades now gain their damage bonus from current Guard without consuming it. Their damage multipliers, caps, timing, normal Guard gains, IDs and upgrade paths remain. The existing maximum of 28 Guard still applies. This removes the legacy resource tradeoff found during the UI playtest.

An informed UI-only Hard run cleared all three Brass Frontier acts with Lancer (**Escort Pennant**), Warden (**Counterweight**) and Hexwright (no selected mastery), finishing at **100/12/54 HP**. It used a copy of earned progression without stat meta upgrades or forced seeds/offers. The other four masteries are covered by separate controlled combat/GPU fixtures. The final protection edge fixes and legacy Guard corrections were verified separately from that immutable live-play candidate; the linked record preserves the versions and coverage limits. All **95 regression suites** pass, alongside isolated exported-release GPU checks for mastery effects, progression, audio and the seven affected Guard tiles with full text.

Duelist retains **Opening Feint** and **Final Flourish**, and adds **Flowing Steel** and **Measured Draw**. Flowing Steel adds 8 damage to your third primary tile hit on the same enemy in a loop, once per loop; a flurry counts as one attack and interleaved targets keep their own counts. Measured Draw adds 10 damage to your first hit from a tile at least four beats wide while the enemy is winding up, once per loop. Both use the existing earned mastery unlock, with no extra purchase.

Starshot retains Surveyor and Cover Fire and adds **Starfall Cadence** and **Crosswind Discipline**. The first ranged critical can strengthen the next ranged attack that loop, or a ranged hit can gain damage after an earlier dash or teleport. Cinder Mage retains Kiln Blast and Furnace Coat and adds **Ember Conduit** and **Living Furnace**: spread an ignition from an already burning target, or gain Guard from burning enemies around a wide impact. These use the same earned mastery unlock and one-active-choice rule.

Cinder Mage can ignite a foe hit within three beats of a push or pull once per loop. **Sear** is a one-beat shot that deals extra damage to burning enemies. **Wildfire Globe** ignites its target and spreads Burn to nearby enemies if the target was already burning. The flame beside an enemy's health shows how many Burn beats remain.

Unlock **Tile Enchantments** independently on the Aether Chart for **8 Marks**. All four regions then draft three options after the opening reward and after the first regular combat rewards following each recruitment. Options vary by seed and favor equipment you already own. The original pool remains **Guarded**, **Longshot**, **Splash**, **Piercing**, **Embered**, and **Mending**. Six additional content folios cost **12 Marks each**, require only Tile Enchantments, and add four effects apiece. Hover a folio to read all four rules before purchasing. Existing purchases, owned equipment and saved offers remain usable.

| Enchantment folio | Class themes | New enchantments |
| --- | --- | --- |
| Bastion | Warden, Bulwark | Oathseal, Ringing Plate, Steadfast, Last Plate |
| Vanguard | Breaker, Lancer | Ferric Shards, Split Fault, Clearing Wake, Rallypoint |
| Precision | Duelist, Starshot | Parting Edge, Closing Cut, Rearward Round, Threading |
| Phase | Hexwright, Wayfarer | Gravemark, Reelstep, Phase Pocket, Evasive Step |
| Solace | Cantor, Apothecary | Steadfast Note, Shelter Chime, Rescue Dose, Restorative Reserve |
| Arcana | Rune Smith, Cinder Mage | Prism Rail, Mirror Rune, Cinder Crown, Phoenix Wake |

Class themes do not restrict the wearer: attachment depends on the tile's attack, Guard, healing, ranged, fire or movement traits. Effects change geometry, movement, protection and follow-up opportunities without HP or Guard costs. They use actual travel, restored HP and absorbed Guard; walls, living bodies, resistance, expiry and per-placement limits still apply. All 24 have original SVG sigils and finite textured flourishes, authored with `python tools/bake_class_enchantment_icons.py`. Passive effects retain their source credit and do not replay a weapon or body action. Fixed extra strikes do not roll criticals or recursively trigger enchantments.

Keep **two enchantments per expedition**, with **one on each tile**. A later draft at capacity offers an explicit, optional one-for-one replacement; cancel or skip preserves both old choices. A compatible vacated tile automatically receives the new effect, otherwise it remains available in storage. Select a tile with **Tile storage** open to attach or move owned enchantments between fights. Compatible forge upgrades keep the enchantment attached. Discarding a tile or choosing an incompatible upgrade frees the enchantment for another tile. All purchases happen between runs, and map environmental work remains paused.

The [enchantment validation report](tests/class_enchantment_playtest_2026_11_29.json) records combat, progression, compact UI and package checks. The [informed UI playtest](tests/class_enchantment_live_playtest_2026_11_29.json) records the actual Hard expedition, including its Act II defeat and the compatibility and tooltip fixes it uncovered.

Combine any three identical tiles below Legendary to choose between two upgrades at the next rarity. Touching copies offer a combine on the timeline or in storage. For copies spread across rows or timelines, select one with **Tile storage** open and choose **Combine 3**. A combat reward can count as the third copy for its hero using their timeline and shared storage. This works even when the reward tile itself would not fit.

Each forge choice adds or changes a combat effect. You can switch branches at each rarity. Select a tile in the forge to read its effects before committing.

A camp can advance any owned tile below Legendary by one rarity instead of healing the party. Click the tile, then choose its next-tier path; this consumes only that tile and requires no matching copies or family unlock. The combine-three rule remains in effect elsewhere. The **Aether Chart** unlocks direct reward drops, shop offers and Traveling Smith upgrades for Blink, Shot, and Guard. **Wayfarer's Pin** adds a starter relic choice that grants each hero 6 Guard on their first successful teleport each loop. It can also appear in shops and elite rewards.

**Marksman's Arsenal** unlocks precision fire and shots that hit clustered enemies. Precision tiles let heroes keep their distance when the lane has no melee attacks. **Bastion Workshop** unlocks counters fueled by Guard and tiles that shield vulnerable allies. Shops offer one specialist upgrade from the unlocked families, from Uncommon on the first leg to Rare on the second and Epic on the third. **Pathfinder's Chart** adds seeded mystery encounters with gold wagers, relic brokers, and optional elite bounties.

The starter relic draft rotates build options. **Overflow Chalice** converts excess Guard into a little healing, **Stepped Gear** rewards a quick hit directly after a wide tile, and **Mercy Seal** grants Guard when you hit a weakened enemy. **Towline Knot**, **Bridgeplate**, and **Brass Metronome** also appear. Relic icons flash when they trigger. Battle rewards reserve a slot for an owned tile when possible.

Fresh expeditions can draft moves such as one-beat strikes, shots that create distance, and marks that any hero can spend on the next hit. The **Combat tiles** picker in Arena Practice includes the class expansion and all 24 Arsenal tiles.

Every newly won elite offers three unowned relic choices before the tile rewards, including later elites and bounty fights. Gold, Marks and each hero's tile choices remain separate. **Switchback Lens** rewards changing targets, **Longshot Prism** boosts a hit from far away, and **Twin Bell** rewards two heroes for hitting the same enemy on the same beat. Twin Bell enters the pool once two heroes are alive. **Afterimage**, **Barrage Rack**, and **Siege Fuse** also appear. New drafts leave tile combinations for the player to discover; older saved offers keep any previously promised companion tile. Relic icons flash when an effect activates.

Four shared relics add other possibilities for any class. **Flurry Spindle** grants 5 Guard after three real direct contacts on the same enemy in a loop, including individual flurry cuts. **Broad Edge** adds 4 damage to the first hit of a three-beat-or-wider attack and strikes one nearby enemy for a fixed 6 damage. **Windthread Spool** grants 6 Guard on a direct hit within three beats of an actual dash or teleport. **Riposte Charm** adds 6 damage to the next primary hit within three beats after Guard absorbs an enemy hit. Each is capped once per hero per loop. They enter seeded elite drafts and, after the first elite, shops; their appearance does not add a companion tile or combo instruction. New painted transparent portraits accompany separate small HUD icons; the [portrait prompt set](assets/relics/portrait-provenance.json) records the built-in imagegen workflow.

The first elite victory after each recruitment reserves one choice for the newest living hero's unowned class relic, with another living hero as a fallback. This opportunity returns for the third recruit in Act III. Declined living-party class relics can appear at later elites. Each class has its own relic, and the class badge identifies who can activate it. The elite still offers a separate tile reward for each hero.

All twelve classes have two signature choices at Rare, Epic, and Legendary. If your lead takes their Uncommon signature in Leg 1, the next regular win offers a Rare. The gates into Legs 2 and 3 offer a Rare to the new recruit. The Leg 2 gate also offers one to the lead if they have yet to see one there or in Leg 1. Later elite wins can offer the next rarity up to Epic. Try the choices in **Arena Practice → Combat tiles → Signature upgrades**.

Enemy encounters rotate from the opening fight onward in new expeditions. Each act adds regional threats, and elites draw from separate formations. Select a fight to enter the arena directly. Crown War Drummers speed up nearby attacks, Glass Mirrorbacks reflect the first hit during their stance, and two separate tile hits can disarm a Powder Runner's fuse. Continue restores your saved encounter.

One optional Act I battle in each region is marked **Wave** on the route map. The arena marks where a reinforcement will arrive on beat 7 or 9 of the first loop.

Medium starts solo. After the Act I boss, take a Legendary tile into your build and recruit a second hero. Both lanes fire on the same beat clock. The seed chooses the Gilded Marshal or the Repairmaster for Act II. Repeated hits and well-timed defense wear down the Marshal's plating. Displacement opens it for a follow-up from another hero. The Repairmaster dashes to its drones and channels a repair for four beats. A burst of damage or displacement can interrupt the channel. Defeating either unlocks Brass Frontier Hard and Glass Foundry Easy. Each hero can take a Legendary trophy after the final boss.

Every nonfinal Act I or Act II boss in all four regions offers three unowned relic choices after the party's Legendary tile rewards and before recruitment. At least one available regional relic is guaranteed; the other choices can include the seven retained Tollkeeper and Bellmaker relics. The final boss ends the expedition without an extra relic draft. Existing saved boss choices keep their exact contents and order.

| Regional boss pool | Relics and behaviors |
| --- | --- |
| Brass Frontier | **Overrun Flywheel** redirects unused native flurry cuts or volley rounds after an early kill. **Wreckseed Dynamo** leaves a short-lived explosion point after a main-hit kill. **Counterweight Gantry** turns real enemy displacement into a later return dash. |
| Glass Foundry | **Prism Orrery** sends perpendicular rays from ranged impacts. **Refraction Fork** shifts a surviving melee target sideways. **Mercury Casket** leaves a recovery point when an enemy breaks Guard, released by a later support tile. |
| Crown Relay | **Processional Standard** turns an actual ally Guard grant into a temporary crossing route. **Threefold Sceptre** crowns a jointly attacked foe for a later detonation. **Crown of Safe Passage** lets a protected ally step behind its Guard giver after attacking. |
| Moonwreck Docks | **Keelstone Anchor** turns actual wall displacement into a later pull. **Parting Conch** separates two foes beside a ranged impact. **Ferryman's Oar** lets a living hero's support tile return one fallen ally once per fight. |

These twelve relics add behavior without HP or Guard costs. Effects use actual tile releases, clear travel, resistance and stored source credit. Fixed secondary hits cannot critically hit or recursively activate the new relics. Ferryman's Oar preserves spent cooldowns and cannot rescue a full party defeat. Read each relic's complete rules for its reach, duration and activation cap. Their twelve transparent painted portraits were made with built-in imagegen; the [portrait prompts and native-output provenance](assets/relics/regional-boss-provenance.json) accompany original HUD sigils and finite combat particles. Map environmental work remains paused.

The [regional relic validation report](tests/regional_boss_relic_playtest_2026_11_29.json) records source, progression, combat, compact UI and packaged checks, plus the limits of the 96-run automated sample. The [informed UI playtest](tests/regional_boss_relic_live_playtest_2026_11_29.json) records actual draft decisions and combat outcomes on a copied earned profile.

Glass Foundry Easy is a solo route that ends at the Crucible Twins or the **Refraction Engine**. The Engine locks a beam onto a marked line. Move off the line, displace the Engine during the windup, or time Guard for the hit. Both bosses award Aether Marks and unlock Glass Foundry Medium.

Glass Foundry Medium starts solo. After the Act I boss, take a Legendary tile and recruit a second hero for the next leg. The Prism Warden pressures the hero with the most ranged damage and the hero with the lowest current HP. Push or pull to open its ward, then hit it with the other hero within three beats. A clear records the unlocks for Glass Foundry Hard and Crown Relay Easy.

Glass Foundry Hard adds the Tempering Causeway and a third hero after the Prism Warden. When the Tempered Colossus charges Forge Sweep, push or pull it with one hero, crack its guard with a hit from a second hero, and shatter it with a hit from the third. Shattering the guard cancels Forge Sweep for the rest of the fight.

Crown Relay Easy is a solo expedition through the skybridge outposts. Relay Guards shield nearby allies. Defeat the guard or pull one enemy away from the other to break the link. Time a Bash during the Relay Captain's windup to interrupt the charged strike. The first clear records the unlock for Crown Relay Medium.

Crown Relay Medium starts solo. Take a Legendary tile after defeating the Relay Captain and recruit a second hero for the High Relay Gate. While the Relay Marshal charges, separate the pair with one hero, then Bash the Marshal with your other hero before the link returns. A clear earns the unlocks for Crown Relay Hard and Moonwreck Docks Easy.

Crown Relay Hard adds the Crown Causeway and a third hero after the Relay Marshal. During Crown Charge, assign different heroes to break the Left and Right Guards' links. Bash the Crown Regent with your third hero while both links are down. Each link has its own reconnect timer. Defeating a guard removes its link from the fight.

Moonwreck Docks Easy is a solo expedition through a wrecked harbor. Winch Operators pull Dock Bruisers into striking range. Target the Operator or push the Bruiser away before it swings. The Wreckmaster pulls your hero in with a harpoon before slamming the area around it. Bash it after the pull to move the slam out of reach. A clear earns the Moonwreck Docks Medium unlock.

Moonwreck Docks Medium adds Breakwater Gate and a second hero after the Wreckmaster. The Tidekeeper harpoons both heroes and winds up Breakwater Slam. Push it with one hero to break the anchor, then push or pull it with the other hero before the slam lands. A clear earns the Moonwreck Docks Hard unlock.

Moonwreck Docks Hard adds Blackwater Gate and a third hero after the Tidekeeper. The Drowned Admiral reels the party in before charging Undertow Sweep. Break its anchor with a push, reverse the undertow with a pull from a second hero, then interrupt the sweep with a push from the third. Stagger the tiles across all three timelines so they finish in that order before the sweep lands.

Brass Frontier Hard has three legs. Recruit after the Act I and Act II bosses. The seed assigns either the Iron Regent or the Siege Vanguard as the finale. When the Regent raises its seals, land damaging hits from three different heroes within four beats to break them. The Siege Vanguard pairs a charging Vanguard Captain with a Siege Cannoneer that commits to a firing lane before releasing its shell. Each has its own health and attack cycle.

The first two Brass Frontier Hard bosses offer each hero one class-signature Legendary alongside two regular Legendaries. The seed determines which of the hero's two signature branches appears. A paid reroll swaps to the other branch and refreshes the regular choices.

## Arena practice

1. Start with **Two heroes**. The preset schedules Hexwright's **Pull · Farthest** at beat 4 and Warden's **Bash · Nearest** at beat 6. Start the battle and watch the tether bring the distant clockwork within striking distance.
2. **Reset fight**, change Pull's rule to **Nearest**, and compare the target and follow-up. Each tile previews its target in setup and chooses again when it fires.
3. Open **Tile storage** from the top-right game menu. Drag tiles in either direction while the popup is open. Neighbors shift in the preview if they fit. You can also select a tile and click a clear starting beat or storage cell. Use the popup to discard a selected tile.
4. Try **Solo hero**, 2× speed, or a layout using Blink. Reset returns to setup and retains the current layout. Changing fixtures loads that fixture's preset.
5. Open **Tile storage** to find three touching Bash tiles. Use **Combine → Yes**, inspect any rarity, then confirm one of the two upgrades offered at the next rarity. Three four-beat Slams fit together on a full timeline. In an expedition, a camp can also advance a single Slam if the upgrade fits.
6. Choose **Forge practice** from the fixture picker to start with three Epic Sunwalls on Warden's lane. Combine them into either Legendary, then try the result in battle or move it into storage.
7. Choose **Blink forge practice** to inspect the full Blink family and try its teleport upgrades without spending Aether Marks.
8. Choose **Shot and Guard practice** to forge ranged and defensive tiles and try them in the arena.

The simulation runs at 60 ticks per second, with 21 ticks per beat and 12 beats per loop. Each tile fires at its right edge, including at beat 12 before the playhead wraps. Same-tick activations run in hero order. The arena is continuous and uses scripted movement and separation, capped displacement, and checked teleport destinations.

The practice palette supplies unlimited base tiles. Switching practice fixtures resets their inventory.

## Build

With matching Godot export templates installed, create a `build` folder and export **Windows Desktop**. The preset embeds the game data in the x86-64 executable.

Run the scripts under `tests/` with Godot's `--headless --script` options to check practice combat, setup controls, and the Frontier run.

## Desktop launcher

On Windows, `tools/Install-DesktopShortcut.ps1` installs the launcher in `%USERPROFILE%\Games\Brass Aether` and creates the **Brass & Aether** desktop shortcut. With the game closed, the shortcut checks GitHub `main` and replaces `Brass & Aether.exe` in that folder after a successful build and startup check. If the update fails or you're offline, the launcher opens the installed copy. Opening the shortcut while the game is running brings it to the foreground. The updater uses Git, Godot 4.7.2, and the matching Windows release template.

## Credits

Brass & Aether uses [Godot Engine](https://godotengine.org/license/). The title and expedition illustrations, arena and map backdrops, and character sprites were generated with ImageGen. The prompts are in `assets/imagegen-prompts.md`.
