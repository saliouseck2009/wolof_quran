"""A month of pages read, for the video of « Ma lecture »: python3 lectures.py <quran_downloads.db>, app closed."""
import datetime
import json
import random
import sqlite3
import sys

random.seed(7)
base, page, today = sqlite3.connect(sys.argv[1]), 1, datetime.date.today()
base.execute("delete from reading_sessions where goal_id = ''")
for back in range(33, -1, -1):
    if back in (30, 24, 23, 17, 12):  # nobody reads every day
        continue
    day, count = today - datetime.timedelta(back), random.randint(3, 9)
    at = int(datetime.datetime(day.year, day.month, day.day, 20).timestamp() * 1000)
    base.execute("insert into reading_sessions values (?, '', ?, ?, ?, ?)",
                 (f"free-{day}", at, at, count * random.randint(75, 110) * 1000, json.dumps(list(range(page, page + count)))))
    page += count
base.commit()
print("pages lues :", page - 1)
