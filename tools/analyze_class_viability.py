"""Summarize explicitly separate original/rule-aware model evidence.

Usage: python tools/analyze_class_viability.py <audit-directory> [other-cohort-directory]
Reports stay in the first evidence directory; no game state is changed.
"""
from __future__ import annotations

import json
import hashlib
import statistics
import sys
from collections import Counter
from pathlib import Path

ROOTS = {
    "breaker": ["fault_cleaver", "fracture_driver", "thunder_roll", "avalanche_maul"],
    "hexwright": ["twin_hex", "orbit_lance", "gravity_exchange", "tether_shear"],
    "rune_smith": ["runic_repeater", "orbiting_sigil", "keystone_blow", "lattice_bolt"],
}


def family(tile: str, hero: str) -> str | None:
    return next((root for root in ROOTS[hero] if tile == root or tile.startswith(root + "_")), None)


def summarize(rows: list[dict], hero: str, role: str) -> dict:
    offers, picks, activations, damage, kits, deaths, first_boss_ids = (Counter() for _ in range(7))
    starter_trials: dict[str, list[dict]] = {}
    first_boss, opening_hp, misses, landed = [], [], 0, 0
    for row in rows:
        lane = row["lane"]
        if row["first_boss"]:
            first_boss.append(row["first_boss"]["hp"])
        if role == "lead" and row["fights"]:
            opening_hp.append(row["fights"][0]["hp"][0])
        if row["result"] == "defeat" and row["fights"]:
            last = row["fights"][-1]
            deaths[f"act{last['segment']}:{last['kind']}:{last.get('boss', '')}"] += 1
        for trial in row["starter_trials"]:
            starter_trials.setdefault(trial["id"], []).append(trial)
        for draft in row["drafts"]:
            if draft.get("lane") != lane:
                continue
            if draft["kind"] == "loadout":
                kits[draft["pick"]] += 1
            for tile in draft.get("offers", []):
                root = family(tile, hero)
                if root:
                    offers[root] += 1
            root = family(draft["pick"], hero)
            if root:
                picks[root] += 1
        for fight in row["fights"]:
            if fight["segment"] == 1 and fight["kind"] == "boss":
                first_boss_ids[fight["boss"]] += 1
            if lane >= len(fight["actors"]):
                continue
            actor = fight["actors"][lane]
            if fight["segment"] == 1:
                misses += actor["misses"]
                landed += sum(actor["landed_by_tile"].values())
            for tile, count in actor["activations_by_tile"].items():
                root = family(tile, hero)
                if root:
                    activations[root] += count
            for tile, amount in actor["damage_by_tile"].items():
                root = family(tile, hero)
                if root:
                    damage[root] += amount
    return {
        "runs": len(rows), "wins": sum(row["result"] == "victory" for row in rows),
        "incomplete": sum(row["result"] not in ("victory", "defeat") for row in rows),
        "first_act_clears": sum(any(f["segment"] == 1 and f["kind"] == "boss" and f["result"] == "victory" for f in row["fights"]) for row in rows),
        "reached_class": sum(any(len(f["actors"]) > row["lane"] for f in row["fights"]) for row in rows),
        "reached_act2": sum(any(f["segment"] == 2 for f in row["fights"]) for row in rows),
        "reached_act3": sum(any(f["segment"] == 3 for f in row["fights"]) for row in rows),
        "mean_opening_hp": statistics.mean(opening_hp) if opening_hp else None,
        "mean_first_boss_entry_hp": statistics.mean(first_boss) if first_boss else None,
        "first_act_miss_fraction": misses / max(1, misses + landed),
        "new_offers": dict(offers), "new_picks": dict(picks),
        "new_activations": dict(activations), "new_actual_hp_damage": dict(damage),
        "selected_recruit_kits": dict(kits), "death_stages": dict(deaths),
        "first_boss_encounter_ids": dict(first_boss_ids),
        "recruit_metric_limit": "ActI clears and first-boss entry HP belong to the expedition's lead before the audited class joins; use reached_class for actual recruitment exposure." if role == "recruit" else None,
        "starter_opening_trials": {
            tile: {"trials": len(trials), "wins": sum(t["result"] == "victory" for t in trials),
                   "mean_hp": statistics.mean(t["hp"] for t in trials),
                   "mean_ticks": statistics.mean(t["ticks"] for t in trials),
                   "misses": sum(t["misses"] for t in trials)}
            for tile, trials in starter_trials.items()
        },
    }


