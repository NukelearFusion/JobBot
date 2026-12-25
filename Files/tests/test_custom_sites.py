"""Сайты, добавленные в чате. Сеть и Telegram не нужны."""
import os
import sys
import unittest
import urllib.error
from datetime import datetime, timedelta, timezone
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_site_audit import OWNER, AuditTest, b, http_error  # noqa: E402

FEED = "https://jobs.example.org/feed"


def rss(*names, days=0):
    date = (datetime.now(timezone.utc) + timedelta(days=days)).strftime("%a, %d %b %Y %H:%M:%S +0000")
    items = "".join(f"<item><title>{n}</title><link>/j/{n}</link><guid>{n}</guid><pubDate>{date}</pubDate>"
                    f"<description>&lt;p&gt;Opis {n}&lt;/p&gt;</description></item>" for n in names)
    return f'<?xml version="1.0"?><rss version="2.0"><channel><title>x</title>{items}</channel></rss>'


class SiteCase(AuditTest):
    def setUp(self):
        super().setUp()
        self.net, self.asked = {}, []
        for target, value in ((b.__name__ + ".fetch_page", self.fetch), (b.__name__ + ".OWNER_CHAT_ID", str(OWNER))):
            patch = mock.patch(target, value)
            patch.start()
            self.addCleanup(patch.stop)
        self.web.answers = ["Причина"]

    def fetch(self, url):
        self.asked.append(url)
        page = self.net.get(url, http_error(404, "Not Found"))
        if isinstance(page, Exception):
            raise page
        return page if isinstance(page, tuple) else (page, url)

    def add(self, it=True, text=FEED, page=None):
        if page:
            self.net[FEED] = page
        self.press("newsite:it" if it else "newsite:main")
        self.bot.on_message({"message_id": 9, "text": text, "from": {"id": OWNER},
                             "chat": {"id": OWNER, "type": "private"}})
        self.finish()

    def later(self):
        for site in b.CUSTOM.values():
            site["next"] = 0

    def offers(self):
        return [text for text in self.tg.sent if "jobs.example.org ·" in text or "<i>jobs.example.org" in text]


class Adding(SiteCase):
    def test_added_to_its_window_only(self):
        self.add(page=rss("Junior dev", "Senior dev"))
        key, = b.CUSTOM
        chat = self.store.get_chat(OWNER)
        self.assertIn(key, chat["junior_sites"])
        self.assertNotIn(key, chat["sources"])
        self.assertIn("Вакансий в ней: 2, под твои фильтры подходят: 1", "\n".join(self.tg.sent))
        self.press("jsites")
        self.assertIn(f"jsite:{key}", self.buttons().values())
        self.press("srcs")
        self.assertNotIn(f"src:{key}", self.buttons().values())
        self.assertIn("newsite:main", self.buttons().values())

    def test_survives_restart(self):
        self.add(page=rss("Junior dev"))
        key, = b.CUSTOM
        b.CUSTOM.clear()
        path = self.store.db.execute("PRAGMA database_list").fetchone()[2]
        store = b.Storage(path)
        self.addCleanup(store.db.close)
        self.assertEqual(b.CUSTOM[key]["url"], FEED)
        self.assertIn(key, store.get_chat(OWNER)["junior_sites"])

    def test_toggle_and_delete(self):
        self.add(page=rss("Junior dev"))
        key, = b.CUSTOM
        self.press(f"jsite:{key}")
        self.assertNotIn(key, self.store.get_chat(OWNER)["junior_sites"])
        self.press(f"jsite:{key}")
        self.press(f"delsite:{key}")
        self.assertIn("Удалить сайт?", self.tg.windows[-1][0])
        self.assertIn(key, b.CUSTOM)
        self.press(f"delsite!:{key}")
        self.assertEqual(b.CUSTOM, {})
        self.assertNotIn(key, self.store.get_chat(OWNER)["junior_sites"])
        self.press(f"delsite:{key}")
        self.assertEqual(self.tg.notes[-1], "Сайта уже нет")

    def test_why_not_added(self):
        self.net["https://jobs.example.org"] = "<html><title>Praca</title></html>"
        self.add(text="jobs.example.org")
        self.assertIn("не нашлось RSS", self.tg.sent[-1])
        self.assertIn("Причина", self.tg.sent[-1])
        self.assertIn("<title>Praca", self.web.prompt())
        self.assertEqual(b.CUSTOM, {})

    def test_forbidden_by_robots(self):
        self.net["https://jobs.example.org/robots.txt"] = "User-agent: *\nDisallow: /feed"
        self.add(page=rss("Junior dev"))
        self.assertIn("запрещено в robots.txt", self.tg.sent[-1])
        self.assertNotIn(FEED, self.asked)

    def test_forbidden_after_redirect(self):
        self.net["https://jobs.example.org/robots.txt"] = "User-agent: *\nDisallow: /feed/"
        self.net[FEED] = (rss("Junior dev"), FEED + "/")
        self.add()
        self.assertIn("запрещено в robots.txt", self.tg.sent[-1])

    def test_bad_links(self):
        for text, error in (("привет", "не похоже"), ("http://192.168.0.1/", "не похоже"),
                            ("https://www.pracuj.pl/praca", "уже есть")):
            self.add(text=text)
            self.assertIn(error, self.tg.sent[-1])
            self.assertEqual(self.bot.awaiting[OWNER], ("site", True))

    def test_only_owner(self):
        with mock.patch(b.__name__ + ".OWNER_CHAT_ID", "5"):
            self.press("newsite:it")
            self.assertEqual(self.tg.notes[-1], "Только для владельца")
            self.press("jsites")
            self.assertNotIn("newsite:it", self.buttons().values())


