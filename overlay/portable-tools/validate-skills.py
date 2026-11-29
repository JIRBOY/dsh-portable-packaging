"""Read-only check of DSH top-level skill discovery and frontmatter."""
from collections import Counter
from pathlib import Path
import re
import sys

import yaml

NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")


def frontmatter(path: Path) -> dict:
    text = path.read_text(encoding="utf-8-sig")
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        raise ValueError("missing opening frontmatter delimiter")
    try:
        end = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
    except StopIteration:
        raise ValueError("missing closing frontmatter delimiter") from None
    data = yaml.safe_load("\n".join(lines[1:end]))
    if not isinstance(data, dict):
        raise ValueError("frontmatter is not a mapping")
    return data


def main() -> int:
    args = sys.argv[1:]
    if len(args) not in (1, 2) or (len(args) == 2 and args[1] not in ("--strict", "--summary")):
        raise SystemExit("usage: validate-skills.py <skills-dir> [--strict|--summary]")
    root = Path(args[0]).resolve()
    strict = len(args) == 2 and args[1] == "--strict"
    summary = len(args) == 2 and args[1] == "--summary"
    if not root.is_dir():
        print(f"FAIL: skill directory missing: {root}")
        return 2

    candidates = []
    for entry in sorted(root.iterdir(), key=lambda p: p.name.lower()):
        if entry.is_dir() and (entry / "SKILL.md").is_file():
            candidates.append((entry.name, entry / "SKILL.md"))
        elif entry.is_file() and entry.suffix.lower() == ".md":
            candidates.append((entry.stem, entry))

    valid = []
    invalid = []
    for directory_name, manifest in candidates:
        try:
            data = frontmatter(manifest)
            name = data.get("name")
            description = data.get("description")
            if not isinstance(name, str) or not NAME_RE.fullmatch(name):
                raise ValueError("name is not lowercase kebab-case")
            if not isinstance(description, str) or not description.strip():
                raise ValueError("description is missing or empty")
            if "whenToUse" in data and not isinstance(data["whenToUse"], str):
                raise ValueError("whenToUse is not a string")
            for flag in ("disable-model-invocation", "user-invocable"):
                if flag in data and not isinstance(data[flag], bool):
                    raise ValueError(f"{flag} is not boolean")
            valid.append((name, directory_name, manifest))
        except Exception as error:
            invalid.append((directory_name, str(error)))

    duplicates = {name: count for name, count in Counter(item[0] for item in valid).items() if count > 1}
    print(f"Top-level skill candidates: {len(candidates)}")
    print(f"Valid for DSH discovery: {len(valid)}")
    print(f"Invalid/skipped: {len(invalid)}")
    print(f"Duplicate valid names: {len(duplicates)}")
    if not summary:
        for directory_name, reason in invalid:
            print(f"INVALID: {directory_name}: {reason}")
        for name in sorted(duplicates):
            print(f"DUPLICATE: {name} ({duplicates[name]})")
    if not valid:
        print("FAIL: no skill can be discovered")
        return 1
    if strict and (invalid or duplicates):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
