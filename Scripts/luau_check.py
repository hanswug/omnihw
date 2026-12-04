import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFINITIONS = ROOT / "Sources/OmniWM/Resources/omniwm-config.d.luau"
RECIPES = ROOT / "Tests/Fixtures/ConfigRecipes"
FIXTURES = ROOT / "Tests/DevToolingTests/Fixtures/luau-check"
STRICT = "--!strict"
TYPE_ERRORS = 1
REJECTIONS = {
    "argument-kind.luau": "None of the overloads for function that accept 1 arguments are compatible.",
    "argument-missing.luau": "No overload for function accepts 0 arguments.",
    "argument-value.luau": "None of the overloads for function that accept 1 arguments are compatible.",
    "member-typo.luau": "Key 'focuss' not found in table 'ConfigCommands'",
    "mode-directive.luau": "ModeError: every checked file must be analyzed in strict mode",
    "namespace-typo.luau": "does not have key 'dispach'",
    "renamed-open.luau": "Key 'open' not found in table 'ConfigActionBuilders'",
}


def run(command, files):
    return subprocess.run([*command, str(DEFINITIONS), *map(str, files)], capture_output=True, text=True)


def check(command, recipes=RECIPES, fixtures=FIXTURES, rejections=REJECTIONS):
    problems = []
    with tempfile.TemporaryDirectory() as raw:
        clean = sorted((fixtures / "clean").glob("*.luau"))
        for recipe in sorted(recipes.glob("*.luau")):
            source = recipe.read_text()
            path = Path(raw) / recipe.name
            path.write_text(source if source.startswith(STRICT) else f"{STRICT}\n{source}")
            clean.append(path)
        result = run(command, clean)
        if result.returncode != 0 or result.stdout or result.stderr:
            problems.append(f"clean files reported diagnostics (exit {result.returncode}):\n{result.stdout}{result.stderr}")
    rejected = sorted((fixtures / "rejected").glob("*.luau"))
    if sorted(path.name for path in rejected) != sorted(rejections):
        problems.append(f"rejected fixtures {sorted(path.name for path in rejected)} differ from {sorted(rejections)}")
    for path in rejected:
        expected = rejections.get(path.name, "")
        line = len(path.read_text().splitlines())
        result = run(command, [path])
        reported = [text for text in result.stdout.splitlines() if text.startswith(f"{path}:{line}:")]
        if result.returncode != TYPE_ERRORS or not any(expected in text for text in reported):
            problems.append(
                f"{path.name}: expected exit {TYPE_ERRORS} with '{expected}' on line {line}, "
                f"got exit {result.returncode}:\n{result.stdout}{result.stderr}"
            )
    return len(clean), len(rejected), problems


def main(argv):
    checker = Path(argv[1]) if len(argv) > 1 else ROOT / ".cache/flake-tools/bin/luau-check"
    if not checker.is_file():
        print(f"{checker} is missing; run make setup-tools", file=sys.stderr)
        return 1
    clean, rejected, problems = check([str(checker)])
    for problem in problems:
        print(problem, file=sys.stderr)
    if problems:
        return 1
    print(f"luau-check: {clean} files clean, {rejected} mistakes rejected")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
