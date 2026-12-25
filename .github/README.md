# JobBot

A Telegram bot that hunts for jobs in Warsaw, Poznań, Wrocław and Kraków for you: OLX, Pracuj, RocketJobs and IT job boards. A new job comes out, the bot sends it to you.

There's no shared bot. You set up your own, it runs on your PC and writes only to you. It speaks Russian, so the button names below are in Russian too.

## Create a bot

Open [@BotFather](https://t.me/BotFather) in Telegram.

1. Send `/newbot`.
2. Type a name, anything goes.
3. Type a username, it has to end with `bot`. For example, `vasya_job_bot`.
4. Copy the token, it looks like `123456789:AAH...`. Don't give it to anyone: whoever has the token has the bot.

## Run it

You need Windows. Nothing to install up front: Python downloads itself.

1. Download the repo and unzip it.
2. Run `start.bat`. If there's no Python on your PC, it asks whether to install it: press `Y` and it does the rest.
3. Notepad opens with the settings (`Files\.env`, `start.bat` creates it, nothing to rename). Delete the sample after `BOT_TOKEN=`, paste your token, save (`Ctrl+S`). Go back to the black window and press any key: the bot starts.
4. Send your bot `/start`. It replies with your ID, copy it.
5. Open `Files\.env` in Notepad again, paste the ID after `ALLOWED_USERS=`, save. Then `stop.bat` and `start.bat` again.
6. `/start` once more: pick a city, or several, and hit **Запуск (IT)**, **Запуск (другая работа)** (non-IT jobs) or both. For non-IT jobs pick categories in the settings first.

PC is off, the bot is asleep. To stop it yourself, run `stop.bat`.

## Job explanations

The «Объяснение» button tells you in short what the job is and whether it's worth it. It needs a free key: get one [here](https://aistudio.google.com/apikey) and send it to the bot in **Настройки → Gemini → Ключ API**.

Looking for an IT job? Tell the bot about your experience and it will check whether the job suits you: **Настройки → Gemini → О себе**, then a few words about your experience and skills in the next message. For example:

> Studying programming, know Python and SQL, no commercial experience. Polish B1, English B2.

It doesn't affect the search or non-IT jobs: only the settings matter there.

Something changed? Go there and send it again, the old text gets replaced. It goes to Gemini, so no passport numbers or addresses.

## A site went quiet

**Настройки (IT)** or **(другая работа)** → **Сайты → Добавить сайт** adds a site. Pick **RSS** (the bot finds the feed by itself) or **HTML-парсинг** (no feed: it takes the list of jobs right from the page, first page only), then send a link. It follows robots.txt and checks the site every 30 minutes. The bot can't tell the city there, so link to the section for yours, and read the site's terms first. Pages that build the list with scripts won't work. **Удалить** in the same window removes any sites you tick, built-in ones too, and **Вернуть** brings them back. If the site can't be added or stops working, you get the reason with a comment from Gemini. Like **Скан**, it's for the owner only.

**Настройки → Скан** checks one site or all of them and shows how many jobs the bot sees there. If a site changed and the bot can't read it anymore, Gemini says what broke and suggests a fix. The bot never changes its own code.

What else it can do and how to run it without Windows: [here](/Files/README.md).
