#!/usr/bin/env python3
"""Datos de Ajustes > Red y puertos. Imprime un JSON y termina.

    net.py ports [--quick]        puertos en escucha (--quick: sin Docker ni latencia)
    net.py conns                  conexiones abiertas, agrupadas por programa
    net.py devices [--scan]       adaptadores y vecinos de la LAN
    net.py close CLAVE PID DUEÑO  cierra lo que escucha en CLAVE

Nunca usa sudo: lo que sin root no se puede ver se marca como "admin".
No lee ni imprime argumentos de procesos.
"""

import ipaddress
import json
import os
import pwd
import re
import signal
import socket
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

# Programas que sostienen la sesión: no se ofrece cerrarlos.
PROTECTED = re.compile(
    r"^(niri|qs|quickshell|\.quickshell-wra|systemd.*|\(sd-pam\)|dbus-.*|pipewire.*|wireplumber"
    r"|Xwayland|xwayland-satell.*|polkit.*|xdg-.*|awww-daemon)$")
# Unidades que no se detienen: un hijo suyo (un servidor lanzado desde la
# sesión, por ejemplo) se cierra como proceso suelto.
SESSION_UNITS = re.compile(
    r"^(niri|user@\d+|dbus.*|pipewire.*|wireplumber|xdg-.*|graphical.*|session.*)\.(service|scope)$")


def run(cmd, timeout=4):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout,
                              env=dict(os.environ, LC_ALL="C")).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def run_json(cmd):
    try:
        return json.loads(run(cmd) or "[]")
    except ValueError:
        return []


# ---------- ss ----------
def split_endpoint(text):
    """'[::1]:80', '127.0.0.53%lo:53', '*:22' -> (dirección, interfaz, puerto)."""
    addr, _, port = text.rpartition(":")
    iface = ""
    if "%" in addr:
        addr, _, iface = addr.partition("%")
        iface = iface.rstrip("]")
    return addr.strip("[]"), iface, int(port) if port.isdigit() else 0


def is_loopback(addr, iface=""):
    if iface == "lo":
        return True
    try:
        ip = ipaddress.ip_address(addr)
    except ValueError:
        return False      # "*": escucha en todas
    mapped = getattr(ip, "ipv4_mapped", None)
    return (mapped or ip).is_loopback


def is_multicast(addr):
    try:
        return ipaddress.ip_address(addr).is_multicast
    except ValueError:
        return False


def parse_ss(text):
    """Líneas de `ss -H -tunp[l]` -> [{proto, state, local, peer, owners}]."""
    rows = []
    for line in text.splitlines():
        f = line.split(None, 6)
        if len(f) < 6 or f[0] not in ("tcp", "udp"):
            continue
        owners = [(n, int(p)) for n, p in re.findall(r'\("([^"]*)",pid=(\d+)', f[6] if len(f) > 6 else "")]
        rows.append({"proto": f[0], "state": f[1], "local": split_endpoint(f[4]),
                     "peer": split_endpoint(f[5]), "owners": owners})
    return rows


# ---------- dueño de un puerto ----------
def parent_of(pid):
    try:
        with open(f"/proc/{pid}/stat") as fh:
            return int(fh.read().rsplit(")", 1)[1].split()[1])
    except (OSError, ValueError, IndexError):
        return 0


def main_owner(owners):
    """Con varios procesos en el mismo socket, el padre (no sus trabajadores)."""
    pids = {p for _, p in owners}
    roots = [o for o in owners if parent_of(o[1]) not in pids]
    return min(roots or owners, key=lambda o: o[1])


def unit_of(pid):
    """(unidad, es_de_usuario) más interna del cgroup del proceso."""
    try:
        with open(f"/proc/{pid}/cgroup") as fh:
            path = fh.read().strip().split("::", 1)[1]
    except (OSError, IndexError):
        return "", False
    parts = [p for p in path.split("/") if p.endswith((".service", ".scope"))]
    if not parts:
        return "", False
    return parts[-1], "/user@" in path and not parts[-1].startswith("user@")


def classify(name, pid):
    """(clase, unidad): protected | admin | user-unit | system-unit | own."""
    if PROTECTED.match(name):
        return "protected", ""
    try:
        if os.stat(f"/proc/{pid}").st_uid != os.getuid():
            return "admin", ""
    except OSError:
        return "admin", ""
    unit, user = unit_of(pid)
    if unit.endswith(".service") and not SESSION_UNITS.match(unit):
        return ("user-unit" if user else "system-unit"), unit
    return "own", ""


