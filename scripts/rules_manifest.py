"""Build and check rules/<country>/manifest.json (used by sign-rules.sh and verify-rules.sh).

manifest.json lists every rule pack in the country folder with its SHA-256 and size.
`serial` goes up by one whenever the set of packs or their contents change, so apps
can refuse an older manifest (rollback protection).
"""
import hashlib
import json
import re
import sys
from pathlib import Path

PACK_NAME = re.compile(r"^[0-9]{4}(-[0-9]{2})?\.json$")
COUNTRY = re.compile(r"^[a-z]{2}$")
FORMAT_VERSION = 1


def fail(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def pack_entries(folder: Path) -> list:
    entries = []
    for path in sorted(folder.iterdir()):
        if path.name in ("manifest.json", "manifest.json.sig") or path.name.startswith("."):
            continue
        if not path.is_file() or not PACK_NAME.match(path.name):
            fail(f"{path}: unexpected file; packs must be named <year>.json or <year>-<yy>.json")
        data = path.read_bytes()
        try:
            json.loads(data)
        except ValueError as exc:
            fail(f"{path}: not valid JSON ({exc})")
        entries.append({"path": path.name, "sha256": hashlib.sha256(data).hexdigest(), "size": len(data)})
    if not entries:
        fail(f"{folder}: no rule packs to sign")
    return entries


def build(folder: Path, country: str) -> None:
    entries = pack_entries(folder)
    manifest_path = folder / "manifest.json"
    serial = 1
    if manifest_path.exists():
        try:
            old = json.loads(manifest_path.read_bytes())
        except ValueError as exc:
            fail(f"{manifest_path}: existing manifest is not valid JSON ({exc})")
        if not isinstance(old, dict) or isinstance(old.get("serial"), bool) or not isinstance(old.get("serial"), int):
            fail(f"{manifest_path}: existing manifest has no integer serial; fix or delete it before signing")
        serial = old["serial"]
        if old.get("files") != entries:
            serial += 1
    manifest = {"format": FORMAT_VERSION, "country": country, "serial": serial, "files": entries}
    manifest_path.write_text(json.dumps(manifest, indent=2, sort_keys=False) + "\n", encoding="utf-8")
    print(f"wrote {manifest_path} (serial {serial}, {len(entries)} pack(s))")


SHA256_HEX = re.compile(r"^[0-9a-f]{64}$")


def validate_entries(manifest_path: Path, listed: object) -> None:
    if not isinstance(listed, list) or not listed:
        fail(f"{manifest_path}: files must be a non-empty list")
    seen = set()
    for index, entry in enumerate(listed):
        where = f"{manifest_path}: files[{index}]"
        if not isinstance(entry, dict):
            fail(f"{where} must be an object")
        if set(entry) != {"path", "sha256", "size"}:
            fail(f"{where} must have exactly the keys path, sha256 and size")
        path, digest, size = entry["path"], entry["sha256"], entry["size"]
        if not isinstance(path, str) or not PACK_NAME.match(path):
            fail(f"{where}.path must be a pack file name like 2026-27.json")
        if not isinstance(digest, str) or not SHA256_HEX.match(digest):
            fail(f"{where}.sha256 must be 64 lowercase hex characters")
        if isinstance(size, bool) or not isinstance(size, int) or size < 0:
            fail(f"{where}.size must be a non-negative integer")
        if path in seen:
            fail(f"{where}.path {path!r} is listed twice")
        seen.add(path)


def check(folder: Path, country: str) -> None:
    manifest_path = folder / "manifest.json"
    if not manifest_path.is_file():
        fail(f"{manifest_path} is missing")
    try:
        manifest = json.loads(manifest_path.read_bytes())
    except ValueError as exc:
        fail(f"{manifest_path}: not valid JSON ({exc})")
    if not isinstance(manifest, dict):
        fail(f"{manifest_path}: must be a JSON object")
    if manifest.get("format") != FORMAT_VERSION:
        fail(f"{manifest_path}: unsupported format {manifest.get('format')!r}")
    if manifest.get("country") != country:
        fail(f"{manifest_path}: country {manifest.get('country')!r} does not match folder {country!r}")
    serial = manifest.get("serial")
    if isinstance(serial, bool) or not isinstance(serial, int) or serial < 1:
        fail(f"{manifest_path}: serial must be a positive integer")
    listed = manifest.get("files")
    validate_entries(manifest_path, listed)
    actual_by_name = {entry["path"]: entry for entry in pack_entries(folder)}
    listed_names = {entry["path"] for entry in listed}
    for name in sorted(set(actual_by_name) - listed_names):
        fail(f"{folder / name}: pack is not listed in manifest.json (run sign-rules.sh)")
    for entry in listed:
        name = entry["path"]
        found = actual_by_name.get(name)
        if found is None:
            fail(f"{folder / name}: listed in manifest.json but missing")
        if found["sha256"] != entry["sha256"] or found["size"] != entry["size"]:
            fail(f"{folder / name}: SHA-256 or size does not match manifest.json")
    print(f"ok: {len(listed)} pack(s) in {folder} match manifest.json")


def main() -> None:
    if len(sys.argv) != 4 or sys.argv[1] not in ("build", "check"):
        fail("usage: rules_manifest.py build|check <country-folder> <country>")
    folder, country = Path(sys.argv[2]), sys.argv[3]
    if not COUNTRY.match(country):
        fail(f"country {country!r} must be a lowercase ISO 3166-1 alpha-2 code, e.g. 'in'")
    if not folder.is_dir():
        fail(f"{folder} is not a directory")
    (build if sys.argv[1] == "build" else check)(folder, country)


if __name__ == "__main__":
    main()
