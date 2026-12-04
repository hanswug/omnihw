import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOGS = ROOT / "Sources/OmniWM/Resources"
STYLES = ROOT / "styles"
KEEP = frozenset({"en"})
LOCALIZATIONS = re.compile(r'^( *)"localizations" : \{$')
ENTRY_OPEN = re.compile(r'^ *"(?:[^"\\]|\\.)*" : \{$')


def expected(data, keep=KEEP):
    for entry in data["strings"].values():
        locales = entry.get("localizations")
        if locales is None:
            continue
        kept = {language: value for language, value in locales.items() if language in keep}
        if kept:
            entry["localizations"] = kept
        else:
            del entry["localizations"]
    for key in orphaned(data):
        del data["strings"][key]
    return data


def orphaned(data):
    source = data.get("sourceLanguage")
    return [
        key
        for key, entry in data["strings"].items()
        if entry.get("extractionState") == "stale" and set(entry.get("localizations", {})) <= {source}
    ]


def remove_entries(text, keys):
    lines = text.split("\n")
    for key in keys:
        start = lines.index(f"    {json.dumps(key, ensure_ascii=False)} : {{")
        end = next(i for i in range(start + 1, len(lines)) if re.fullmatch(r"    \},?", lines[i]))
        if not lines[end].endswith(","):
            lines[start - 1] = lines[start - 1].rstrip(",")
        del lines[start : end + 1]
    return "\n".join(lines)


def language_blocks(lines, indent):
    opening = re.compile(rf'^ {{{indent + 2}}}"([^"]+)" : \{{$')
    closing = re.compile(rf"^ {{{indent + 2}}}\}},?$")
    blocks, index = [], 0
    while index < len(lines):
        match = opening.match(lines[index])
        if not match:
            raise ValueError(f"unexpected line in localizations: {lines[index]!r}")
        end = next(i for i in range(index + 1, len(lines)) if closing.match(lines[i]))
        blocks.append((match.group(1), lines[index : end + 1]))
        index = end + 1
    return blocks


def strip_catalog_text(text, keep=KEEP):
    lines = text.split("\n")
    output, removed, index = [], 0, 0
    while index < len(lines):
        match = LOCALIZATIONS.match(lines[index])
        if not match:
            output.append(lines[index])
            index += 1
            continue
        indent = len(match.group(1))
        closing = re.compile(rf"^ {{{indent}}}\}}(,?)$")
        end = next(i for i in range(index + 1, len(lines)) if closing.match(lines[i]))
        trailing = closing.match(lines[end]).group(1)
        blocks = language_blocks(lines[index + 1 : end], indent)
        kept = [block for language, block in blocks if language in keep]
        removed += len(blocks) - len(kept)
        if kept:
            output.append(lines[index])
            for position, block in enumerate(kept):
                last = block[-1].rstrip(",")
                output.extend(block[:-1] + [last if position == len(kept) - 1 else last + ","])
            output.append(lines[end])
        else:
            if not trailing and output[-1].endswith(","):
                output[-1] = output[-1][:-1]
            if ENTRY_OPEN.match(output[-1]) and not trailing:
                output.append("")
        index = end + 1
    return "\n".join(output), removed


def strip_catalog(path, keep=KEEP):
    text = path.read_text(encoding="utf-8")
    stripped, removed = strip_catalog_text(text, keep)
    stripped = remove_entries(stripped, orphaned(json.loads(stripped)))
    if json.loads(stripped) != expected(json.loads(text), keep):
        raise ValueError(f"{path.name}: stripped text does not match the stripped catalog")
    path.write_text(stripped, encoding="utf-8")
    return removed


def strip_style_strings(styles, keep=KEEP):
    files = sorted(path for path in styles.glob("*/strings/*.luau") if path.stem not in keep)
    for path in files:
        path.unlink()
    return files


def main():
    for path in sorted(CATALOGS.glob("*.xcstrings")):
        print(f"{path.name}: removed {strip_catalog(path)} translations")
    print(f"styles: removed {len(strip_style_strings(STYLES))} string files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