def containers():
    """{(proto, puerto publicado): (id, nombre)}. Solo si Docker ya está en
    marcha: preguntar con el socket en pie lo arrancaría."""
    if run(["systemctl", "is-active", "docker.service"]).strip() != "active":
        return {}
    found = {}
    for line in run(["docker", "ps", "--format", "{{.ID}}\t{{.Names}}\t{{.Ports}}"]).splitlines():
        cid, name, ports = (line.split("\t") + ["", ""])[:3]
        for first, last, proto in re.findall(r":(\d+)(?:-(\d+))?->[\d-]+/(tcp|udp)", ports):
            for port in range(int(first), int(last or first) + 1):
                found[(proto, port)] = (cid, name)
    return found


def lan_ip():
    for route in run_json(["ip", "-j", "-4", "route", "show", "default"]):
        return route.get("prefsrc", ""), route.get("gateway", ""), route.get("dev", "")
    return "", "", ""


def service_name(port, proto):
    try:
        return socket.getservbyport(port, proto)
    except OSError:
        return "desconocido"


def list_ports(quick=False, ss_text=None, docker=None, ip=None):
    if ss_text is None:
        ss_text = run(["ss", "-H", "-tulnp"])
    if docker is None:
        docker = {} if quick else containers()
    ip = lan_ip()[0] if ip is None else ip
    grouped = {}
    for row in parse_ss(ss_text):
        addr, iface, port = row["local"]
        entry = grouped.setdefault((row["proto"], port), {"owners": set(), "addrs": []})
        entry["owners"].update(row["owners"])
        entry["addrs"].append((addr, iface))

    out = []
    for (proto, port), entry in sorted(grouped.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        exposed = [a for a, i in entry["addrs"] if not is_loopback(a, i)]
        if exposed:
            specific = [a for a in exposed if a not in ("0.0.0.0", "::", "*") and not is_multicast(a)]
            host = specific[0] if specific else ip or "0.0.0.0"
        else:
            host = entry["addrs"][0][0]
        item = {"key": f"{proto}:{port}", "proto": proto, "port": port, "lan": bool(exposed),
                "host": f"[{host}]:{port}" if ":" in host else f"{host}:{port}",
                "pid": 0, "unit": "", "target": ""}
        if (proto, port) in docker:
            cid, name = docker[(proto, port)]
            item.update(name=name, kind="docker", target=cid, info=f"{proto} · docker")
        elif entry["owners"]:
            name, pid = main_owner(sorted(entry["owners"]))
            kind, unit = classify(name, pid)
            detail = {"user-unit": f"servicio {unit}", "system-unit": f"servicio del sistema {unit}"}.get(kind, f"PID {pid}")
            item.update(name=name, pid=pid, kind=kind, unit=unit, target=unit or name,
                        info=f"{proto} · {detail}")
        else:
            item.update(name=service_name(port, proto), kind="admin", info=f"{proto} · de otro usuario")
        out.append(item)
    return out


def close(key, pid, target):
    """Vuelve a mirar quién tiene el puerto justo antes de actuar."""
    fd = None
    try:
        if pid:
            fd = os.pidfd_open(pid)     # el PID no puede cambiar de dueño entre mirar y señalar
    except OSError:
        return False, "El proceso ya no existe"
    try:
        row = next((r for r in list_ports() if r["key"] == key), None)
        if not row or row["pid"] != pid or row["target"] != target:
            return False, "El puerto cambió de dueño o ya se cerró; no se tocó nada"
        kind = row["kind"]
        if kind == "own":
            signal.pidfd_send_signal(fd, signal.SIGTERM)
            return True, f"SIGTERM enviado a {row['name']}"
        if kind in ("user-unit", "system-unit", "docker"):
            cmd = {"user-unit": ["systemctl", "--user", "stop", row["unit"]],
                   "system-unit": ["systemctl", "stop", row["unit"]],   # pide contraseña (polkit)
                   "docker": ["docker", "stop", target]}[kind]
            try:
                done = subprocess.run(cmd, capture_output=True, timeout=90)
            except (OSError, subprocess.TimeoutExpired):
                return False, "No se pudo detener"
            what = row["name"] if kind == "docker" else row["unit"]
            return done.returncode == 0, (f"{what} detenido" if done.returncode == 0 else f"No se pudo detener {what}")
        return False, "No se puede cerrar desde aquí"
    finally:
        if fd is not None:
            os.close(fd)


# ---------- conexiones ----------
def list_conns(ss_text=None):
    if ss_text is None:
        ss_text = run(["ss", "-H", "-tunp"])
    apps = {}
    for row in parse_ss(ss_text):
        addr, iface, port = row["peer"]
        if row["state"] != "ESTAB" or is_loopback(addr, iface):
            continue
        name = main_owner(row["owners"])[0] if row["owners"] else "otros (requiere admin)"
        host = f"[{addr}]:{port}" if ":" in addr else f"{addr}:{port}"
        apps.setdefault(name, []).append(host + (" udp" if row["proto"] == "udp" else ""))
    return [{"name": n, "count": len(h), "hosts": sorted(set(h))}
            for n, h in sorted(apps.items(), key=lambda kv: (-len(kv[1]), kv[0]))]


# ---------- dispositivos ----------
def adapters():
    out = []
    for line in run(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "device"]).splitlines():
        dev, kind, state = (line.split(":") + ["", ""])[:3]
        if kind not in ("ethernet", "wifi"):
            continue
        info = [dev]
        try:
            with open(f"/sys/class/net/{dev}/speed") as fh:
                speed = int(fh.read())
            if speed > 0:
                info.append(f"{speed / 1000:g} Gb/s" if speed >= 1000 else f"{speed} Mb/s")
        except (OSError, ValueError):
            pass
        dns = [l.split(":", 1)[1] for l in run(["nmcli", "-t", "-f", "IP4.DNS", "device", "show", dev]).splitlines() if ":" in l]
        if dns:
            info.append("DNS " + dns[0])
        out.append({"dev": dev, "type": kind, "connected": state.startswith("connected"), "info": " · ".join(info)})
    return out


