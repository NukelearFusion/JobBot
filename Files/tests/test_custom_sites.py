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


def page(*names, menu=("O nas", "Kontakt", "Regulamin", "Polityka prywatności")):
    """Обычная страница с вакансиями: меню, карточки, «Czytaj więcej» и подвал с городами."""
    links = lambda items: "".join(f'<li><a href="/m/{i}">{item}</a>' for i, item in enumerate(items))
    cards = "".join(f'<div class="card c{i}"><h2><a class="t{i} title" href="/praca/{n.replace(" ", "-")}?s={id(names)}">{n}</a></h2>'
                    f'<span>Firma {n[-1]}</span><p>Poznań<br>5000 zł<a class="more" href="/praca/{n.replace(" ", "-")}">Czytaj więcej</a></div>'
                    for i, n in enumerate(names))
    return (f"<html><head><title>x</title><script>var a = '<a href=/js>Skrypt nie jest linkiem</a>'</script></head><body>"
            f"<nav><ul>{links(menu)}</ul></nav><main>{cards}</main><div class=cities>{links(['Praca Poznań', 'Praca Łódź', 'Praca Opole'])}"
            f"</div><footer><a href='/f'>Bardzo długi link w stopce strony numer jeden</a></footer></body></html>")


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

    def add(self, it=True, text=FEED, page=None, way="rss"):
        if page:
            self.net[FEED] = page
        self.press(f"newsite:{'it' if it else 'main'}:{way}")
        self.write(text)

    def write(self, text):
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
        self.assertIn("Вакансий: 2, под твои фильтры подходят: 1", "\n".join(self.tg.sent))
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

    def test_toggle(self):
        self.add(page=rss("Junior dev"))
        key, = b.CUSTOM
        self.press(f"jsite:{key}")
        self.assertNotIn(key, self.store.get_chat(OWNER)["junior_sites"])
        self.press(f"jsite:{key}")
        self.assertIn(key, self.store.get_chat(OWNER)["junior_sites"])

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
            self.assertEqual(self.bot.awaiting[OWNER], ("site", True, "rss"))

    def test_only_owner(self):
        with mock.patch(b.__name__ + ".OWNER_CHAT_ID", "5"):
            for data in ("newsite:it", "newsite:it:html"):
                self.press(data)
                self.assertEqual(self.tg.notes[-1], "Только для владельца")
            self.assertEqual(self.bot.awaiting, {})
            self.press("jsites")
            self.assertNotIn("newsite:it", self.buttons().values())


class DeleteAndReturn(SiteCase):
    def chat(self):
        return self.store.get_chat(OWNER)

    def test_built_in_and_added(self):
        self.add(page=rss("Junior dev"))
        key, = b.CUSTOM
        self.store.update_chat(OWNER, reset_baseline=False, it_active=1)
        self.press("jsites")
        self.assertEqual(self.buttons()["Удалить"], "delsites:it")
        self.assertNotIn("Вернуть", self.buttons())
        self.press("delsites:it")
        self.press("delsites!:it")
        self.assertEqual(self.tg.notes[-1], "Сначала отметь сайты")
        for site in ("olx", "bulldog", "bulldog", key):  # второе нажатие снимает галочку
            self.press(f"delsites:it:{site}")
        self.assertEqual({t for t in self.buttons() if "✅" in t}, {"✅ OLX", "✅ jobs.example.org"})
        self.assertIn("olx", self.chat()["junior_sites"])  # пока только отмечено
        self.press("delsites!:it")
        self.assertFalse({"olx", key} & set(self.chat()["junior_sites"]))
        self.assertEqual((self.chat()["it_base"], self.chat()["it_active"]), (1, 1))
        self.assertFalse({"jsite:olx", f"jsite:{key}"} & set(self.buttons().values()))
        self.assertEqual(self.buttons()["Вернуть"], "retsites:it")
        self.press("jsite:olx")  # кнопка из старого окна
        self.assertNotIn("olx", self.chat()["junior_sites"])
        self.press("srcs")
        self.assertIn("src:olx", self.buttons().values())  # другое окно не тронуто
        self.press("audit")
        self.assertIn("audit:olx", self.buttons().values())
        self.assertNotIn(f"audit:{key}", self.buttons().values())

        store = b.Storage(self.store.db.execute("PRAGMA database_list").fetchone()[2])  # перезапуск
        self.addCleanup(store.db.close)
        self.assertIn(key, b.CUSTOM)
        self.press("retsites:it")
        self.assertEqual([v for v in self.buttons().values() if v.startswith("retsites:")], ["retsites:it:olx", f"retsites:it:{key}"])
        self.press("retsites:it:olx")
        self.press(f"retsites:it:{key}")
        self.press("retsites!:it")
        self.assertLessEqual({"olx", key}, set(self.chat()["junior_sites"]))
        self.assertEqual((self.chat()["deleted_sites"], self.chat()["it_base"]), ([], 1))
        self.assertNotIn("Вернуть", self.buttons())

    def test_all_sites_deleted_means_pause(self):
        self.store.update_chat(OWNER, reset_baseline=False, active=1)
        self.press("delsites:main")
        for site in b.MAIN_SITES:
            self.press(f"delsites:main:{site}")
        self.press("delsites!:main")
        self.assertIn("на паузе", self.tg.notes[-1])
        self.assertEqual((self.chat()["active"], self.chat()["sources"]), (0, []))
        self.assertNotIn("Удалить", self.buttons())
        self.press("retsites:main")
        self.press("retsites:main:olx")
        self.press("retsites!:main")
        self.assertEqual(self.chat()["sources"], ["olx"])

    def test_deleted_site_is_added_again(self):
        self.add(page=rss("Junior dev"))
        old, = b.CUSTOM
        for data in ("delsites:it", f"delsites:it:{old}", "delsites!:it"):
            self.press(data)
        self.add()
        new, = b.CUSTOM
        self.assertNotEqual(old, new)
        self.assertIn(new, self.chat()["junior_sites"])
        self.assertEqual(self.chat()["deleted_sites"], [])

    def test_button_of_an_old_message(self):
        self.press("delsite:site1")
        self.assertIn("audit", self.buttons().values())


