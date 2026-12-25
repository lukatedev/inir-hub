import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).parent))
from migrate_options import migrate_options, migrate_profile


class Migration(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)

    def put(self, name, data):
        (self.dir / name).write_text(json.dumps(data), encoding="utf-8")

    def get(self, name):
        return json.loads((self.dir / name).read_text(encoding="utf-8"))

    def test_options_keep_sources_and_move_the_key(self):
        self.put("media-corner.json", {"style": "prism", "subtitleLanguage": "spa", "subtitleApiKey": "k",
                                       "sources": json.dumps({"schemaVersion": 1, "sources": [{"id": "a"}]})})
        self.assertTrue(migrate_options(self.dir / "media-corner.json", self.dir / "secrets.json"))
        new = self.get("media-corner.json")
        self.assertEqual(json.loads(new["sourcesJson"])["sources"], [{"id": "a"}])
        self.assertEqual(new["subtitleLanguage"], "spa")
        self.assertNotIn("subtitleApiKey", new)
        self.assertEqual(self.get("secrets.json")["openSubtitlesKey"], "k")
        self.assertEqual((self.dir / "media-corner-1.x.json").stat().st_mode & 0o777, 0o600)
        self.assertFalse(migrate_options(self.dir / "media-corner.json", self.dir / "secrets.json"))

    def test_old_bare_list_of_sources(self):
        self.put("media-corner.json", {"sources": "[]"})
        self.assertTrue(migrate_options(self.dir / "media-corner.json", self.dir / "secrets.json"))
        self.assertEqual(json.loads(self.get("media-corner.json")["sourcesJson"])["sources"], [])

    def test_profile_takes_list_and_progress(self):
        self.put("media-corner-watchlist.json", {"movie:tt1": {"id": "tt1", "kind": "movie", "title": "A", "addedAt": 5}})
        self.put("media-corner-progress.json", {"series:tt2:1:3": {"position": 60, "duration": 100, "at": 9, "episode": 3,
                                                                   "show": {"id": "tt2", "kind": "series", "title": "B"}}})
        self.assertTrue(migrate_profile(self.dir))
        p = self.get("media-corner-profiles.json")["profiles"][0]
        self.assertEqual(p["watchlist"]["movie:tt1"]["item"]["title"], "A")
        self.assertEqual(p["watchProgress"]["series:tt2:1:3"]["item"]["id"], "tt2")

    def test_an_existing_profile_is_left_alone(self):
        self.put("media-corner-profiles.json", {"mine": True})
        self.put("media-corner-watchlist.json", {"movie:tt1": {"title": "A"}})
        self.assertFalse(migrate_profile(self.dir))
        self.assertEqual(self.get("media-corner-profiles.json"), {"mine": True})


if __name__ == "__main__":
    unittest.main()