def radios(found):
    wifi = any(a["type"] == "wifi" for a in found)
    bt = os.path.isdir("/sys/class/bluetooth") and bool(os.listdir("/sys/class/bluetooth"))
    service = bt and run(["systemctl", "is-active", "bluetooth.service"]).strip() == "active"
    return {
        "wifi": {"present": wifi, "on": wifi and run(["nmcli", "radio", "wifi"]).strip() == "enabled"},
        "bluetooth": {"present": bt, "service": service,
                      "on": service and "Powered: yes" in run(["bluetoothctl", "show"], 2)},
    }


def host_name(ip):
    fields = run(["getent", "hosts", ip], 1).split()
    name = fields[1] if len(fields) > 1 else ""
    return "" if name.startswith("localhost") else name


def scan(ip):
    """Un ping a cada dirección del /24 propio. Solo redes privadas."""
    if not ip or not ipaddress.ip_address(ip).is_private:
        return False
    net = ipaddress.ip_network(ip + "/24", strict=False)
    with ThreadPoolExecutor(48) as pool:
        list(pool.map(lambda h: run(["ping", "-n", "-c1", "-W1", str(h)], 3), net.hosts()))
    return True


def neighbors(gateway, dev, resolve):
    found = [n for n in run_json(["ip", "-j", "-4", "neigh", "show", "dev", dev])
             if n.get("lladdr") and "FAILED" not in n.get("state", [])] if dev else []
    ips = sorted({n["dst"] for n in found}, key=ipaddress.ip_address)
    names = {}
    if resolve:
        with ThreadPoolExecutor(16) as pool:
            names = dict(zip(ips, pool.map(host_name, ips)))
    macs = {n["dst"]: n["lladdr"] for n in found}
    return [{"ip": i, "name": "router" if i == gateway else names.get(i, "") or "dispositivo",
             "mac": macs[i]} for i in ips]


def devices(do_scan):
    ip, gateway, dev = lan_ip()
    if do_scan:
        scan(ip)
    found = adapters()
    return {"adapters": found, "radios": radios(found), "neighbors": neighbors(gateway, dev, True)}


def latency(gateway):
    """Ida y vuelta al router, en ms: no sale de la red local."""
    match = re.search(r"time=([\d.]+) ms", run(["ping", "-n", "-c1", "-W1", gateway], 3)) if gateway else None
    return float(match.group(1)) if match else -1


def main(argv):
    command = argv[0] if argv else ""
    if command == "ports":
        quick = "--quick" in argv
        ip, gateway, dev = lan_ip()
        out = {"ports": list_ports(quick, ip=ip)}
        if not quick:
            link = next((a["type"] for a in adapters() if a["dev"] == dev), "")
            out.update(ip=ip, link=link, latency=latency(gateway))
    elif command == "conns":
        out = {"conns": list_conns()}
    elif command == "devices":
        out = devices("--scan" in argv)
    elif command == "close" and len(argv) == 4 and argv[2].isdigit():
        ok, message = close(argv[1], int(argv[2]), argv[3])
        out = {"ok": ok, "message": message}
    else:
        print(__doc__, file=sys.stderr)
        return 2
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
