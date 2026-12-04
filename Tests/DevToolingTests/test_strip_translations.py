import importlib.util
import json
from pathlib import Path
import re
import tempfile
import unittest


SCRIPTS = Path(__file__).resolve().parents[2] / "Scripts"
SPEC = importlib.util.spec_from_file_location("strip_translations", SCRIPTS / "strip_translations.py")
strip = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(strip)


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def xcode(data):
    text = json.dumps(data, indent=2, ensure_ascii=False, separators=(",", " : "))
    return re.sub(r"^( *)(.*)\{\}", lambda m: f"{m.group(1)}{m.group(2)}{{\n\n{m.group(1)}}}", text, flags=re.M) + "\n"


class StripTranslationsTests(unittest.TestCase):
    def setUp(self):
        self.catalog = {
            "sourceLanguage": "en",
            "strings": {
                "command.focus": {
                    "extractionState": "manual",
                    "localizations": {"de": unit("Fokus"), "en": unit("Focus"), "fr": unit("Focaliser")},
                },
                "Show date": {"localizations": {"de": unit("Datum zeigen"), "ja": unit("日付を表示")}},
                "Hidden Bar": {"comment": "A title", "localizations": {"es": unit("Barra oculta")}},
                "Untranslated": {},
                "Retired": {"extractionState": "stale", "localizations": {"en": unit("Retired"), "de": unit("Alt")}},
            },
            "version": "1.0",
        }

    def stripped(self, keep=strip.KEEP):
        raw = tempfile.TemporaryDirectory()
        self.addCleanup(raw.cleanup)
        path = Path(raw.name) / "Catalog.xcstrings"
        path.write_text(xcode(self.catalog), encoding="utf-8")
        removed = strip.strip_catalog(path, keep)
        return path.read_text(encoding="utf-8"), removed

    def test_only_the_kept_languages_remain_in_xcode_format(self):
        text, removed = self.stripped()
        expected = strip.expected(json.loads(json.dumps(self.catalog)))
        self.assertEqual(text, xcode(expected))
        translations = sum(len(entry.get("localizations", {})) for entry in self.catalog["strings"].values())
        english = sum("en" in entry.get("localizations", {}) for entry in self.catalog["strings"].values())
        self.assertEqual(removed, translations - english)

    def test_an_entry_left_without_localizations_keeps_its_other_fields(self):
        strings = json.loads(self.stripped()[0])["strings"]
        self.assertEqual(strings["Show date"], {})
        self.assertEqual(strings["Hidden Bar"], {"comment": "A title"})
        self.assertEqual(strings["command.focus"]["localizations"], {"en": unit("Focus")})

    def test_a_stale_entry_with_only_the_source_language_left_is_removed(self):
        strings = json.loads(self.stripped()[0])["strings"]
        self.assertNotIn("Retired", strings)
        self.assertEqual(list(strings), [key for key in self.catalog["strings"] if key != "Retired"])

    def test_a_stale_entry_keeps_a_kept_translation(self):
        strings = json.loads(self.stripped(keep={"en", "de"})[0])["strings"]
        self.assertEqual(strings["Retired"]["localizations"], {"en": unit("Retired"), "de": unit("Alt")})

    def test_style_strings_keep_only_the_kept_languages(self):
        raw = tempfile.TemporaryDirectory()
        self.addCleanup(raw.cleanup)
        styles = Path(raw.name)
        names = ["en", "de", "zh-Hans"]
        for name in names:
            path = styles / "lake" / "strings" / f"{name}.luau"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("return {}\n")
        removed = strip.strip_style_strings(styles)
        self.assertEqual(sorted(path.stem for path in removed), sorted(set(names) - strip.KEEP))
        self.assertEqual([path.stem for path in (styles / "lake" / "strings").glob("*.luau")], ["en"])


if __name__ == "__main__":
    unittest.main()
