#!/usr/bin/env python3
"""Copy Hans's OmniHW config into config/, without this Mac's display references.

Display overrides match by display UUID, so they never carry over to another Mac.
The gap overrides are emptied and each padding preset keeps its name with no
displays; the dropped values are listed in config/README.md by hand.
"""

import re
import shutil
import sys
from pathlib import Path

SOURCE = Path.home() / ".config" / "omnihw"
TARGET = Path(__file__).resolve().parent.parent / "config"
FILES = [
    "settings.luau",
    "init.luau",
    "shell/.luaurc",
    "shell/shell.luau",
]


def empty_block(text: str, key: str) -> tuple[str, int]:
    pattern = re.compile(
        rf"^(?P<indent>[ \t]*){re.escape(key)} = \{{\n.*?^(?P=indent)\}},\n",
        re.MULTILINE | re.DOTALL,
    )
    return pattern.subn(lambda m: f"{m.group('indent')}{key} = {{}},\n", text)


def scrub(text: str) -> str:
    text, gaps = empty_block(text, "monitorGapOverrides")
    text, presets = empty_block(text, "displays")
    text, counts = empty_block(text, "visibleContainers")
    text, rules = empty_block(text, "newWindows")
    for key in ("monitorBarOverrides", "monitorDwindleOverrides", "monitorNiriOverrides", "monitorOrientationOverrides"):
        text, _ = empty_block(text, key)
    if "monitorDisplayUUID" in text:
        sys.exit("snapshot_config: a display reference is left; scrub it by hand")
    print(f"scrubbed: gap overrides {gaps}, preset display lists {presets}, workspace count lists {counts}, new window lists {rules}")
    return text


def shell_files() -> list[str]:
    shell = SOURCE / "shell"
    files = [path for path in (shell / "widgets").rglob("*") if path.is_file() and path.name != ".DS_Store"]
    files += (shell / "lib").glob("*.luau")
    files += [path for path in (shell / "themes").glob("*.luau") if path.name != "wallpaper.luau"]
    return sorted(str(path.relative_to(SOURCE)) for path in files)


def main() -> None:
    for name in FILES + shell_files():
        source = SOURCE / name
        target = TARGET / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if name == "settings.luau":
            target.write_text(scrub(source.read_text()))
        else:
            shutil.copyfile(source, target)
        print(f"copied {name}")


if __name__ == "__main__":
    main()
