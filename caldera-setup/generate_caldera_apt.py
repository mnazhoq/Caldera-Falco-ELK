"""Generate Caldera ability and adversary files from APTsDataset profiles.

This script scans all *-profile.yaml files under /home/ubuntu/APTsDataset and
produces Stockpile-compatible ability files plus adversary profiles. Output is
written under ./generated/{abilities,adversaries} so it is shared into the
Caldera VM via /vagrant.
"""

from __future__ import annotations

import pathlib
import sys
from typing import Dict, Any

import yaml

DATASET_ROOT = pathlib.Path("/home/ubuntu/APTsDataset")
OUTPUT_ROOT = pathlib.Path(__file__).resolve().parent / "generated"


def load_profile(path: pathlib.Path) -> Dict[str, Any]:
    with path.open("r", encoding="utf-8") as f:
        try:
            return yaml.safe_load(f)
        except Exception as exc:  # pragma: no cover
            print(f"[WARN] Failed to parse {path}: {exc}")
            return {}


def map_executor(platform: str, executor: str, command: str) -> Dict[str, Any]:
    # Stockpile expects a mapping under platforms -> platform -> executor -> command
    return {platform: {executor: {"command": command.strip()}}}


def merge_platforms(existing: Dict[str, Any], new_part: Dict[str, Any]) -> Dict[str, Any]:
    merged = {**existing}
    for platform, exec_map in new_part.items():
        if platform not in merged:
            merged[platform] = exec_map
            continue
        for exec_name, body in exec_map.items():
            merged[platform][exec_name] = body
    return merged


def ability_to_yaml(ability_id: str, body: Dict[str, Any]) -> Dict[str, Any]:
    tactic = body.get("tactic", "unknown")
    technique_name = body.get("technique_name", "")
    technique_id = body.get("technique_id", "")
    name = str(body.get("name", ability_id)).strip()
    description = str(body.get("description", "")).strip()

    platforms: Dict[str, Any] = {}
    for executor_entry in body.get("executors", []) or []:
        # executor_entry is expected to be a mapping like {'sh': {'platform': 'linux', 'command': '...'}}
        if not isinstance(executor_entry, dict):
            continue
        for exec_name, exec_body in executor_entry.items():
            if not isinstance(exec_body, dict):
                continue
            platform = exec_body.get("platform")
            command = exec_body.get("command", "")
            if not platform or not command:
                continue
            platforms = merge_platforms(platforms, map_executor(platform, exec_name, command))

    return {
        "id": ability_id,
        "name": name,
        "description": description,
        "tactic": tactic,
        "technique": {
            "attack_id": technique_id,
            "name": technique_name,
        },
        "platforms": platforms,
    }


def write_yaml(path: pathlib.Path, data: Dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as f:
        yaml.safe_dump(data, f, sort_keys=False)


def process_profile(profile_path: pathlib.Path) -> None:
    profile = load_profile(profile_path)
    if not profile:
        print(f"[WARN] Skipping {profile_path} (empty or invalid)")
        return
    profile_id = profile.get("id") or profile_path.stem
    profile_name = profile.get("name", profile_path.stem)
    atomic_ordering = profile.get("atomic_ordering", []) or []
    abilities = profile.get("abilities", {}) or {}

    # Write abilities into tactic-based folders under generated/abilities/custom
    for ability_id, ability_body in abilities.items():
        ability_yaml = ability_to_yaml(ability_id, ability_body)
        tactic_folder = ability_yaml.get("tactic", "custom")
        out_path = OUTPUT_ROOT / "abilities" / "custom" / tactic_folder / f"{ability_id}.yml"
        write_yaml(out_path, ability_yaml)

    # Write adversary profile referencing the abilities
    adversary_doc = {
        "id": profile_id,
        "name": profile_name,
        "description": profile.get("description", ""),
        "atomic_ordering": atomic_ordering,
    }
    adv_out = OUTPUT_ROOT / "adversaries" / f"{profile_name.replace(' ', '-')}.yml"
    write_yaml(adv_out, adversary_doc)


def main() -> int:
    profile_files = list(DATASET_ROOT.glob("**/*-profile.yaml"))
    if not profile_files:
        print("No profile files found under", DATASET_ROOT)
        return 1

    for path in profile_files:
        print(f"Processing {path}")
        process_profile(path)

    print("Done. Generated files under", OUTPUT_ROOT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
