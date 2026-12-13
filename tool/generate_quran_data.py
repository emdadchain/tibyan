"""يولّد بيانات المصحف المضمّنة في التطبيق ليعمل بدون إنترنت.

يجلب من واجهة quran.com (v4):
  - قائمة السور.
  - صفحات مصحف المدينة الـ604: كلمات كل سطر بنص مجمع الملك فهد (حفص).
  - نص كل آية بالرسم العثماني (للنسخ والمشاركة).
  - التفسير الميسر (المعرّف 16).

ويكتب ملفات مضغوطة في assets/data/quran/. التشغيل:
    python tool/generate_quran_data.py
"""

import gzip
import html
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

API = "https://api.quran.com/api/v4"
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "data", "quran")
TAFSIR_ID = 16
PAGES = 604


def get(path, **query):
    url = f"{API}{path}"
    if query:
        url += "?" + urllib.parse.urlencode(query)
    for attempt in range(6):
        try:
            req = urllib.request.Request(
                url, headers={"Accept": "application/json", "User-Agent": "tibyan-data-generator"}
            )
            with urllib.request.urlopen(req, timeout=60) as res:
                return json.load(res)
        except Exception as error:  # noqa: BLE001
            wait = 2 ** attempt
            print(f"retry {url} in {wait}s: {error}", file=sys.stderr)
            time.sleep(wait)
    raise RuntimeError(f"failed: {url}")


def paged(path, key, **query):
    items, page = [], 1
    while page:
        data = get(path, page=page, per_page=50, **query)
        items.extend(data[key])
        page = (data.get("pagination") or {}).get("next_page")
    return items


def clean_html(text):
    text = re.sub(r"<\s*(br|/p|/div|/h\d)\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"<[^>]*>", "", text)
    text = html.unescape(text)
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r"\n\s*\n+", "\n\n", text)
    return text.strip()


def write_gz(name, payload):
    raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    path = os.path.join(OUT, name)
    with gzip.GzipFile(path, "wb", compresslevel=9, mtime=0) as fh:
        fh.write(raw)
    print(f"{name}: {len(raw) / 1e6:.2f} MB raw, {os.path.getsize(path) / 1e6:.2f} MB gz")


def main():
    os.makedirs(OUT, exist_ok=True)

    chapters = get("/chapters", language="ar")["chapters"]
    chapters.sort(key=lambda c: c["id"])
    keep = ("id", "name_arabic", "name_simple", "revelation_place", "verses_count", "bismillah_pre", "pages")
    with open(os.path.join(OUT, "chapters.json"), "w", encoding="utf-8") as fh:
        json.dump([{k: c.get(k) for k in keep} for c in chapters], fh, ensure_ascii=False)
    print(f"chapters: {len(chapters)}")

    pages, verses_text = [], {}
    for p in range(1, PAGES + 1):
        verses = paged(
            f"/verses/by_page/{p}",
            "verses",
            words="true",
            word_fields="text_qpc_hafs,line_number",
            fields="text_uthmani",
        )
        page = {"p": p, "j": verses[0]["juz_number"], "v": []}
        for v in verses:
            verses_text[v["verse_key"]] = v["text_uthmani"].strip()
            words = [
                [w["line_number"], w["text_qpc_hafs"], 1 if w["char_type_name"] == "end" else 0]
                for w in v["words"]
            ]
            page["v"].append([v["verse_key"], words])
        pages.append(page)
        if p % 50 == 0:
            print(f"pages: {p}/{PAGES}")
    assert len(verses_text) == 6236, len(verses_text)
    write_gz("pages.json.gz", pages)
    write_gz("verses.json.gz", verses_text)

    tafsir = {}
    for c in chapters:
        for t in paged(f"/tafsirs/{TAFSIR_ID}/by_chapter/{c['id']}", "tafsirs"):
            tafsir[t["verse_key"]] = clean_html(t["text"] or "")
    print(f"tafsir verses: {len(tafsir)}")
    write_gz("tafsir_muyassar.json.gz", tafsir)


if __name__ == "__main__":
    main()
