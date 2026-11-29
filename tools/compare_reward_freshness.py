"""Compare preserved legal-run freshness audits without dropping losses.

python tools/compare_reward_freshness.py --directory <audit-folder>

The folder contains baseline/candidate-{medium,hard}.json. Optional baseline
*-analysis.json files add classifications recomputed from preserved raw offers.
No game state or source files are modified.
"""

import argparse
import hashlib
import json
from pathlib import Path


FIELDS = (
    "runs", "wins", "incomplete", "fights", "reached_two_heroes", "reached_three_heroes",
    "drafts", "draft_slots", "distinct_roots_within_draft", "duplicate_root_slots",
    "duplicate_root_unowned_slots", "drafts_without_unowned_root", "consecutive_draft_comparisons",
    "consecutive_repeat_slots", "unowned_repeat_slots", "avoidable_unowned_repeat_slots",
    "third_copy_offers", "third_copy_picks", "completed_combines", "rerolls",
    "reroll_exact_repeat_slots", "reroll_exact_repeat_third_copy_slots",
    "reroll_exact_repeat_other_owned_slots", "shops", "shop_slots",
    "shop_duplicate_root_slots", "consecutive_shop_comparisons",
    "consecutive_shop_repeat_slots", "shop_avoidable_unowned_repeat_slots",
)


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def percent(value, total):
    return round(100 * value / total, 4) if total else None


def normalized_hash(path):
    return hashlib.sha256(path.read_bytes().replace(b"\r\n", b"\n")).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", required=True, type=Path)
    args = parser.parse_args()
    folder = args.directory.resolve()
    versions = {}
    hashes = {}
    for version in ("baseline", "candidate"):
        versions[version] = {}
        for difficulty in ("medium", "hard"):
            path = folder / f"{version}-{difficulty}.json"
            audit = read(path)
            rows = audit["runs"]
            keys = {(row["class"], row["seed"], row["policy"]) for row in rows}
            assert len(keys) == len(rows) == 192, f"Incomplete or duplicated {path.name}"
            assert len({row["class"] for row in rows}) == 12
            assert all(row["result"] in {"victory", "defeat"} for row in rows)
            assert audit["summary"]["incomplete"] == 0
            if version == "baseline":
                extra = folder / f"baseline-{difficulty}-analysis.json"
                if extra.exists():
                    for key, value in read(extra)["summary"].items():
                        audit["summary"].setdefault(key, value)
            versions[version][difficulty] = audit
            hashes[path.name] = hashlib.sha256(path.read_bytes()).hexdigest()

    base_policy = folder / "baseline/tools/class_build_audit.gd"
    candidate_policy = Path(__file__).resolve().with_name("class_build_audit.gd")
    assert normalized_hash(base_policy) == normalized_hash(candidate_policy), "Policies changed"
    comparison = {
        "baseline_revision": "52053b25cdc94199c8c4523e3bc97720c8c86f90",
        "unique_attempts": 768,
        "paired_attempts_per_version": 384,
        "classes": 12,
        "seeds_per_class": 8,
        "policies_per_class": 2,
        "method": "Unchanged class-build policies, real combat, legal drafts/shops/forges, deaths retained.",
        "policy_source_sha256_normalized_lf": normalized_hash(base_policy),
        "policy_source_identical": True,
        "relic_unlock_state": "All class roster entries unlocked; none of the new relic folios or stat meta purchased; no selected masteries.",
        "metrics": {},
        "per_lead_class": {},
        "artifact_sha256": hashes,
        "limits": [
            "Draft counters describe the final presented display after any paid reroll. Raw before/after reroll offers remain available separately.",
            "Different loot changes later build choices, combat outcomes, and survival depth. Compare normalized rates as well as raw counts.",
            "An owned-tree repeat or fixed signature offer can be useful and is intentionally protected. Safely avoidable unowned repeats require another eligible same-rarity root.",
            "Root-only repeats also include meaningful new rarities of an earlier family. Production freshness compares family plus rarity so those upgrades stay eligible.",
            "The old scorer still undervalues some geometry, delayed and healing mechanics. These are not human balance results or a claim of statistical significance.",
            "Held-pair preservation is also covered by explicit all-class counterfactual fixtures; aggregate combine completions can change when choices change.",
        ],
    }
    totals = {version: {field: 0 for field in FIELDS} for version in versions}
    for difficulty in ("medium", "hard"):
        baseline = versions["baseline"][difficulty]
        candidate = versions["candidate"][difficulty]
        assert {(row["class"], row["seed"], row["policy"]) for row in baseline["runs"]} == {
            (row["class"], row["seed"], row["policy"]) for row in candidate["runs"]
        }
        metrics = {}
        for version, audit in (("baseline", baseline), ("candidate", candidate)):
            summary = audit["summary"]
            metrics[version] = {field: summary[field] for field in FIELDS}
            metrics[version]["duplicate_root_slot_percent"] = percent(summary["duplicate_root_slots"], summary["draft_slots"])
            metrics[version]["avoidable_unowned_repeat_slot_percent"] = percent(summary["avoidable_unowned_repeat_slots"], summary["draft_slots"])
            metrics[version]["third_copy_offers_per_100_drafts"] = percent(summary["third_copy_offers"], summary["drafts"])
            metrics[version]["drafts_with_new_to_owned_root_percent"] = percent(summary["drafts"] - summary["drafts_without_unowned_root"], summary["drafts"])
            metrics[version]["unique_offered_roots"] = len(summary["offered_roots"])
            metrics[version]["rarity_slots"] = summary["rarity_slots"]
            for field in FIELDS:
                totals[version][field] += summary[field]
        comparison["metrics"][difficulty] = metrics
        comparison["per_lead_class"][difficulty] = {
            hero: {
                version: {field: audit["classes"][hero][field] for field in (
                    "wins", "runs", "drafts", "draft_slots", "duplicate_root_slots",
                    "avoidable_unowned_repeat_slots", "third_copy_offers", "third_copy_picks", "completed_combines"
                )}
                for version, audit in (("baseline", baseline), ("candidate", candidate))
            }
            for hero in baseline["classes"]
        }
    comparison["combined"] = totals
    for version in totals:
        summary = totals[version]
        summary["duplicate_root_slot_percent"] = percent(summary["duplicate_root_slots"], summary["draft_slots"])
        summary["avoidable_unowned_repeat_slot_percent"] = percent(summary["avoidable_unowned_repeat_slots"], summary["draft_slots"])
        summary["third_copy_offers_per_100_drafts"] = percent(summary["third_copy_offers"], summary["drafts"])
        summary["drafts_with_new_to_owned_root_percent"] = percent(summary["drafts"] - summary["drafts_without_unowned_root"], summary["drafts"])
        summary["unique_offered_roots"] = len(set().union(*(set(audit["summary"]["offered_roots"]) for audit in versions[version].values())))
    out = folder / "comparison.json"
    out.write_text(json.dumps(comparison, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"output": str(out), "combined": totals}, separators=(",", ":")))


if __name__ == "__main__":
    main()
