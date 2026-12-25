# JobBot

A Telegram bot that sends you new jobs from olx.pl, pracuj.pl, RocketJobs and IT job boards (Warsaw, Poznań, Wrocław, Kraków).
Everyone runs their own: your Telegram bot, your Gemini key, your settings and database.
One file, all it needs is Python 3.9+, and `start.bat` installs that for you. The bot speaks Russian, so the button names below are in Russian too.

## How to run it (Windows)

1. Message **@BotFather** in Telegram, send `/newbot`, pick a name and copy the token.
2. On the repo page click **Code → Download ZIP** and unzip it.
3. Run `start.bat`. If there's no Python 3.9+, it offers to install it: `Y` for yes, `N` for no.
   It installs with winget, for the current user only. If that fails, the python.org page opens.
4. `start.bat` creates `Files\.env` and opens it in Notepad: paste the token after `BOT_TOKEN=`, save, go back to the `start.bat` window and press any key.
5. Send your bot `/start`. It replies with your ID: put it after `ALLOWED_USERS=` in `Files\.env`,
   then `stop.bat` and `start.bat`. The bot only answers people whose ID is on that line.
6. Pick one or more cities and hit **Запуск (IT)**, **Запуск (другая работа)** or both: the two feeds are separate, each has its own settings.
   For non-IT jobs pick categories first: **Настройки → Настройки (другая работа)**.
7. For the «Объяснение» button: **Настройки → Gemini → Ключ API**, send your key.
   Free key: [aistudio.google.com/apikey](https://aistudio.google.com/apikey).

Without Windows: `cd Files`, copy `.env.example` to `.env`, fill it in, `python3 olx_jobs_bot.py`.

The bot works while the PC is on and the script is running. To stop it: `stop.bat`.
Don't give `.env` and `olx_bot.db` to anyone: your token, key and applications are in there. They don't get into git.

## What it does

- Sends only new jobs, no duplicates and no bumped old ones. Whatever came out while the PC was asleep arrives once it wakes up.
- Two feeds, you can run both: **IT** and **другая работа** (non-IT jobs). The same job never comes twice.
- **City** is picked in the main menu, you can pick several. It's the same for everything: both feeds, **Свежие вакансии** and **IT**. You always get your cities + remote jobs from all over Poland.
- **Настройки (IT)**: level (intern and Junior by default) and sites: OLX, Pracuj, RocketJobs, JustJoin, NoFluffJobs, Bulldogjob, theprotocol.
  **Только аналитики** is business and system analysts only. The «IT» button uses the same settings.
- **Настройки (другая работа)**: OLX, Pracuj and RocketJobs (no e-commerce there), level and categories: physical work, e-commerce, construction, sales, reception, everything (except IT).
- **Уровень** (level): no experience / internship, Junior, Middle, Senior. Pick several, or none for any level.
- **Требования** (requirements): hide jobs that ask for a driving licence, experience, sanepid, UDT, student status or your own car. Works for both feeds. With Middle or Senior the experience filter is ignored.
- **Только с телефоном** (only with a phone number): for OLX in the non-IT feed.
- **Описание**: the job text translated into Russian.
- **Объяснение**: Gemini tells you in short what the job is and whether it's worth it, plus contract, pay, schedule and district.
  The key, «О себе» (about you) and the prompt are in **Настройки → Gemini**, every chat has its own.
  «О себе» is your IT experience: only IT jobs are judged by it, it doesn't affect the search.
- **Откликнулся / Интересно / Не интересно** (applied / interesting / not interested): take the job out of the chat. Applications get statuses, notes and a reminder after 7 days.
- **История** in the menu opens three things: **Интересно** (saved jobs, they open in full, and you can mark one as applied or remove it right there), **Мои отклики** (applications) and **История парсера** (jobs the bot sent, the last 30 days).
- **Свежие вакансии**: the 5 newest non-IT jobs in a category.
- **IT**: 5 fresh IT jobs right now. Nothing you've already got. IT applications are kept separately in **Мои отклики → IT**.
- **Настройки (IT)** or **(другая работа)** → **Сайты → Добавить сайт** adds a site. Pick **RSS** (the bot finds the feed by itself) or **HTML-парсинг** (no feed: it takes the list of jobs right from the page, first page only), then send a link. It follows robots.txt and checks the site every 30 minutes. The bot can't tell the city there, so link to the section for yours, and read the site's terms first. Pages that build the list with scripts won't work. **Удалить** in the same window removes any sites you tick, built-in ones too, and **Вернуть** brings them back. If the site can't be added or stops working, you get the reason with a comment from Gemini. Like **Скан**, it's for the owner only.
- **Настройки → Скан**: checks whether a site still works, one site or all of them (**Полный скан**). You get the status and how many jobs are on the first page for Warsaw (your cities and filters don't matter here). Nothing is sent or marked as seen.
  A site changed and the bot can't read it: Gemini says what broke and suggests a diff. The bot never changes its own code. No Gemini key, no diagnosis, but the check still works.
  A site didn't load (403, 429, timeout): you see the error as is.

## Commands

| | |
|---|---|
| `/settings` | menu |
| `/my` | my applications |
| `/junior` | 5 fresh IT jobs |
| `/add link title` | add an application by hand |
| `/status` | current settings |
| `/pause` | stop both feeds |
| `/resume` | menu with the start buttons |

## .env settings

| | default | |
|---|---|---|
| `BOT_TOKEN` | — | token from @BotFather |
| `ALLOWED_USERS` | empty = nobody | Telegram IDs the bot answers, separated by commas |
| `OWNER_CHAT_ID` | the ID from `ALLOWED_USERS` if there's only one | who gets **Скан** when the bot has several users |
| `POLL_INTERVAL` | `120` | how often to check the sites, seconds (60 or more) |
| `MAX_PER_CYCLE` | `25` | most jobs per check |
| `DB_PATH` | `olx_bot.db` | database file |
| `GEMINI_MODEL` | `gemini-3.5-flash-lite` | Gemini model |

Cities and categories are at the top of `olx_jobs_bot.py` (`CITIES`, `CATEGORIES`, `PRACUJ_CATEGORIES`, `ROCKET_MAIN`).

Tests, no network needed: `cd Files`, then `python -m unittest discover tests`.
