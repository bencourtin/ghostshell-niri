#!/usr/bin/env python3
"""Ayudante del lanzador para lo que no puede responder al instante.

Vive solo mientras el lanzador está abierto y lo necesita. Recibe una orden JSON
por línea y contesta una línea JSON por respuesta, con el mismo "gen" (número de
búsqueda): así el shell descarta las que llegan tarde.

  files {q, folders}    archivos por nombre (plocate; fd si no hay índice)
  peek {path}           fecha, tamaño y primeras líneas de un archivo
  dict {q}              diccionario local chino <-> español/inglés
  projects {folders}    carpetas con .git, la más reciente primero
  repo {path}           cambios sin guardar de un repo
  procs {on}            procesos propios cada segundo, hasta on: false
  mem {pids}            memoria de unas apps y sus procesos hijos
  kill {pid, start, sig}  termina un proceso propio (el shell ya lo confirmó)
  gpu                   límite de potencia de la GPU (solo leer)

Sin red. No escribe nada en disco.
"""
import json
import os
import re
import select
import signal
import sqlite3
import stat
import subprocess
import sys
import threading
import time
import unicodedata

HOME = os.path.expanduser("~")
DATA = os.path.join(os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share", "niri-shell")
SKIP = {"node_modules", "__pycache__", "target", "site-packages"}
# Los que sostienen la sesión. La misma lista que services/Processes.qml.
ESSENTIAL = re.compile(r"^(niri|qs|quickshell|\.?quickshell.*|systemd|\(sd-pam\)|pipewire|pipewire-pulse|wireplumber|Xwayland|"
                       r"xwayland-satell.*|dbus-daemon|dbus-broker.*|polkit-.*|xdg-desktop-por.*|xdg-document-po.*|"
                       r"xdg-permission-.*|awww-daemon)$")
SHELL = os.getppid()
TICK = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
CORES = os.cpu_count() or 1
out_lock = threading.Lock()


def send(op, gen=0, **data):
    with out_lock:
        sys.stdout.write(json.dumps({"op": op, "gen": gen, **data}, ensure_ascii=False) + "\n")
        sys.stdout.flush()


def fold(text):
    return "".join(c for c in unicodedata.normalize("NFD", text.lower()) if not unicodedata.combining(c))


# ---------- archivos ----------
class Files:
    """Una búsqueda a la vez: la nueva mata a la anterior."""

    def __init__(self):
        self.lock = threading.Lock()
        self.proc = None
        self.gen = 0
        self.indexed = {}      # carpeta -> ¿la conoce plocate?

    def known(self, folder):
        """updatedb puede saltarse carpetas enteras (en btrfs, /home si es un
        subvolumen y PRUNE_BIND_MOUNTS = yes): entonces se usa fd."""
        if folder not in self.indexed:
            try:
                r = subprocess.run(["plocate", "-l", "1", "--", self.pattern(folder + "/")], capture_output=True, timeout=2)
                self.indexed[folder] = r.returncode == 0 and bool(r.stdout)
            except (OSError, subprocess.TimeoutExpired):
                self.indexed[folder] = False
        return self.indexed[folder]

    def start(self, gen, q, folders):
        with self.lock:
            self.gen = gen
            if self.proc:
                self.proc.kill()
        threading.Thread(target=self.run, args=(gen, q, folders), daemon=True).start()

    @staticmethod
    def pattern(word):
        # Un comodín escrito por el usuario se busca tal cual.
        if re.search(r"[*?\[\\]", word):
            return "*" + re.sub(r"([*?\[\\])", r"\\\1", word) + "*"
        return word

    def lines(self, gen, command):
        with self.lock:
            if gen != self.gen:
                return
            proc = self.proc = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        rest = b""
        while chunk := proc.stdout.read1(65536):
            parts = (rest + chunk).split(b"\0")
            rest = parts.pop()
            for p in parts:
                yield p.decode("utf-8", "surrogateescape")
        proc.stdout.close()
        proc.wait()

    def run(self, gen, q, folders):
        words = [w for w in q.split() if w]
        lows = [w.lower() for w in words]
        found, limit = [], time.monotonic() + 1.5
        folders = [os.path.expanduser(f).rstrip("/") for f in folders]
        for folder in folders:
            if not folder.startswith("/") or not words:
                continue
            command = ["plocate", "-i", "-0", "--", self.pattern(folder + "/"), *map(self.pattern, words)] if self.known(folder) \
                else ["fd", "-0", "-a", "-i", "-F", "--max-results", "3000", "--", max(words, key=len), folder]
            try:
                for path in self.lines(gen, command):
                    if gen != self.gen or time.monotonic() > limit or len(found) >= 3000:
                        break
                    path = path.rstrip("/")       # fd marca así las carpetas
                    if not path.startswith(folder + "/"):
                        continue
                    parts = path[len(folder) + 1:].split("/")
                    base = parts[-1].lower()
                    # Nada oculto ni de dependencias: ni en la ruta ni en el nombre.
                    if any(p.startswith(".") or p in SKIP for p in parts) or not any(w in base for w in lows):
                        continue
                    if all(w in path.lower() for w in lows):
                        found.append(path)
            except OSError:
                continue
            if self.proc and self.proc.poll() is None:
                self.proc.kill()
        if gen != self.gen:
            return

        def rank(path):
            base = os.path.basename(path).lower()
            at = min(base.find(w) if w in base else 99 for w in lows)
            return (0 if at == 0 else 1, path.count("/"), len(base))
        rows, seen = [], set()
        for path in sorted(found, key=rank):
            if path in seen:
                continue
            seen.add(path)
            try:
                st = os.lstat(path)       # el índice puede tener borrados
                path.encode("utf-8")
            except (OSError, UnicodeEncodeError):
                continue
            rows.append({"path": path, "dir": stat.S_ISDIR(st.st_mode), "mtime": int(st.st_mtime)})
            if len(rows) >= 30:
                break
        send("files", gen, rows=rows, q=q)


files = Files()


def peek(gen, path):
    try:
        st = os.stat(path)
    except OSError:
        return send("peek", gen, path=path, error="Ya no existe")
    info = {"size": st.st_size, "mtime": int(st.st_mtime), "dir": stat.S_ISDIR(st.st_mode), "text": ""}
    if info["dir"]:
        try:
            info["count"] = len(os.listdir(path))
        except OSError:
            pass
    elif stat.S_ISREG(st.st_mode):
        try:
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
            with os.fdopen(fd, "rb") as f:
                head = f.read(1200)
            if b"\0" not in head:
                info["text"] = head.decode("utf-8", "ignore").strip()[:600]
        except OSError:
            pass
    send("peek", gen, path=path, **info)


# ---------- diccionario ----------
def lookup(gen, q):
    path = os.path.join(DATA, "dict.sqlite")
    if not os.path.exists(path):
        return send("dict", gen, rows=[], missing=True)
    q = q.strip()
    rows = {}
    db = sqlite3.connect("file:%s?mode=ro" % path.replace("?", "%3f").replace("#", "%23"), uri=True)
    db.row_factory = sqlite3.Row

    def add(cursor, base):
        for r in cursor:
            if r["id"] not in rows or rows[r["id"]][0] > base:
                rows[r["id"]] = (base, r)
    if re.search(r"[\u3400-\u9fff]", q):
        add(db.execute("SELECT * FROM e WHERE s=? OR t=?", (q, q)), 0)
        add(db.execute("SELECT * FROM e WHERE s>=? AND s<? ORDER BY length(s) LIMIT 40", (q, q + "\U0010ffff")), 10)
    else:
        plain = fold(q)
        words = re.findall(r"[a-z0-9ñ]+", plain)
        if words:
            match = " ".join('"%s"' % w for w in words[:-1]) + ' "%s"*' % words[-1]
            for r in db.execute("SELECT e.* FROM w JOIN e ON e.id=w.rowid WHERE w MATCH ? ORDER BY length(e.f) LIMIT 400", (match,)):
                parts = [re.sub(r"\([^)]*\)|^(to|el|la|un|una) |[¡!¿?.]", "", p).strip() for p in r["f"].split(" / ")]
                exact = plain in parts
                add([r], (0 if exact else 20) + (parts.index(plain) if exact else 0))
        key = re.sub(r"[^a-z]", "", plain.replace("ü", "v"))
        if key:
            add(db.execute("SELECT * FROM e WHERE k=? LIMIT 60", (key,)), 5)
    # El español antes que el inglés; entre iguales, lo más corto.
    order = sorted(rows.values(), key=lambda x: (x[0], x[1]["lang"] != "es", len(x[1]["s"]), len(x[1]["f"])))
    # A igualdad, primero la palabra con más acepciones: suele ser la más común.
    senses = {}
    for word in {r["s"] for _, r in order[:80]}:
        senses[word] = sum(f.count(" / ") + 1 for f, in db.execute("SELECT f FROM e WHERE s=?", (word,)))
    order.sort(key=lambda x: (x[0] // 3, x[1]["lang"] != "es", len(x[1]["s"]), -senses.get(x[1]["s"], 0)))
    merged = {}
    for _, r in order:
        k = (r["s"], r["p"].lower().replace(" ", ""))
        m = merged.setdefault(k, {"s": r["s"], "t": r["t"], "p": r["p"], "es": "", "en": ""})
        if not m[r["lang"]]:
            m[r["lang"]] = r["g"][:300]
    db.close()
    send("dict", gen, rows=list(merged.values())[:24])


# ---------- proyectos ----------
def git(path, *args):
    # fsmonitor apagado: la config de un repo no puede lanzar programas aquí.
    try:
        r = subprocess.run(["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", path, *args],
                           capture_output=True, text=True, timeout=3, env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout if r.returncode == 0 else None


def projects(gen, folders):
    found = {}

    def scan(folder, depth):
        dotgit = os.path.join(folder, ".git")
        if os.path.exists(dotgit):
            times = [folder]
            times += [os.path.join(dotgit, n) for n in ("index", "logs/HEAD", "HEAD")]
            mtime = max((os.stat(p).st_mtime for p in times if os.path.exists(p)), default=0)
            branch = ""
            try:
                with open(os.path.join(dotgit, "HEAD"), encoding="utf-8") as f:
                    head = f.read(300).strip()
                branch = head.split("refs/heads/", 1)[1] if "refs/heads/" in head else head[:7]
            except OSError:
                pass
            found[os.path.realpath(folder)] = {"path": folder, "branch": branch, "mtime": int(mtime)}
            return
        if depth > 0:
            try:
                with os.scandir(folder) as it:
                    subs = [e.path for e in it if e.is_dir(follow_symlinks=False) and not e.name.startswith(".") and e.name not in SKIP]
            except OSError:
                return
            for sub in subs[:300]:
                scan(sub, depth - 1)
    for folder in folders:
        scan(os.path.expanduser(folder).rstrip("/") or "/", 2)
    send("projects", gen, rows=sorted(found.values(), key=lambda p: -p["mtime"])[:40])


def repo(gen, path):
    text = git(path, "status", "--porcelain", "--ignore-submodules=all")
    send("repo", gen, path=path, changes=-1 if text is None else len(text.splitlines()))


# ---------- procesos ----------
def read(path, mode="r"):
    try:
        with open(path, mode) as f:
            return f.read()
    except (OSError, ValueError):
        return None


def snapshot():
    """pid -> datos de cada proceso propio."""
    uid, procs = os.getuid(), {}
    for name in os.listdir("/proc"):
        if not name.isdigit():
            continue
        try:
            if os.stat("/proc/" + name).st_uid != uid:
                continue
        except OSError:
            continue
        text = read(f"/proc/{name}/stat")
        statm = read(f"/proc/{name}/statm")
        if not text or not statm:
            continue
        rest = text[text.rindex(")") + 2:].split()
        if rest[0] == "Z":
            continue
        pages = statm.split()
        try:
            exe = os.readlink(f"/proc/{name}/exe")
        except OSError:
            exe = ""
        procs[int(name)] = {"comm": text[text.index("(") + 1:text.rindex(")")], "ppid": int(rest[1]), "exe": exe,
                            "cpu": int(rest[11]) + int(rest[12]), "start": int(rest[19]),
                            "rss": (int(pages[1]) - int(pages[2])) * PAGE}   # sin lo compartido
    return procs


def root_of(pid, procs):
    """El primero de la cadena que ejecuta el mismo programa (Firefox y sus hijos)."""
    seen = set()
    while pid not in seen:
        seen.add(pid)
        parent = procs.get(procs[pid]["ppid"])
        if not parent or not parent["exe"] or parent["exe"] != procs[pid]["exe"]:
            return pid
        pid = procs[pid]["ppid"]
    return pid


def cmdline(pid):
    raw = read(f"/proc/{pid}/cmdline", "rb") or b""
    return [a.decode("utf-8", "replace") for a in raw.rstrip(b"\0").split(b"\0") if a]


def title(comm, args, exe):
    # Con espacios, args[0] es una ruta con espacios o una línea reescrita: manda exe.
    first = args[0] if args and args[0] else comm
    name = os.path.basename(exe if " " in first and exe else first)
    if re.fullmatch(r"(python[\d.]*|node|bash|sh|zsh|fish|java|ruby|perl)", name):
        for a in args[1:]:
            if a == "-m":
                continue
            if a.startswith("-"):
                if a == "-c":
                    break
                continue
            return name + " · " + os.path.basename(a)[:60]
    return name or comm


def protected(pid, comm):
    return pid == SHELL or bool(ESSENTIAL.match(comm))


class Procs:
    def __init__(self):
        self.stop = threading.Event()
        self.thread = None
        self.gpu = {}

    def set(self, on):
        if on and not (self.thread and self.thread.is_alive()):
            self.stop = threading.Event()
            self.thread = threading.Thread(target=self.run, args=(self.stop,), daemon=True)
            self.thread.start()
        elif not on:
            self.stop.set()

    def watch_gpu(self, stop):
        """Un solo nvidia-smi pmon, que escribe cada segundo mientras se mira."""
        try:
            p = subprocess.Popen(["setpriv", "--pdeathsig", "TERM", "nvidia-smi", "pmon", "-s", "um", "-d", "1"], stdout=subprocess.PIPE,
                                 stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, text=True)
        except OSError:
            return
        head = []
        try:
            while not stop.is_set():
                if not select.select([p.stdout], [], [], 0.5)[0]:
                    continue
                line = p.stdout.readline()
                if not line:
                    break
                cols = line.replace("#", "").split()
                if line.startswith("#"):
                    head = cols if "pid" in cols else head
                    continue
                if "sm" in head and "fb" in head and len(cols) >= len(head) and cols[head.index("pid")].isdigit():
                    num = lambda k: int(cols[head.index(k)]) if cols[head.index(k)].isdigit() else 0
                    self.gpu[int(cols[head.index("pid")])] = (num("sm"), num("fb"), time.monotonic())
        finally:
            p.kill()
            p.wait()

    def run(self, stop):
        threading.Thread(target=self.watch_gpu, args=(stop,), daemon=True).start()
        total = int(re.search(r"MemTotal:\s+(\d+)", read("/proc/meminfo"))[1]) * 1024
        before, then, wait = snapshot(), time.monotonic(), 0.25
        while not stop.wait(wait):
            wait = 1
            now, moment = snapshot(), time.monotonic()
            uptime = float(read("/proc/uptime").split()[0])
            groups = {}
            for pid, p in now.items():
                if pid == os.getpid() or p["ppid"] == os.getpid():
                    continue
                old = before.get(pid)
                used = p["cpu"] - old["cpu"] if old and old["start"] == p["start"] else 0
                g = groups.setdefault(root_of(pid, now), {"cpu": 0, "ram": 0, "n": 0, "gpu": 0, "vram": 0})
                g["cpu"] += used / TICK / (moment - then) / CORES * 100
                g["ram"] += p["rss"]
                g["n"] += 1
                sm, fb, at = self.gpu.get(pid, (0, 0, 0))
                if moment - at < 3:
                    g["gpu"] += sm
                    g["vram"] += fb
            before, then = now, moment
            rows = []
            for pid, g in groups.items():
                p, args = now[pid], cmdline(pid)
                rows.append({"pid": pid, "start": p["start"], "name": title(p["comm"], args, p["exe"]), "comm": p["comm"],
                             "cmd": " ".join(args)[:1500] or p["comm"], "cpu": round(min(100, g["cpu"]), 1), "ram": g["ram"],
                             "n": g["n"], "gpu": min(100, g["gpu"]), "vram": g["vram"], "age": int(uptime - p["start"] / TICK),
                             "shell": pid == SHELL, "keep": protected(pid, p["comm"])})
            rows.sort(key=lambda r: (-r["cpu"], -r["ram"]))
            # Van casi todos: el filtro por nombre o PID se hace en el shell, y uno que
            # no llegue aquí no se podría encontrar aunque exista.
            send("procs", rows=rows[:1000], total=total)


procs = Procs()


def memory(gen, pids):
    now = snapshot()
    want = {root_of(p, now) for p in pids if p in now}
    total = int(re.search(r"MemTotal:\s+(\d+)", read("/proc/meminfo"))[1]) * 1024
    send("mem", gen, total=total, used=sum(p["rss"] for pid, p in now.items() if root_of(pid, now) in want))


def kill(pid, start, sig):
    """pidfd: apunta a ESE proceso, aunque su número se reutilice entretanto."""
    if sig not in (signal.SIGTERM, signal.SIGKILL) or pid <= 1:
        return send("kill", pid=pid, ok=False, error="orden no válida")
    try:
        fd = os.pidfd_open(pid)
    except OSError:
        return send("kill", pid=pid, ok=False, error="ya había terminado")
    try:
        p = snapshot().get(pid)
        if not p or p["start"] != start:
            return send("kill", pid=pid, ok=False, error="ya no es el mismo proceso")
        if protected(pid, p["comm"]):
            return send("kill", pid=pid, ok=False, error="está protegido")
        signal.pidfd_send_signal(fd, sig)
        send("kill", pid=pid, ok=True)
    except OSError as e:
        send("kill", pid=pid, ok=False, error=e.strerror)
    finally:
        os.close(fd)


def gpu(gen):
    try:
        r = subprocess.run(["nvidia-smi", "--query-gpu=power.limit,power.default_limit,power.min_limit,power.max_limit",
                            "--format=csv,noheader,nounits"], capture_output=True, text=True, timeout=5)
        limit, default, low, high = (float(x) for x in r.stdout.splitlines()[0].split(","))
        send("gpu", gen, limit=limit, default=default, min=low, max=high)
    except (OSError, ValueError, IndexError, subprocess.TimeoutExpired):
        send("gpu", gen, limit=0)


def handle(m):
    op, gen = m.get("op"), int(m.get("gen", 0))
    slow = lambda f, *a: threading.Thread(target=f, args=a, daemon=True).start()
    if op == "files":
        files.start(gen, str(m["q"])[:200], m["folders"])
    elif op == "peek":
        slow(peek, gen, m["path"])
    elif op == "dict":
        slow(lookup, gen, str(m["q"])[:100])
    elif op == "projects":
        slow(projects, gen, m["folders"])
    elif op == "repo":
        slow(repo, gen, m["path"])
    elif op == "procs":
        procs.set(m["on"])
    elif op == "mem":
        slow(memory, gen, m["pids"])
    elif op == "kill":
        kill(int(m["pid"]), int(m["start"]), int(m["sig"]))
    elif op == "gpu":
        slow(gpu, gen)


def main():
    for line in sys.stdin:
        try:
            handle(json.loads(line))
        except (ValueError, KeyError, TypeError) as e:
            print("launcher.py:", repr(e), file=sys.stderr)


if __name__ == "__main__":
    main()
