"""Merge the Weblate desktop names into the autostart entry."""

import json
import sys
from pathlib import Path


def desktop_name(path):
    for line in path.read_text(encoding="utf-8").splitlines():
        key, _, value = line.partition(":")
        if key.strip() == "Desktop Entry/Name":
            text = value.strip()
            if text.startswith('"'):
                return json.loads(text)
            if text.startswith("'") and text.endswith("'"):
                return text[1:-1].replace("''", "'")
            return text
    return ""


def main():
    output, template, *translations = map(Path, sys.argv[1:])
    lines = template.read_text(encoding="utf-8").splitlines()
    result = [line for line in lines if not line.startswith("#TRANSLATIONS_DIR=")]
    stem = template.name.removesuffix(".desktop.in")
    for path in sorted(translations):
        name = desktop_name(path)
        if not name:
            continue
        language = path.name.removesuffix(".desktop.yaml").removeprefix(stem).removeprefix("_")
        key = f"Name[{language}]" if language else "Name"
        name = name.replace("\\", "\\\\").replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
        result.append(f"{key}={name}")
    output.write_text("\n".join(result) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