class AnotherLink(SiteCase):
    """Ссылка не подошла: есть «Назад», а следующая ссылка сразу проверяется."""

    def setUp(self):
        super().setUp()
        self.keyboards = []
        send = self.tg.send
        self.tg.send = lambda chat, text, keyboard=None, **kw: (self.keyboards.append(keyboard), send(chat, text, keyboard))[1]

    def back(self):
        return [b["callback_data"] for row in self.keyboards[-1] or [] for b in row]

    def test_next_link_is_checked_at_once(self):
        for it, way in ((True, "rss"), (False, "html")):
            with self.subTest(it=it, way=way):
                b.CUSTOM.clear()
                self.net.clear()
                self.add(it, "broken.example.org", way=way)
                self.assertIn("не добавлен", self.tg.sent[-1])
                self.assertIn("другую ссылку", self.tg.sent[-1])
                self.assertEqual(self.back(), ["newsite:it" if it else "newsite:main"])
                self.net[FEED] = rss("Junior dev") if way == "rss" else page("Junior dev A", "Senior dev B", "Magazynier C")
                self.write(FEED)
                self.finish()
                self.assertEqual([s["it"] for s in b.CUSTOM.values()], [it])
                self.assertEqual(self.bot.awaiting, {})

    def test_same_site_and_crash(self):
        self.add(page=rss("Junior dev"))
        self.add()
        self.assertIn("уже добавлен", self.tg.sent[-1])
        self.assertEqual((self.back(), self.bot.awaiting[OWNER]), (["newsite:it"], ("site", True, "rss")))
        with mock.patch(b.__name__ + ".find_feed", side_effect=RuntimeError):
            self.add()
        self.assertIn("Не удалось", self.tg.sent[-1])
        self.assertEqual((self.back(), self.bot.awaiting[OWNER]), (["newsite:it"], ("site", True, "rss")))

    def test_other_input_is_not_replaced(self):
        def slow(url):
            self.bot.awaiting[OWNER] = ("ai", "gemini_key", 7)
            raise b.SiteError("нет")
        with mock.patch(b.__name__ + ".find_feed", slow):
            self.add()
        self.assertEqual(self.bot.awaiting[OWNER], ("ai", "gemini_key", 7))
        self.assertNotIn("другую ссылку", self.tg.sent[-1])
        self.assertEqual(self.back(), ["newsite:it"])

    def test_choice_of_the_way(self):
        self.press("newsite:main")
        self.assertEqual(self.buttons(), {"RSS": "newsite:main:rss", "HTML-парсинг": "newsite:main:html", "‹ Сайты": "srcs"})
        self.assertEqual(self.bot.awaiting, {})
        self.press("newsite:main:html")
        self.assertEqual(self.buttons(), {"‹ Назад": "newsite:main"})
        self.press("newsite:main")
        self.assertEqual(self.bot.awaiting, {})


