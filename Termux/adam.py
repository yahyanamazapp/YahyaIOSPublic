#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Адам для Termux (Android).

Что умеет:
  • загружает время намаза для Назрани (aladhan.com) и шлёт уведомления в момент намаза;
  • в течение дня присылает хадисы из «Сахих аль-Бухари»;
  • отвечает на текстовые команды в чате и озвучивает ответы (termux-tts-speak).

Запуск:
  python adam.py            # чат + уведомления в фоне
  python adam.py --daemon   # только уведомления, без чата
  python adam.py --silent   # без озвучки

Нужен пакет termux-api и приложение Termux:API.
"""

import datetime as dt
import json
import re
import shutil
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

# ---------------------------------------------------------------- настройки

CITY = "Назрань"
LAT, LON = 43.2261, 45.0658
METHOD = 1
TZ = ZoneInfo("Europe/Moscow")

STATE_DIR = Path.home() / ".adam"
CACHE_DIR = STATE_DIR / "prayers"

PRAYER_KEYS = [
    ("Fajr", "Фаджр"),
    ("Dhuhr", "Зухр"),
    ("Asr", "Аср"),
    ("Maghrib", "Магриб"),
    ("Isha", "Иша"),
]
HADITH_TIMES = [(10, 0), (14, 30), (19, 30)]
SCHEDULE_DAYS = 9

HADITHS = [
    "Поистине, дела оцениваются по намерениям, и каждому человеку достанется лишь то, что он намеревался обрести.",
    "Ислам основывается на пяти [столпах]: свидетельстве, что нет божества, кроме Аллаха, и что Мухаммад — Посланник Аллаха; совершении намаза; выплате закята; совершении хаджа и соблюдении поста в Рамадан.",
    "Никто из вас по-настоящему не уверует, пока не полюбит для своего брата того же, что любит для себя.",
    "Мусульманин — тот, от языка и рук которого не страдают другие мусульмане.",
    "Кто уверовал в Аллаха и в Последний день, пусть говорит благое или молчит; кто уверовал в Аллаха и в Последний день, пусть хорошо относится к соседу; кто уверовал в Аллаха и в Последний день, пусть оказывает гостеприимство гостю.",
    "Лучший из вас — тот, кто изучил Коран и научил ему [других].",
    "Не уверует никто из вас, пока не станет любить меня больше, чем своего отца, своих детей и всех людей.",
    "Два слова, любимые Милостивым, лёгкие для языка, тяжёлые на весах: «Пречист Аллах и хвала Ему», «Пречист Аллах Великий».",
    "Кто совершит намаз утром (фаджр) и намаз после полудня (аср), тот войдёт в Рай.",
    "Кто постится в Рамадан с верой и надеждой на награду Аллаха, тому будут прощены его прежние грехи.",
    "Кто выстаивает ночные молитвы в Рамадан с верой и надеждой на награду Аллаха, тому будут прощены его прежние грехи.",
    "Не гневайся.",
    "Сильный не тот, кто одолевает людей, а тот, кто владеет собой, когда его охватывает гнев.",
    "Богатство — не в изобилии имущества, а в достаточности души.",
    "Не завидуйте друг другу, не ненавидьте друг друга, не отворачивайтесь друг от друга и будьте, о рабы Аллаха, братьями.",
    "Самые любимые для Аллаха дела — те, что совершаются постоянно, даже если их немного.",
    "Кто построит мечеть ради Аллаха, Аллах построит ему [жилище] в Раю.",
    "Кто замыслил доброе дело и совершил его, тому Аллах запишет от десяти до семисот наград.",
    "Доброе слово — милостыня.",
    "Кто хочет, чтобы увеличился его удел и продлилась его жизнь, пусть поддерживает родственные связи.",
    "Не разрешается мусульманину быть в ссоре с другим мусульманином дольше трёх дней.",
    "Кто совершит хадж, не сквернословя и не греша, вернётся таким, каким его родила мать.",
    "Умра от одной до следующей — искупление тому, что между ними.",
    "Кто сто раз в день скажет «Пречист Аллах и хвала Ему», с того будут стёрты его прегрешения, даже если они подобны пене морской.",
    "Я и опекун сироты будем в Раю вот так, — и Пророк, да благословит его Аллах и приветствует, показал два пальца.",
    "Поистине, Аллах не забирает знание, вырывая его из сердец, а забирает его со смертью знающих, пока не останется ни одного знающего, и люди возьмут невежественных руководителей.",
    "Кто не проявляет милосердия к людям, к тому не проявит милосердия Аллах.",
    "Поистине, Аллах любит, когда раб его проявляет терпение и довольство тем, что ему дано.",
]

WEATHER_WORDS = {
    0: "ясно", 1: "малооблачно", 2: "переменная облачность", 3: "пасмурно",
    45: "туман", 48: "туман", 51: "морось", 53: "морось", 55: "морось",
    56: "ледяная морось", 57: "ледяная морось", 61: "небольшой дождь",
    63: "дождь", 65: "сильный дождь", 66: "ледяной дождь", 67: "ледяной дождь",
    71: "небольшой снег", 73: "снег", 75: "сильный снег", 77: "снежная крупа",
    80: "ливень", 81: "ливень", 82: "сильный ливень", 85: "снегопад",
    86: "снегопад", 95: "гроза", 96: "гроза с градом", 99: "гроза с градом",
}

VOICE_ENABLED = True


# ---------------------------------------------------------------- termux-api

def run_command(command):
    try:
        subprocess.run(command, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except FileNotFoundError:
        pass


def notify(title, content):
    print(f"\n[{title}] {content}\n")
    if shutil.which("termux-notification"):
        run_command([
            "termux-notification",
            "--title", title,
            "--content", content,
            "--priority", "high",
            "--sound",
        ])


def speak(text):
    if not VOICE_ENABLED:
        return
    if shutil.which("termux-tts-speak"):
        run_command(["termux-tts-speak", "-l", "ru-RU", text])


# ---------------------------------------------------------------- время намаза

def fetch_month(year, month):
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache = CACHE_DIR / f"{year}-{month:02d}.json"
    if cache.exists():
        try:
            return json.loads(cache.read_text("utf-8"))
        except Exception:
            pass

    query = urllib.parse.urlencode({
        "latitude": LAT,
        "longitude": LON,
        "method": METHOD,
        "month": month,
        "year": year,
    })
    url = "https://api.aladhan.com/v1/calendar?" + query
    try:
        with urllib.request.urlopen(url, timeout=20) as response:
            data = json.load(response)
    except Exception:
        return None

    days = []
    for day in data.get("data", []):
        timings = day.get("timings", {})
        times = {}
        for key, _ in PRAYER_KEYS:
            raw = str(timings.get(key, "")).split(" ")[0]
            if re.fullmatch(r"\d{1,2}:\d{2}", raw):
                times[key] = raw
        if times:
            days.append({"date": day["date"]["gregorian"]["date"], "times": times})

    if days:
        cache.write_text(json.dumps(days, ensure_ascii=False), "utf-8")
    return days or None


def load_schedule():
    today = dt.datetime.now(TZ).date()
    horizon = today + dt.timedelta(days=SCHEDULE_DAYS)
    months = {(today.year, today.month), (horizon.year, horizon.month)}

    result = []
    for year, month in months:
        days = fetch_month(year, month)
        if not days:
            continue
        for day in days:
            try:
                date = dt.datetime.strptime(day["date"], "%d-%m-%Y").date()
            except ValueError:
                continue
            for key, name in PRAYER_KEYS:
                raw = day["times"].get(key)
                if not raw:
                    continue
                hour, minute = map(int, raw.split(":"))
                when = dt.datetime(date.year, date.month, date.day, hour, minute, tzinfo=TZ)
                result.append({"key": key, "name": name, "when": when})

    result.sort(key=lambda item: item["when"])
    return result


def time_text(when):
    return when.astimezone(TZ).strftime("%H:%M")


# ---------------------------------------------------------------- планировщик

class Scheduler(threading.Thread):

    def __init__(self):
        super().__init__(daemon=True)
        self.schedule = []
        self.fired = set()
        self.lock = threading.Lock()

    def refresh(self):
        schedule = load_schedule()
        if schedule:
            with self.lock:
                self.schedule = schedule
        return schedule

    def upcoming(self, count=5):
        now = dt.datetime.now(TZ)
        with self.lock:
            return [p for p in self.schedule if p["when"] > now][:count]

    def today(self):
        now = dt.datetime.now(TZ)
        with self.lock:
            return [p for p in self.schedule if p["when"].date() == now.date()]

    def run(self):
        while True:
            try:
                now = dt.datetime.now(TZ)
                with self.lock:
                    last = self.schedule[-1]["when"] if self.schedule else None
                if last is None or last < now + dt.timedelta(hours=1):
                    self.refresh()
                self.check(now)
            except Exception:
                pass
            time.sleep(15)

    def check(self, now):
        with self.lock:
            schedule = list(self.schedule)

        for prayer in schedule:
            key = ("prayer", prayer["key"], prayer["when"].isoformat())
            if key in self.fired:
                continue
            delta = (now - prayer["when"]).total_seconds()
            if 0 <= delta < 90:
                self.fired.add(key)
                notify("Настало время намаза", f"Время намаза «{prayer['name']}» — {CITY}.")

        day = now.date()
        day_number = day.timetuple().tm_yday
        for slot_index, (hour, minute) in enumerate(HADITH_TIMES):
            slot = dt.datetime(day.year, day.month, day.day, hour, minute, tzinfo=TZ)
            key = ("hadith", slot.isoformat())
            if key in self.fired:
                continue
            delta = (now - slot).total_seconds()
            if 0 <= delta < 90:
                self.fired.add(key)
                hadith = HADITHS[(day_number * len(HADITH_TIMES) + slot_index) % len(HADITHS)]
                notify("Хадис из «Сахих аль-Бухари»", hadith)


# ---------------------------------------------------------------- ответы Адама

def plural(number, one, few, many):
    last_two = number % 100
    last = number % 10
    if last == 1 and last_two != 11:
        return one
    if 2 <= last <= 4 and not 12 <= last_two <= 14:
        return few
    return many


def weather_reply():
    url = "https://api.open-meteo.com/v1/forecast?" + urllib.parse.urlencode({
        "latitude": LAT,
        "longitude": LON,
        "current": "temperature_2m,apparent_temperature,weather_code",
        "timezone": "Europe/Moscow",
    })
    try:
        with urllib.request.urlopen(url, timeout=15) as response:
            data = json.load(response)
        current = data["current"]
        condition = WEATHER_WORDS.get(int(current.get("weather_code", -1)), "облачно")
        temperature = round(float(current["temperature_2m"]))
        feels = round(float(current["apparent_temperature"]))
        return f"Сейчас в {CITY} {condition}, {temperature}°, ощущается как {feels}°."
    except Exception:
        return "Не получилось узнать погоду. Проверьте интернет."


def parse_delay(text):
    """Читает «через 10 минут», «через полчаса», «на 2 часа» в секунды."""
    words = {
        "один": 1, "одну": 1, "час": 1, "два": 2, "две": 2, "три": 3, "четыре": 4,
        "пять": 5, "десять": 10, "пятнадцать": 15, "двадцать": 20, "тридцать": 30,
        "полчаса": 30, "сорок": 40, "сорок пять": 45, "шестьдесят": 60,
    }
    units = r"(секунд\w*|сек|минут\w*|мин|час\w*)"
    if "полчаса" in text:
        return 30 * 60
    match = re.search(r"(\d+|сорок пять|[а-я]+)\s*" + units, text)
    if not match:
        return None
    raw_number, raw_unit = match.group(1), match.group(2)
    if raw_number.isdigit():
        value = int(raw_number)
    else:
        value = words.get(raw_number)
    if value is None:
        return None
    if raw_unit.startswith("сек"):
        multiplier = 1
    elif raw_unit.startswith("мин"):
        multiplier = 60
    else:
        multiplier = 3600
    return max(1, value * multiplier)


def delay_text(seconds):
    if seconds >= 3600 and seconds % 3600 == 0:
        hours = seconds // 3600
        return f"{hours} {plural(hours, 'час', 'часа', 'часов')}"
    if seconds >= 60 and seconds % 60 == 0:
        minutes = seconds // 60
        return f"{minutes} {plural(minutes, 'минуту', 'минуты', 'минут')}"
    return f"{seconds} {plural(seconds, 'секунду', 'секунды', 'секунд')}"


def start_reminder(seconds, message):
    def worker():
        time.sleep(seconds)
        notify("Адам", message)
        speak(message)

    threading.Thread(target=worker, daemon=True).start()


def answer(raw_text, scheduler):
    text = raw_text.lower().replace("ё", "е").strip()
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r"^(адам|а дам|adam)[,\s!]+", "", text)

    if not text:
        return "Слушаю."

    if "алейкум" in text or "ассалам" in text or "асалам" in text or "ассалом" in text:
        return "Ва алейкум ассалам ва рахматуллах!"
    if "привет" in text or text in ("hello", "хай"):
        return "Ассаламу алейкум!"
    if "кто ты" in text or "как тебя зовут" in text:
        return "Я Адам — твой мусульманский помощник в Termux. Напоминаю о намазе и присылаю хадисы."
    if "спасибо" in text or "благодарю" in text:
        return "Алхамдулиллях. Всегда рад помочь."
    if "как дела" in text or "как ты" in text:
        return "Алхамдулиллях, всё в порядке."
    if text in ("выход", "exit", "quit", "пока"):
        return None
    if "что ты умеешь" in text or "помощь" in text or "help" in text:
        return (
            "Я умею: «когда намаз» — следующий намаз и через сколько минут; "
            "«время намаза» — все времена на сегодня; «хадис» — хадис дня из «Сахих аль-Бухари»; "
            "«погода»; «который час»; «дата»; «напомни через 10 минут позвонить маме»; "
            "«таймер на 5 минут». Уведомления о намазе и хадисы приходят сами, пока запущен скрипт."
        )

    if "погод" in text:
        return weather_reply()
    if "который час" in text or text == "время":
        return f"Сейчас {dt.datetime.now(TZ).strftime('%H:%M')}."
    if "какое число" in text or "какая дата" in text or "какой сегодня день" in text:
        return f"Сегодня {dt.datetime.now(TZ).strftime('%d.%m.%Y')}."

    if "намаз" in text:
        if "время намаза" in text or "времена намаза" in text or "расписание" in text:
            times = scheduler.today()
            if not times:
                return "Время намаза пока не загружено. Проверьте интернет и попробуйте ещё раз."
            listing = ", ".join(f"{p['name']} — {time_text(p['when'])}" for p in times)
            return f"Время намаза на сегодня, {CITY}: {listing}."
        if ("когда" in text or "через сколько" in text or "во сколько" in text
                or "следующий намаз" in text or "какой намаз" in text or "сколько осталось" in text):
            upcoming = scheduler.upcoming(1)
            if not upcoming:
                return "Время намаза пока не загружено. Проверьте интернет и попробуйте ещё раз."
            prayer = upcoming[0]
            minutes = max(1, int((prayer["when"] - dt.datetime.now(TZ)).total_seconds() // 60) + 1)
            return f"Следующий намаз — «{prayer['name']}», через {minutes} {plural(minutes, 'минуту', 'минуты', 'минут')} (в {time_text(prayer['when'])})."
        return "Скажите «когда намаз» или «время намаза»."

    if "хадис" in text:
        day_number = dt.datetime.now(TZ).date().timetuple().tm_yday
        return f"Хадис дня: «{HADITHS[day_number % len(HADITHS)]}» — Сахих аль-Бухари.\nВсего хадисов: {len(HADITHS)}."

    if "таймер" in text or "напомни" in text:
        seconds = parse_delay(text)
        if seconds is None:
            return "На сколько? Скажите, например: «напомни через 10 минут позвонить маме»."
        message = "Напоминаю" if "таймер" in text else "Напоминаю: " + re.sub(
            r"^(напомни|напомнить)\s*", "", text
        ).strip()
        if "через" in message:
            message = re.sub(r"через\s+\S+\s+(секунд\w*|сек|минут\w*|мин|час\w*)[,\s]*", "", message)
        start_reminder(seconds, message or "Напоминаю")
        return f"Напомню через {delay_text(seconds)}."

    return "Не понял. Скажите «помощь», и я перечислю, что умею."


# ---------------------------------------------------------------- запуск

def main():
    global VOICE_ENABLED

    args = sys.argv[1:]
    daemon = "--daemon" in args
    if "--silent" in args or "--no-voice" in args:
        VOICE_ENABLED = False

    STATE_DIR.mkdir(parents=True, exist_ok=True)
    if shutil.which("termux-wake-lock"):
        run_command(["termux-wake-lock"])

    scheduler = Scheduler()
    schedule = scheduler.refresh()

    if schedule:
        print(f"Время намаза для {CITY} загружено на {SCHEDULE_DAYS + 1} дней.")
    else:
        print("Не удалось загрузить время намаза — проверьте интернет.")

    scheduler.start()
    print("Адам слушает уведомления о намазе и хадисах. Ctrl+C — выход.")

    if daemon:
        try:
            while True:
                time.sleep(60)
        except KeyboardInterrupt:
            pass
        return

    print("Напишите «Адам, …» или «помощь». Для выхода — «выход».")
    while True:
        try:
            text = input("Ты: ")
        except (EOFError, KeyboardInterrupt):
            break
        reply = answer(text, scheduler)
        if reply is None:
            break
        print(f"Адам: {reply}")
        speak(reply)


if __name__ == "__main__":
    main()
