#!/usr/bin/env python3
"""Prueba scripts/launcher.py de verdad: python3 tests/launcher_helper.py"""
import atexit, json, os, signal, subprocess, sys, time
here = os.path.dirname(os.path.abspath(__file__))
h = subprocess.Popen([sys.executable, "-I", os.path.join(here, "../scripts/launcher.py")], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
def tell(**m):
    h.stdin.write(json.dumps(m) + "\n"); h.stdin.flush()
def wait(op, **m):
    t = time.monotonic()
    if m.get("_send", True):
        m.pop("_send", None); tell(op=op, **m)
    while True:
        r = json.loads(h.stdout.readline())
        if r["op"] == op:
            r["ms"] = round((time.monotonic() - t) * 1000); return r
first = lambda r: [(x["s"], x["p"], (x["es"] or x["en"])[:40]) for x in r["rows"][:4]]
r = wait("dict", gen=1, q="gracias")
if r.get("missing"): print("sin diccionario: se saltan esas pruebas")
else:
    print("gracias", first(r), r["ms"], "ms")
    assert "谢谢" in [x["s"] for x in r["rows"][:4]]
    for q in ("xiexie", "谢谢", "gato", "computer", 'a"b* OR', "学"):
        r = wait("dict", gen=1, q=q); print(q, first(r), r["ms"], "ms")
r = wait("files", gen=2, q="handoff", folders=["~"]); print("files", len(r["rows"]), r["ms"], "ms", r["rows"][:2])
assert r["rows"] and all("/." not in x["path"] for x in r["rows"])
r = wait("files", gen=3, q="zzz[*nada", folders=["~"]); assert r["rows"] == []
tell(op="files", gen=4, q="a", folders=["~"]); r = wait("files", gen=5, q="readme", folders=["~"]); assert r["gen"] == 5; print("cancelada la vieja", r["ms"], "ms")
r = wait("projects", gen=6, folders=["~/Projects", "~/proyectos"]); print("projects", len(r["rows"]), r["ms"], "ms")
r = wait("peek", gen=7, path=__file__); assert "launcher.py" in r["text"]
victim = subprocess.Popen(["sleep", "300"]); own = subprocess.Popen(["sleep", "301"])
atexit.register(lambda: [p.kill() for p in (victim, own) if p.poll() is None])   # si algo falla, no quedan sueltos
r = wait("procs", on=True); print("procs", len(r["rows"]), r["ms"], "ms", [(x["name"], x["cpu"], x["ram"] >> 20, x["gpu"]) for x in r["rows"][:4]])
me = next(x for x in r["rows"] if x["pid"] == os.getpid()); assert me["shell"] and me["keep"]
assert all(x["keep"] for x in r["rows"] if x["comm"] in ("niri", "qs"))
s = next(x for x in r["rows"] if x["pid"] == victim.pid)
assert not wait("kill", pid=victim.pid, start=s["start"] + 1, sig=15)["ok"]        # otro proceso
assert not wait("kill", pid=os.getpid(), start=me["start"], sig=15)["ok"]          # "el shell"
niri = next((x for x in r["rows"] if x["comm"] == "niri"), None)
if niri: print("niri:", wait("kill", pid=niri["pid"], start=-1, sig=15)["error"])   # inicio falso a propósito
assert wait("kill", pid=victim.pid, start=s["start"], sig=15)["ok"]; assert victim.wait(2) == -signal.SIGTERM
assert own.poll() is None; own.kill()
tell(op="procs", on=False)
print("gpu", wait("gpu", gen=8)); print("mem", wait("mem", gen=9, pids=[os.getpid()]))
h.stdin.close(); assert h.wait(3) == 0; print("ok")
