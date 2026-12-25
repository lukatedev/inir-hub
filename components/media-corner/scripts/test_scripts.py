#!/usr/bin/env python3
"""Offline unit tests for Media Corner Python helpers."""
import json
import os
from pathlib import Path
import stat
import tempfile
import unittest
from unittest import mock
import zipfile

import catalog_index
import cli_bridge
import play_here_mpv
import covers
import reader_helper
import save_secrets


class TestCovers(unittest.TestCase):
    def test_only_mangadex_covers(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(covers.fetch("https://www.gutenberg.org/a.jpg", Path(tmp)), "")
            self.assertEqual(list(Path(tmp).iterdir()), [])

    def test_a_cached_cover_is_not_fetched_again(self):
        with tempfile.TemporaryDirectory() as tmp:
            url = covers.HOST + "id/file.jpg.512.jpg"
            name = covers.hashlib.sha256(url.encode()).hexdigest()[:24] + ".jpg"
            (Path(tmp) / name).write_bytes(b"x")
            self.assertEqual(covers.fetch(url, Path(tmp)), str(Path(tmp) / name))


class TestSaveSecrets(unittest.TestCase):
    def test_save_and_permissions(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "media-corner-secrets.json"
            save_secrets.save_secret(path, "youtubeApiKey", "yt-test-token")
            mode = stat.S_IMODE(path.stat().st_mode)
            self.assertEqual(mode, 0o600)
            st = save_secrets.status_map(path)
            self.assertTrue(st["youtubeApiKey"])
            self.assertFalse(st["twitchToken"])
            save_secrets.save_secret(path, "youtubeApiKey", "")
            self.assertFalse(save_secrets.status_map(path)["youtubeApiKey"])

    def test_reject_unknown_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "media-corner-secrets.json"
            with self.assertRaises(ValueError):
                save_secrets.save_secret(path, "arbitraryKey", "123")


class TestCatalogIndex(unittest.TestCase):
    def test_parse_youtube_atom(self):
        xml = b"""<?xml version="1.0" encoding="UTF-8"?>
        <feed xmlns="urn:atom" xmlns:media="urn:mrss">
          <entry>
            <id>yt:video:abc123</id>
            <title>Cinema Essay</title>
            <link rel="alternate" href="https://www.youtube.com/watch?v=abc123"/>
            <author><name>FilmLab</name></author>
            <published>2026-01-12T10:00:00Z</published>
            <media:group>
              <media:thumbnail url="https://i.ytimg.com/vi/abc123/hqdefault.jpg"/>
              <media:description>Deep dive</media:description>
            </media:group>
          </entry>
        </feed>"""
        items = catalog_index.parse_atom_or_rss(xml, "FilmLab", "video", "youtube")
        self.assertEqual(len(items), 1)
        self.assertEqual(items[0]["title"], "Cinema Essay")
        self.assertEqual(items[0]["streamPageUrl"], "https://www.youtube.com/watch?v=abc123")
        self.assertEqual(items[0]["image"], "https://i.ytimg.com/vi/abc123/hqdefault.jpg")

    def test_parse_opds_epub(self):
        xml = b"""<?xml version="1.0" encoding="UTF-8"?>
        <feed xmlns="urn:atom">
          <entry>
            <id>urn:book:1</id>
            <title>Moby Dick</title>
            <author><name>Herman Melville</name></author>
            <link rel="acquisition" type="application/epub+zip" href="https://www.gutenberg.org/ebooks/2701.epub.images"/>
          </entry>
        </feed>"""
        items = catalog_index.parse_atom_or_rss(xml, "Library", "book")
        self.assertEqual(len(items), 1)
        self.assertEqual(items[0]["kind"], "book")
        self.assertEqual(items[0]["epubUrl"], "https://www.gutenberg.org/ebooks/2701.epub.images")

    def test_scan_local_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "movie.mp4").write_bytes(b"00")
            (Path(tmp) / "vol01.cbz").write_bytes(b"00")
            (Path(tmp) / "novel.epub").write_bytes(b"00")
            (Path(tmp) / "ignore.bin").write_bytes(b"00")
            items = catalog_index.scan_local_folder(tmp, "Local")
            kinds = sorted(i["kind"] for i in items)
            self.assertEqual(kinds, ["book", "manga", "movie"])


class TestReaderHelper(unittest.TestCase):
    def test_gutenberg_licence_is_left_out(self):
        with tempfile.TemporaryDirectory() as tmp:
            epub = Path(tmp) / "book.epub"
            with zipfile.ZipFile(epub, "w") as zf:
                zf.writestr("1.xhtml", "<p>This eBook is for the use of anyone</p><p>*** START OF THE PROJECT GUTENBERG EBOOK X ***</p>")
                zf.writestr("2.xhtml", "<h2>Letter&nbsp;1</h2><p>You will rejoice to hear that no disaster</p>")
                zf.writestr("3.xhtml", "<h2>End</h2><p>Lost in darkness and distance.</p><p>*** END OF THE PROJECT GUTENBERG EBOOK X ***</p><p>Licence</p>")
                zf.writestr("4.xhtml", "<p>The full Project Gutenberg License text</p>")
            chapters = reader_helper.load_local_book(str(epub))["chapters"]
            self.assertEqual([c["title"] for c in chapters], ["Letter 1", "End"])
            self.assertEqual(chapters[0]["text"], "You will rejoice to hear that no disaster")
            self.assertNotIn("Licence", chapters[1]["text"])

    def test_cbz_and_epub(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.environ["XDG_CACHE_HOME"] = tmp
            cbz = Path(tmp) / "chapter.cbz"
            with zipfile.ZipFile(cbz, "w") as zf:
                zf.writestr("02.jpg", b"img2")
                zf.writestr("01.jpg", b"img1")
            res = reader_helper.extract_cbz(str(cbz))
            self.assertEqual(len(res["pages"]), 2)
            self.assertTrue(res["pages"][0].endswith("page_0000.jpg"))

            epub = Path(tmp) / "book.epub"
            with zipfile.ZipFile(epub, "w") as zf:
                zf.writestr("META-INF/container.xml", '<container><rootfiles><rootfile full-path="content.opf"/></rootfiles></container>')
                zf.writestr("content.opf", '<package><manifest><item id="c1" href="ch1.xhtml"/></manifest><spine><itemref idref="c1"/></spine></package>')
                zf.writestr("ch1.xhtml", "<html><body><h1>Chapter One</h1><p>It was a bright cold day in April and the clocks were striking thirteen.</p></body></html>")
            bres = reader_helper.load_local_book(str(epub))
            self.assertEqual(len(bres["chapters"]), 1)
            self.assertEqual(bres["chapters"][0]["title"], "Chapter One")
            self.assertIn("bright cold day", bres["chapters"][0]["text"])


class TestCliBridge(unittest.TestCase):
    def test_safe_https_blocks_localhost(self):
        self.assertFalse(cli_bridge.is_safe_https("http://example.com"))
        self.assertFalse(cli_bridge.is_safe_https("https://localhost/video"))
        self.assertFalse(cli_bridge.is_safe_https("https://127.0.0.1/video"))
        self.assertTrue(cli_bridge.is_safe_https("https://www.youtube.com/watch?v=dQw4w9WgXcQ"))

    def test_mov_cli_gets_the_title_as_the_query(self):
        with mock.patch.object(cli_bridge.shutil, "which", lambda name: "/bin/" + name if name in ("mov-cli", "foot") else None), \
                mock.patch.object(cli_bridge.subprocess, "Popen") as popen:
            cli_bridge.launch_optional_cli("mov-cli", "Sita Sings the Blues", "mpv")
        self.assertEqual(popen.call_args.args[0], ["/bin/foot", "-e", "/bin/mov-cli", "--player", "mpv", "--", "Sita Sings the Blues"])

    def test_ani_cli_plays_in_media_corner_unless_the_person_chose_another_player(self):
        with mock.patch.object(cli_bridge.shutil, "which", lambda name: "/bin/" + name if name in ("ani-cli", "foot") else None), \
                mock.patch.object(cli_bridge.subprocess, "Popen") as popen:
            for player, extra in (("builtin", ["env", "ANI_CLI_PLAYER=" + cli_bridge.PLAY_HERE]), ("haruna", [])):
                cli_bridge.launch_optional_cli("ani-cli", "Frieren", player)
                self.assertEqual(popen.call_args.args[0], ["/bin/foot", "-e"] + extra + ["/bin/ani-cli", "Frieren"])


class TestPlayHere(unittest.TestCase):
    ARGS = ["--referrer=https://example.com/", "--http-header-fields=Origin: https://example.com", "--demuxer-lavf-format=hls",
            "--audio-file=https://example.com/a.m3u8", "--sub-file=https://example.com/s.vtt",
            "--force-media-title=Frieren Episode 12", "https://example.com/v.m3u8?x=1"]

    def test_reads_what_ani_cli_passes(self):
        self.assertEqual(play_here_mpv.read_request(self.ARGS), {
            "url": "https://example.com/v.m3u8?x=1", "episode": "12", "hls": True, "referer": "https://example.com/",
            "origin": "https://example.com", "audio": "https://example.com/a.m3u8", "sub": "https://example.com/s.vtt",
            "title": "Frieren Episode 12"})

    def test_mpv_plays_it_when_media_corner_does_not(self):
        with mock.patch.object(play_here_mpv, "hand_over", return_value=False), \
                mock.patch.object(play_here_mpv.shutil, "which", return_value="/bin/mpv"), \
                mock.patch.object(play_here_mpv.sys, "argv", ["x"] + self.ARGS), \
                mock.patch.object(play_here_mpv.os, "execv") as execv:
            play_here_mpv.main()
        execv.assert_called_once_with("/bin/mpv", ["/bin/mpv"] + self.ARGS)


if __name__ == "__main__":
    unittest.main()