class Checking(SiteCase):
    def check(self, it=True):
        self.later()
        if it:
            self.bot.check_it(lambda *args: [])
        else:
            self.bot.check_once(lambda *args: ([], 1))
        self.finish()

    def test_only_new_jobs_come_once(self):
        for it in (True, False):
            with self.subTest(it=it):
                self.tg.sent.clear()
                b.CUSTOM.clear()
                self.add(it, page=rss("Junior old"))
                self.store.update_chat(OWNER, reset_baseline=False, active=int(not it), it_active=int(it),
                                       categories=["all"])
                self.check(it)
                self.assertEqual(self.offers(), [])
                self.net[FEED] = rss("Junior old", "Junior new" + str(it))
                self.check(it)
                self.check(it)
                sent, = self.offers()
                self.assertIn("Junior new", sent)

    def test_site_is_not_asked_too_often(self):
        self.add(page=rss("Junior old"))
        self.store.update_chat(OWNER, reset_baseline=False, it_active=1)
        self.asked.clear()
        for _ in range(3):
            self.bot.check_it(lambda *args: [])
        self.assertEqual(self.asked, [FEED])

    def test_failure_is_explained_once(self):
        self.add(page=rss("Junior old"))
        self.store.update_chat(OWNER, reset_baseline=False, it_active=1)
        self.net[FEED] = http_error(403, "Forbidden")
        self.check()
        self.net[FEED] = http_error(403, "Forbidden")
        self.check()
        reports = [t for t in self.tg.sent if "ошибка при проверке" in t]
        self.assertEqual(len(reports), 1)
        self.assertIn("HTTP 403 Forbidden", reports[0])
        self.assertIn("Причина", reports[0])

    def test_short_network_failure_is_not_reported(self):
        self.add(page=rss("Junior old"))
        self.store.update_chat(OWNER, reset_baseline=False, it_active=1)
        self.net[FEED] = urllib.error.URLError("no network")
        self.check()
        self.assertFalse([t for t in self.tg.sent if "ошибка при проверке" in t])
        self.check()
        self.assertTrue([t for t in self.tg.sent if "ошибка при проверке" in t])

    def test_buttons_show_its_jobs(self):
        self.add(page=rss("Junior one"))
        with mock.patch(b.__name__ + ".junior_feeds", lambda *args: []):
            self.press("junior")
        self.assertIn("Junior one", self.offers()[0])
        self.tg.sent.clear()
        b.CUSTOM.clear()
        self.add(False, page=rss("Magazynier"))
        self.press("find:all")
        self.assertTrue([t for t in self.offers() if "Magazynier" in t])

    def test_scan(self):
        self.add(page=rss("Junior one"))
        key, = b.CUSTOM
        self.press("audit")
        self.assertIn(f"audit:{key}", self.buttons().values())
        self.press(f"audit:{key}")
        self.assertIn("🟢 jobs.example.org · вакансий: 1", self.tg.sent[-1])
        self.net[FEED] = "<html>nowa strona</html>"
        self.press(f"audit:{key}")
        self.assertIn("🔴 jobs.example.org", self.tg.sent[-2])
        self.assertIn("nowa strona", self.web.prompt(-1))
        self.assertIn("Причина", self.tg.sent[-1])

    def test_link_names_the_site(self):
        self.assertEqual(b.site_name("https://www.jobs.example.org/j/1"), "jobs.example.org")
        self.assertEqual(b.site_name("https://www.olx.pl/oferta/1"), "OLX")


# тесты базового класса идут в своём файле
del AuditTest

if __name__ == "__main__":
    unittest.main()
