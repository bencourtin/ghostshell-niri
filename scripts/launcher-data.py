#!/usr/bin/env python3
"""Genera los datos locales del lanzador. Se ejecuta a mano, no lo llama el shell.

  launcher-data.py dict HISPACEDIC CC-CEDICT   ~/.local/share/niri-shell/dict.sqlite
  launcher-data.py emoji ES.json EMOJI-TEST.txt   data/emojis-es.json (va en el repo)

De dónde bajar cada archivo y sus licencias: docs/lanzador.md. El diccionario no
va en el repo: HISPACEDIC es GPL y CC-CEDICT es CC BY-SA.
"""
import gzip
import json
import os
import re
import sqlite3
import sys
import unicodedata

DATA = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "niri-shell")
MARKS = {"a": "āáǎà", "e": "ēéěè", "i": "īíǐì", "o": "ōóǒò", "u": "ūúǔù", "ü": "ǖǘǚǜ"}


def fold(text):
    out = unicodedata.normalize("NFD", text.lower())
    return "".join(c for c in out if not unicodedata.combining(c))


def syllable(s):
    """xie4 -> xiè. El tono va en a/e, en la o de "ou", o en la última vocal."""
    m = re.fullmatch(r"([A-Za-zü:]+)([1-5])", s)
    if not m:
        return s
    body, tone = m[1].replace("u:", "ü").replace("U:", "Ü").replace("v", "ü"), int(m[2])
    if tone == 5:
        return body
    low = body.lower()
    at = next((low.index(v) for v in ("a", "e") if v in low), -1)
    if at < 0:
        at = low.index("ou") if "ou" in low else max((low.rfind(v) for v in "iouü"), default=-1)
    if at < 0:
        return body
    mark = MARKS[low[at]][tone - 1]
    return body[:at] + (mark.upper() if body[at].isupper() else mark) + body[at + 1:]


def pinyin(raw):
    return " ".join(syllable(s) for s in raw.split())


def entries(path, lang):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = re.match(r"(\S+) (\S+) \[([^\]]*)\] /(.*)/\s*$", line)
            if m and not line.startswith("#"):
                glosses = [g.strip() for g in re.split(r"[/;]", m[4]) if g.strip()]
                if glosses:
                    key = re.sub(r"[^a-z]", "", m[3].lower().replace("u:", "v"))
                    yield m[2], m[1], pinyin(m[3]), key, " · ".join(glosses), fold(" / ".join(glosses)), lang


def build_dict(hispa, cedict):
    os.makedirs(DATA, mode=0o700, exist_ok=True)
    final = os.path.join(DATA, "dict.sqlite")
    temp = final + ".nuevo"
    if os.path.exists(temp):
        os.unlink(temp)
    db = sqlite3.connect(temp)
    db.execute("CREATE TABLE e(id INTEGER PRIMARY KEY, s, t, p, k, g, f, lang)")
    db.executemany("INSERT INTO e(s,t,p,k,g,f,lang) VALUES(?,?,?,?,?,?,?)", entries(hispa, "es"))
    db.executemany("INSERT INTO e(s,t,p,k,g,f,lang) VALUES(?,?,?,?,?,?,?)", entries(cedict, "en"))
    db.execute("CREATE INDEX i_s ON e(s)")
    db.execute("CREATE INDEX i_t ON e(t)")
    db.execute("CREATE INDEX i_k ON e(k)")
    db.execute("CREATE VIRTUAL TABLE w USING fts5(f, content='e', content_rowid='id')")
    db.execute("INSERT INTO w(w) VALUES('rebuild')")
    db.commit()
    print(dict(db.execute("SELECT lang, count(*) FROM e GROUP BY lang")))
    db.close()
    os.replace(temp, final)
    print(final, os.path.getsize(final) // 1048576, "MB")


GROUPS = {"Smileys & Emotion": "Caras", "People & Body": "Personas", "Animals & Nature": "Animales y naturaleza",
          "Food & Drink": "Comida", "Travel & Places": "Viajes", "Activities": "Actividades",
          "Objects": "Objetos", "Symbols": "Símbolos", "Flags": "Banderas"}


def build_emoji(annotations, test):
    with open(annotations, encoding="utf-8") as f:
        names = json.load(f)["annotations"]["annotations"]
    out, group = {}, ""
    with open(test, encoding="utf-8") as f:
        for line in f:
            if line.startswith("# group: "):
                group = GROUPS.get(line[9:].strip(), "")
            m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E([\d.]+)", line)
            # Emoji 16 o menor: lo que ya dibujan las fuentes instaladas.
            if not m or not group or float(m[3]) > 16:
                continue
            char = m[2]
            tones = [c for c in char if "\U0001F3FB" <= c <= "\U0001F3FF"]
            if tones:
                base = "".join(c for c in char if c not in tones)
                for k in (base, base + "\ufe0f"):
                    if k in out:
                        out[k]["tones"] = True
                continue
            info = names.get(char) or names.get(char.replace("\ufe0f", ""))
            if info and info.get("tts"):
                out[char] = {"n": info["tts"][0], "t": info.get("default", []), "g": group, "tones": False}
    rows = [[c, e["n"], " ".join(t for t in e["t"] if t != e["n"]), e["g"], int(e["tones"])] for c, e in out.items()]
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "emojis-es.json")
    with open(path, "w", encoding="utf-8") as f:
        f.write("[\n" + ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in rows) + "\n]\n")
    print(len(rows), "emojis,", os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "dict":
        build_dict(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 4 and sys.argv[1] == "emoji":
        build_emoji(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)