def main() -> None:
    roots = [Path(argument).resolve() for argument in sys.argv[1:]]
    root = roots[0]
    result: dict = {
        "baseline_build": "52053b25cdc94199c8c4523e3bc97720c8c86f90",
        "method": "Original and separate public-rule-aware models on the same archived game and input seeds, two inherited policies per class, legal drafts/shops/combines/rests. No stat meta or selected mastery. No future lineup used by rule-aware rewards/order. Natural-recruit mode conditions eligibility on the predetermined class roll, but still plays every preceding fight and can lose before recruitment.",
        "limits": ["This is informed model evidence, not UI or human testing.",
                   "Scalar frequencies are declared expectations, not measured universal probabilities.",
                   "Small seed sample, different loss depths and fixed partners/routes limit balance inference.",
                   "Both models fix Pocket Bell as a controlled starter relic. It is available through the existing Classic relics menu, even when absent from the default build-relic three.",
                   "Both models retain inherited nearest targeting. Late healers/backline threats and cross-loop storage value remain policy blind spots.",
                   "An initial role-order heuristic is preserved as initial-order evidence; final public-rule search passes prior-hit/width/window sanity checks."],
        "models": {}, "unique_runs": 0, "cohort_seeds": [], "seeds_by_role": {},
        "evidence_directories": [str(path) for path in roots],
        "original_audit_sha256": hashlib.sha256((Path(__file__).resolve().parent / "class_build_audit.gd").read_bytes()).hexdigest(),
    }
    roles = [role for role in ("lead", "recruit") if all(any((path / f"{d}-{m}-{role}.json").exists() for path in roots) for d in ("medium", "hard") for m in ("original", "rule-aware"))]
    for difficulty in ("medium", "hard"):
        result["models"][difficulty] = {}
        for model in ("original", "rule-aware"):
            result["models"][difficulty][model] = {}
            for role in roles:
                rows = []
                for path in roots:
                    file = path / f"{difficulty}-{model}-{role}.json"
                    if not file.exists():
                        continue
                    data = json.loads(file.read_text(encoding="utf-8-sig"))
                    assert data["completed"]
                    result["cohort_seeds"] = sorted(set(result["cohort_seeds"]) | set(data["seeds"]))
                    result["seeds_by_role"][role] = sorted(set(result["seeds_by_role"].get(role, [])) | set(data["seeds"]))
                    rows.extend(data["runs"])
                assert len({(r["class"], r["seed"], r["policy"]) for r in rows}) == len(rows)
                result["unique_runs"] += len(rows)
                result["models"][difficulty][model][role] = {
                    hero: summarize([r for r in rows if r["class"] == hero], hero, role)
                    for hero in ROOTS
                }
    output = root / ("viability-combined-summary.json" if len(roots) > 1 else "viability-summary.json")
    output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(f"{result['unique_runs']} unique completed model attempts; no incomplete runs.")
    for difficulty, models in result["models"].items():
        for role in roles:
            print(f"{difficulty} {role}:")
            for hero in ROOTS:
                old = models["original"][role][hero]
                new = models["rule-aware"][role][hero]
                print(f"  {hero}: {old['wins']}/{old['runs']} -> {new['wins']}/{new['runs']} wins; ActI {old['first_act_clears']}->{new['first_act_clears']}; miss {old['first_act_miss_fraction']:.3f}->{new['first_act_miss_fraction']:.3f}; new picked {list(new['new_picks'])}")


if __name__ == "__main__":
    main()