class HtmlPage(SiteCase):
    URL = "https://jobs.example.org/oferty?miasto=poznan"
    NAMES = ("Junior tester A", "Junior analityk B", "Magazynier C")

    def test_list_is_found_among_other_links(self):
        rule, entries = b.page_entries(page(*self.NAMES), self.URL)
        self.assertEqual([e["title"] for e in entries], list(self.NAMES))
        self.assertEqual(entries[0]["details"], ["Firma A", "Poznań", "5000 zł", "Czytaj więcej"])
        self.assertTrue(entries[0]["url"].startswith("https://jobs.example.org/praca/Junior-tester-A?s="))
        self.assertEqual(entries[0]["key"], "https://jobs.example.org/praca/Junior-tester-A")
        self.assertEqual(rule, "/h2 div main||title")

    def test_whole_card_is_a_link(self):
        text = "".join(f'<li><a href="/j?id={i}"><img src=x><h3>Oferta {n}</h3><p>Opis</a>' for i, n in enumerate("ABCD"))
        rule, entries = b.page_entries(f"<ul>{text}</ul>", self.URL)
        self.assertEqual([(e["title"], e["key"]) for e in entries][:2], [
            ("Oferta A", "https://jobs.example.org/j?id=0"), ("Oferta B", "https://jobs.example.org/j?id=1")])
        self.assertEqual((rule[0], entries[0]["details"]), ("?", ["Opis"]))

    def test_no_list(self):
        for text in ("", "<div id=root></div>", rss("a"), "<a href='/a'>Jedna oferta pracy</a>", "</a></div><a href='http://[x'>zły"):
            with self.subTest(text[:20]), self.assertRaisesRegex(ValueError, "не видно списка"):
                b.page_entries(text, self.URL)

    def test_only_new_jobs_and_never_the_menu(self):
        for it in (True, False):
            with self.subTest(it=it):
                self.tg.sent.clear()
                b.CUSTOM.clear()
                self.net[self.URL] = page(*self.NAMES)
                self.add(it, self.URL, way="html")
                self.assertIn("Первые:\nJunior tester A\nJunior analityk B", self.tg.sent[-2])
                self.store.update_chat(OWNER, reset_baseline=False, active=int(not it), it_active=int(it), categories=["all"])

                def check():
                    for site in b.CUSTOM.values():
                        site["next"] = 0
                    self.bot.check_it(lambda *args: []) if it else self.bot.check_once(lambda *args: ([], 1))
                    self.finish()

                check()
                self.assertEqual(self.offers(), [])
                self.net[self.URL] = page("Junior nowy" + str(it), *self.NAMES, menu=["Bardzo długa pozycja menu numer " + c for c in "abcdefgh"])
                check()
                check()
                sent, = self.offers()
                self.assertIn("Junior nowy", sent)
                self.net[self.URL] = "<ul><li><a href=/x>Zupełnie inna strona A</a><li><a href=/y>Zupełnie inna strona B</a><li><a href=/z>Zupełnie inna strona C</a></ul>"
                check()
                self.assertEqual(len(self.offers()), 1)
                self.assertIn("больше нет списка", self.tg.sent[-1])

    def test_survives_restart_and_scan(self):
        self.net[self.URL] = page(*self.NAMES)
        self.add(text=self.URL, way="html")
        path = self.store.db.execute("PRAGMA database_list").fetchone()[2]
        store = b.Storage(path)
        self.addCleanup(store.db.close)
        key, = b.CUSTOM
        self.assertEqual(b.CUSTOM[key]["rule"], "/h2 div main||title")
        self.press(f"audit:{key}")
        self.assertIn("🟢 jobs.example.org · вакансий: 3", self.tg.sent[-1])

    def test_old_database_gets_the_column(self):
        self.store.db.execute("ALTER TABLE sites DROP COLUMN rule")
        self.store.db.execute("INSERT INTO sites (chat_id, it, title, url) VALUES (?, 1, 'x', ?)", (OWNER, FEED))
        self.store.db.commit()
        store = b.Storage(self.store.db.execute("PRAGMA database_list").fetchone()[2])
        self.addCleanup(store.db.close)
        self.assertEqual([s["rule"] for s in b.CUSTOM.values()], [""])

    def test_forbidden_and_robot_check(self):
        self.net["https://jobs.example.org/robots.txt"] = "User-agent: *\nDisallow: /oferty"
        self.add(text=self.URL, way="html")
        self.assertIn("запрещено в robots.txt", self.tg.sent[-1])
        self.assertNotIn(self.URL, self.asked)
        del self.net["https://jobs.example.org/robots.txt"]
        self.net[self.URL] = "<title>Just a moment...</title>"
        self.add(text=self.URL, way="html")
        self.assertIn("проверка на робота", self.tg.sent[-1])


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
