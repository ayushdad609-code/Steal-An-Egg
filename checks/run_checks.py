"""Run the existing headless checks against the extracted project source."""

import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


CHECKS = Path(__file__).resolve().parent
PROJECT = CHECKS.parent
CATALOG = "src/shared/EggCatalog.luau"


def read(path):
    return (PROJECT / path).read_text(encoding="utf-8")


def inject(template, modules):
    for marker, name, path in modules:
        if template.count(marker) != 1:
            raise ValueError(f"Expected one module marker {marker}")
        template = template.replace(
            marker, f"local {name} = (function()\n{read(path)}\nend)()"
        )
    return template


def suites():
    harness = read("checks/cloud-harness.luau")
    prelude = harness.split("local clock = 1000", 1)[0]
    server = inject(
        harness,
        [
            ("-- PROFILES SOURCE INSERTED HERE", "Profiles", "src/server/Profiles.luau"),
            ("-- RECEIPTS SOURCE INSERTED HERE", "PurchaseReceipts", "src/server/PurchaseReceipts.luau"),
            ("-- EGG CATALOG INSERTED HERE", "EggCatalog", CATALOG),
        ],
    )
    yield "server", (
        server + "\ndo\n" + read("src/server/Main.server.luau") + "\nend\n"
        + read("checks/cloud-cases.luau")
    )
    yield "objectives", prelude + inject(
        read("checks/objective-cases.luau"),
        [("-- OBJECTIVE SOURCE INSERTED HERE", "Guide", "src/client/ObjectiveGuide.luau")],
    )
    yield "world-and-hatch", prelude + inject(
        read("checks/hatch-effect-cases.luau"),
        [
            ("-- EGG CATALOG INSERTED HERE", "EggCatalog", CATALOG),
            ("-- WORLD SOURCE INSERTED HERE", "World", "src/server/World.luau"),
            ("-- EFFECT SOURCE INSERTED HERE", "HatchEffects", "src/client/HatchEffects.luau"),
        ],
    )
    yield "codex", prelude + inject(
        read("checks/codex-cases.luau"),
        [
            ("-- CATALOG INSERTED HERE", "EggCatalog", CATALOG),
            ("-- CODEX INSERTED HERE", "Codex", "src/client/EggCodex.luau"),
        ],
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau", default="luau", help="Path to the standalone Luau interpreter")
    args = parser.parse_args()
    with TemporaryDirectory(prefix="egg-checks-") as temp:
        for name, source in suites():
            path = Path(temp) / f"{name}.luau"
            path.write_text(source, encoding="utf-8")
            subprocess.run([args.luau, str(path)], cwd=PROJECT, check=True)


if __name__ == "__main__":
    main()
