"""Готовит файлы релиза из report/build/main.pdf.

Имя: «REPORT_TITLE AUTHOR_FIRSTNAME AUTHOR_LASTNAME (ГГГГ-ММ-ДД)» из переменных
окружения; пустые пропускаются. GitHub в именах ассетов оставляет только
[A-Za-z0-9._-], поэтому:
  - <транслит>.pdf — для прямого скачивания;
  - <транслит>.zip — внутри PDF с точным именем.
Точное имя также уходит в подпись ассетов и заголовок релиза.
"""
import datetime
import os
import re
import shutil
import sys
import zipfile
from zoneinfo import ZoneInfo

TRANSLIT = dict(zip(
    "абвгдеёжзийклмнопрстуфхцчшщъыьэюя",
    ["a", "b", "v", "g", "d", "e", "e", "zh", "z", "i", "y", "k", "l", "m", "n",
     "o", "p", "r", "s", "t", "u", "f", "kh", "ts", "ch", "sh", "shch", "", "y",
     "", "e", "yu", "ya"],
))


def translit(text: str) -> str:
    out = []
    for ch in text:
        low = ch.lower()
        if low in TRANSLIT:
            lat = TRANSLIT[low]
            out.append(lat.capitalize() if ch != low else lat)
        else:
            out.append(ch)
    ascii_name = re.sub(r"[^A-Za-z0-9.-]+", "_", "".join(out))
    return ascii_name.strip("_.") or "Report"


def main() -> None:
    date = datetime.datetime.now(ZoneInfo("Europe/Moscow")).strftime("%Y-%m-%d")
    parts = [os.environ.get(k, "").strip()
             for k in ("REPORT_TITLE", "AUTHOR_FIRSTNAME", "AUTHOR_LASTNAME")]
    title = " ".join(p for p in parts if p) or "Report"
    display = f"{title} ({date})"
    ascii_name = translit(f"{title} {date}")

    src = sys.argv[1] if len(sys.argv) > 1 else "report/build/main.pdf"
    os.makedirs("dist", exist_ok=True)
    pdf = f"dist/{ascii_name}.pdf"
    archive = f"dist/{ascii_name}.zip"
    shutil.copyfile(src, pdf)
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.write(src, f"{display}.pdf")  # не-ASCII имя → флаг UTF-8 в zip

    with open(os.environ.get("GITHUB_OUTPUT", os.devnull), "a", encoding="utf-8") as out:
        out.write(f"display={display}\npdf={pdf}\nzip={archive}\n")
    print(display, pdf, archive, sep="\n")


if __name__ == "__main__":
    main()
