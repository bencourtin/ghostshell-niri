//! Datos de Ajustes > Red y puertos. Imprime un JSON y termina.
//!
//!     net ports [--quick]        puertos en escucha (--quick: sin Docker ni latencia)
//!     net conns                  conexiones abiertas, agrupadas por programa
//!     net devices [--scan]       adaptadores y vecinos de la LAN
//!     net close CLAVE PID DUEÑO  cierra lo que escucha en CLAVE
//!
//! Nunca usa sudo: lo que sin root no se puede ver se marca como "admin".
//! No lee ni imprime argumentos de procesos.
//!
//! Solo usa la biblioteca estándar: se compila con rustc, sin cargo
//! (scripts/build-net.sh).

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::ffi::{c_char, c_int, c_long, CStr, CString};
use std::fs;
use std::net::{IpAddr, Ipv4Addr};
use std::os::unix::fs::MetadataExt;
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::mpsc;
use std::thread;
use std::time::{Duration, Instant};

// ---------- libc ----------
// Lo poco que la biblioteca estándar no ofrece.
#[repr(C)]
struct Servent {
    name: *const c_char,
    aliases: *const *const c_char,
    port: c_int,
    proto: *const c_char,
}
extern "C" {
    fn syscall(number: c_long, ...) -> c_long;
    fn close(fd: c_int) -> c_int;
    fn getuid() -> u32;
    fn getservbyport(port: c_int, proto: *const c_char) -> *const Servent;
}
// Los mismos números en x86_64 y aarch64.
const PIDFD_SEND_SIGNAL: c_long = 424;
const PIDFD_OPEN: c_long = 434;
const SIGTERM: c_int = 15;

/// Referencia fija a un proceso: aunque termine y su PID se reutilice,
/// la señal no puede llegarle a otro.
struct PidFd(c_int);
impl PidFd {
    fn open(pid: i32) -> Option<PidFd> {
        let fd = unsafe { syscall(PIDFD_OPEN, pid as c_long, 0 as c_long) };
        (fd >= 0).then_some(PidFd(fd as c_int))
    }
    fn terminate(&self) -> bool {
        unsafe { syscall(PIDFD_SEND_SIGNAL, self.0 as c_long, SIGTERM as c_long, 0 as c_long, 0 as c_long) == 0 }
    }
}
impl Drop for PidFd {
    fn drop(&mut self) {
        unsafe { close(self.0) };
    }
}

// ---------- JSON ----------
enum Json {
    Bool(bool),
    Num(f64),
    Str(String),
    List(Vec<Json>),
    Obj(Vec<(&'static str, Json)>),
}
fn s(text: impl Into<String>) -> Json {
    Json::Str(text.into())
}
impl Json {
    fn write(&self, out: &mut String) {
        match self {
            Json::Bool(b) => out.push_str(if *b { "true" } else { "false" }),
            Json::Num(n) => out.push_str(&n.to_string()),
            Json::Str(text) => {
                out.push('"');
                for c in text.chars() {
                    match c {
                        '"' => out.push_str("\\\""),
                        '\\' => out.push_str("\\\\"),
                        c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
                        c => out.push(c),
                    }
                }
                out.push('"');
            }
            Json::List(items) => {
                out.push('[');
                for (i, item) in items.iter().enumerate() {
                    if i > 0 {
                        out.push(',');
                    }
                    item.write(out);
                }
                out.push(']');
            }
            Json::Obj(fields) => {
                out.push('{');
                for (i, (key, value)) in fields.iter().enumerate() {
                    if i > 0 {
                        out.push(',');
                    }
                    out.push_str(&format!("\"{key}\":"));
                    value.write(out);
                }
                out.push('}');
            }
        }
    }
}

// ---------- programas externos ----------
/// Salida de un comando; vacía si no existe o tarda demasiado.
fn run_for(cmd: &[&str], secs: u64) -> String {
    let child = Command::new(cmd[0]).args(&cmd[1..]).env("LC_ALL", "C")
        .stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn();
    let Ok(mut child) = child else { return String::new() };
    let mut pipe = child.stdout.take().unwrap();
    let (tx, rx) = mpsc::channel();
    thread::spawn(move || {
        let mut data = Vec::new();
        let _ = std::io::Read::read_to_end(&mut pipe, &mut data);
        let _ = tx.send(data);
    });
    let data = rx.recv_timeout(Duration::from_secs(secs));
    if data.is_err() {
        let _ = child.kill();
    }
    let _ = child.wait();
    data.map(|d| String::from_utf8_lossy(&d).into_owned()).unwrap_or_default()
}
fn run(cmd: &[&str]) -> String {
    run_for(cmd, 4)
}
/// ¿Terminó bien? None si no se pudo lanzar o pasó el tiempo.
fn succeeds(cmd: &[&str], secs: u64) -> Option<bool> {
    let mut child = Command::new(cmd[0]).args(&cmd[1..])
        .stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn().ok()?;
    let limit = Instant::now() + Duration::from_secs(secs);
    loop {
        if let Ok(Some(status)) = child.try_wait() {
            return Some(status.success());
        }
        if Instant::now() >= limit {
            let _ = child.kill();
            let _ = child.wait();
            return None;
        }
        thread::sleep(Duration::from_millis(50));
    }
}

// ---------- ss ----------
#[derive(Clone)]
struct Endpoint {
    addr: String,
    iface: String,
    port: u16,
}
type Owner = (String, i32); // (programa, pid)
struct Row {
    proto: String,
    state: String,
    local: Endpoint,
    peer: Endpoint,
    owners: Vec<Owner>,
}

/// "[::1]:80", "127.0.0.53%lo:53", "*:22" -> dirección, interfaz y puerto.
fn endpoint(text: &str) -> Endpoint {
    let (addr, port) = text.rsplit_once(':').unwrap_or(("", text));
    let (addr, iface) = addr.split_once('%').unwrap_or((addr, ""));
    Endpoint {
        addr: addr.trim_matches(|c| c == '[' || c == ']').into(),
        iface: iface.trim_end_matches(']').into(),
        port: port.parse().unwrap_or(0),
    }
}
/// Los primeros `n` campos separados por espacios y el resto sin tocar.
fn fields(line: &str, n: usize) -> (Vec<&str>, &str) {
    let mut rest = line.trim_start();
    let mut out = Vec::new();
    while out.len() < n && !rest.is_empty() {
        let end = rest.find(char::is_whitespace).unwrap_or(rest.len());
        out.push(&rest[..end]);
        rest = rest[end..].trim_start();
    }
    (out, rest)
}
/// users:(("nginx",pid=12,fd=3),("nginx",pid=11,fd=3)) -> dueños.
fn owners(mut text: &str) -> Vec<Owner> {
    let mut out = Vec::new();
    while let Some(start) = text.find("(\"") {
        text = &text[start + 2..];
        let Some(end) = text.find('"') else { break };
        let name = &text[..end];
        text = &text[end..];
        if let Some(tail) = text.strip_prefix("\",pid=") {
            let digits: String = tail.chars().take_while(char::is_ascii_digit).collect();
            if let Ok(pid) = digits.parse() {
                out.push((name.to_string(), pid));
            }
        }
    }
    out
}
fn parse_ss(text: &str) -> Vec<Row> {
    text.lines().filter_map(|line| {
        let (f, rest) = fields(line, 6);
        if f.len() < 6 || !["tcp", "udp"].contains(&f[0]) {
            return None;
        }
        Some(Row { proto: f[0].into(), state: f[1].into(), local: endpoint(f[4]), peer: endpoint(f[5]), owners: owners(rest) })
    }).collect()
}

fn is_loopback(e: &Endpoint) -> bool {
    e.iface == "lo" || match e.addr.parse() {
        Ok(IpAddr::V4(ip)) => ip.is_loopback(),
        Ok(IpAddr::V6(ip)) => ip.to_ipv4_mapped().map_or(ip.is_loopback(), |v4| v4.is_loopback()),
        Err(_) => false, // "*": escucha en todas
    }
}
fn is_multicast(addr: &str) -> bool {
    addr.parse::<IpAddr>().is_ok_and(|ip| ip.is_multicast())
}
fn show(host: &str, port: u16) -> String {
    if host.contains(':') { format!("[{host}]:{port}") } else { format!("{host}:{port}") }
}

// ---------- dueño de un puerto ----------
#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Protected,
    Admin,
    UserUnit,
    SystemUnit,
    Own,
    Docker,
}
impl Kind {
    fn name(self) -> &'static str {
        match self {
            Kind::Protected => "protected",
            Kind::Admin => "admin",
            Kind::UserUnit => "user-unit",
            Kind::SystemUnit => "system-unit",
            Kind::Own => "own",
            Kind::Docker => "docker",
        }
    }
}

/// Programas que sostienen la sesión: no se ofrece cerrarlos.
fn is_protected(name: &str) -> bool {
    ["niri", "qs", "quickshell", ".quickshell-wra", "(sd-pam)", "wireplumber", "Xwayland", "awww-daemon"].contains(&name)
        || ["systemd", "dbus-", "pipewire", "xwayland-satell", "polkit", "xdg-"].iter().any(|p| name.starts_with(p))
}
/// Unidades que no se detienen: un hijo suyo (un servidor lanzado desde la
/// sesión, por ejemplo) se cierra como proceso suelto.
fn is_session_unit(unit: &str) -> bool {
    let base = unit.trim_end_matches(".service").trim_end_matches(".scope");
    base == "niri" || base == "wireplumber"
        || base.strip_prefix("user@").is_some_and(|id| !id.is_empty() && id.bytes().all(|b| b.is_ascii_digit()))
        || ["dbus", "pipewire", "xdg-", "graphical", "session"].iter().any(|p| base.starts_with(p))
}
fn parent_of(pid: i32) -> i32 {
    let stat = fs::read(format!("/proc/{pid}/stat")).unwrap_or_default();
    let stat = String::from_utf8_lossy(&stat);
    stat.rsplit_once(')').and_then(|(_, tail)| tail.split_whitespace().nth(1)?.parse().ok()).unwrap_or(0)
}
/// Con varios procesos en el mismo socket, el padre (no sus trabajadores).
fn main_owner(owners: &BTreeSet<Owner>) -> &Owner {
    let is_root = |o: &&Owner| {
        let parent = parent_of(o.1);
        !owners.iter().any(|other| other.1 == parent)
    };
    owners.iter().filter(is_root).min_by_key(|o| o.1)
        .unwrap_or_else(|| owners.iter().min_by_key(|o| o.1).unwrap())
}
/// Unidad más interna del cgroup del proceso, y si es de la sesión del usuario.
fn unit_of(pid: i32) -> (String, bool) {
    let text = fs::read_to_string(format!("/proc/{pid}/cgroup")).unwrap_or_default();
    let path = text.trim().split_once("::").map_or("", |(_, p)| p);
    match path.split('/').filter(|p| p.ends_with(".service") || p.ends_with(".scope")).last() {
        Some(unit) => (unit.into(), path.contains("/user@") && !unit.starts_with("user@")),
        None => (String::new(), false),
    }
}
fn classify(name: &str, pid: i32) -> (Kind, String) {
    if is_protected(name) {
        return (Kind::Protected, String::new());
    }
    if !fs::metadata(format!("/proc/{pid}")).is_ok_and(|m| m.uid() == unsafe { getuid() }) {
        return (Kind::Admin, String::new());
    }
    let (unit, user) = unit_of(pid);
    if unit.ends_with(".service") && !is_session_unit(&unit) {
        return (if user { Kind::UserUnit } else { Kind::SystemUnit }, unit);
    }
    (Kind::Own, String::new())
}
fn service_name(port: u16, proto: &str) -> String {
    let proto = CString::new(proto).unwrap();
    // El puerto va en orden de red. Solo se llama desde el hilo principal.
    let found = unsafe { getservbyport(port.to_be() as c_int, proto.as_ptr()) };
    if found.is_null() {
        return "desconocido".into();
    }
    unsafe { CStr::from_ptr((*found).name) }.to_string_lossy().into_owned()
}

type Containers = HashMap<(String, u16), (String, String)>; // (proto, puerto) -> (id, nombre)

/// "0.0.0.0:8000-8001->80-81/tcp, 443/tcp" -> [(tcp, 8000), (tcp, 8001)]
fn published(ports: &str) -> Vec<(String, u16)> {
    let mut out = Vec::new();
    for item in ports.split(", ") {
        let Some((outer, inner)) = item.split_once("->") else { continue };
        let Some((_, range)) = outer.rsplit_once(':') else { continue };
        let Some((_, proto)) = inner.rsplit_once('/') else { continue };
        let (first, last) = range.split_once('-').unwrap_or((range, range));
        if let (Ok(first), Ok(last)) = (first.parse::<u16>(), last.parse::<u16>()) {
            out.extend((first..=last).map(|p| (proto.to_string(), p)));
        }
    }
    out
}
/// Solo si Docker ya está en marcha: preguntar con el socket en pie lo arrancaría.
fn containers() -> Containers {
    let mut found = Containers::new();
    if run(&["systemctl", "is-active", "docker.service"]).trim() != "active" {
        return found;
    }
    for line in run(&["docker", "ps", "--format", "{{.ID}}\t{{.Names}}\t{{.Ports}}"]).lines() {
        let mut parts = line.split('\t');
        let mut next = || parts.next().unwrap_or("").to_string();
        let (id, name, ports) = (next(), next(), next());
        for key in published(&ports) {
            found.insert(key, (id.clone(), name.clone()));
        }
    }
    found
}

/// Ruta por defecto: IP propia, router e interfaz.
#[derive(Default)]
struct Lan {
    ip: String,
    gateway: String,
    dev: String,
}
/// Valor que sigue a una palabra: ("dev", "... dev eth0 ...") -> "eth0".
fn after<'a>(key: &str, line: &'a str) -> &'a str {
    line.split_whitespace().skip_while(|w| *w != key).nth(1).unwrap_or("")
}
fn lan() -> Lan {
    let text = run(&["ip", "-4", "route", "show", "default"]);
    let line = text.lines().next().unwrap_or("");
    Lan { ip: after("src", line).into(), gateway: after("via", line).into(), dev: after("dev", line).into() }
}

struct Port {
    proto: String,
    port: u16,
    lan: bool,
    host: String,
    pid: i32,
    unit: String,
    target: String,
    name: String,
    kind: Kind,
    info: String,
}
impl Port {
    fn key(&self) -> String {
        format!("{}:{}", self.proto, self.port)
    }
    fn json(&self) -> Json {
        Json::Obj(vec![
            ("key", s(self.key())), ("proto", s(&self.proto)), ("port", Json::Num(self.port.into())),
            ("lan", Json::Bool(self.lan)), ("host", s(&self.host)), ("pid", Json::Num(self.pid.into())),
            ("unit", s(&self.unit)), ("target", s(&self.target)), ("name", s(&self.name)),
            ("kind", s(self.kind.name())), ("info", s(&self.info)),
        ])
    }
}

fn list_ports(docker: &Containers, ip: &str) -> Vec<Port> {
    // Un puerto puede tener varios sockets (IPv4, IPv6, por interfaz): una fila.
    let mut grouped: BTreeMap<(u16, String), (BTreeSet<Owner>, Vec<Endpoint>)> = BTreeMap::new();
    for row in parse_ss(&run(&["ss", "-H", "-tulnp"])) {
        let entry = grouped.entry((row.local.port, row.proto)).or_default();
        entry.0.extend(row.owners);
        entry.1.push(row.local);
    }
    grouped.into_iter().map(|((port, proto), (owners, addrs))| {
        let exposed: Vec<&str> = addrs.iter().filter(|e| !is_loopback(e)).map(|e| e.addr.as_str()).collect();
        let host = if exposed.is_empty() {
            addrs[0].addr.as_str()
        } else {
            exposed.iter().copied().find(|a| !["0.0.0.0", "::", "*"].contains(a) && !is_multicast(a))
                .unwrap_or(if ip.is_empty() { "0.0.0.0" } else { ip })
        };
        let mut item = Port {
            lan: !exposed.is_empty(), host: show(host, port), port, pid: 0, unit: String::new(),
            target: String::new(), name: String::new(), kind: Kind::Admin, info: String::new(), proto,
        };
        if let Some((id, name)) = docker.get(&(item.proto.clone(), port)) {
            item.kind = Kind::Docker;
            item.name = name.clone();
            item.target = id.clone();
            item.info = format!("{} · docker", item.proto);
        } else if !owners.is_empty() {
            let (name, pid) = main_owner(&owners).clone();
            let (kind, unit) = classify(&name, pid);
            let detail = match kind {
                Kind::UserUnit => format!("servicio {unit}"),
                Kind::SystemUnit => format!("servicio del sistema {unit}"),
                _ => format!("PID {pid}"),
            };
            item.info = format!("{} · {detail}", item.proto);
            item.target = if unit.is_empty() { name.clone() } else { unit.clone() };
            (item.name, item.pid, item.kind, item.unit) = (name, pid, kind, unit);
        } else {
            item.name = service_name(port, &item.proto);
            item.info = format!("{} · de otro usuario", item.proto);
        }
        item
    }).collect()
}

/// Vuelve a mirar quién tiene el puerto justo antes de actuar.
fn close_port(key: &str, pid: i32, target: &str) -> (bool, String) {
    // Se abre antes de mirar: así el PID no puede cambiar de dueño entre medias.
    let handle = if pid != 0 { PidFd::open(pid) } else { None };
    if pid != 0 && handle.is_none() {
        return (false, "El proceso ya no existe".into());
    }
    let ports = list_ports(&containers(), &lan().ip);
    let Some(row) = ports.iter().find(|r| r.key() == key && r.pid == pid && r.target == target) else {
        return (false, "El puerto cambió de dueño o ya se cerró; no se tocó nada".into());
    };
    let (what, cmd): (&str, Vec<&str>) = match row.kind {
        Kind::Own => {
            return match handle.is_some_and(|h| h.terminate()) {
                true => (true, format!("SIGTERM enviado a {}", row.name)),
                false => (false, "El proceso ya no existe".into()),
            };
        }
        Kind::UserUnit => (&row.unit, vec!["systemctl", "--user", "stop", &row.unit]),
        Kind::SystemUnit => (&row.unit, vec!["systemctl", "stop", &row.unit]), // pide contraseña (polkit)
        Kind::Docker => (&row.name, vec!["docker", "stop", target]),
        Kind::Protected | Kind::Admin => return (false, "No se puede cerrar desde aquí".into()),
    };
    match succeeds(&cmd, 90) {
        Some(true) => (true, format!("{what} detenido")),
        Some(false) => (false, format!("No se pudo detener {what}")),
        None => (false, "No se pudo detener".into()),
    }
}

// ---------- conexiones ----------
fn list_conns() -> Json {
    let mut apps: BTreeMap<String, Vec<String>> = BTreeMap::new();
    for row in parse_ss(&run(&["ss", "-H", "-tunp"])) {
        if row.state != "ESTAB" || is_loopback(&row.peer) {
            continue;
        }
        let owners: BTreeSet<Owner> = row.owners.into_iter().collect();
        let name = if owners.is_empty() { "otros (requiere admin)".into() } else { main_owner(&owners).0.clone() };
        let udp = if row.proto == "udp" { " udp" } else { "" };
        apps.entry(name).or_default().push(show(&row.peer.addr, row.peer.port) + udp);
    }
    let mut apps: Vec<_> = apps.into_iter().collect();
    apps.sort_by_key(|(_, hosts)| std::cmp::Reverse(hosts.len())); // estable: a igual cantidad, por nombre
    Json::List(apps.into_iter().map(|(name, hosts)| {
        let count = hosts.len() as f64;
        let unique: BTreeSet<String> = hosts.into_iter().collect();
        Json::Obj(vec![("name", s(name)), ("count", Json::Num(count)), ("hosts", Json::List(unique.into_iter().map(s).collect()))])
    }).collect())
}

// ---------- dispositivos ----------
struct Adapter {
    dev: String,
    kind: String,
    connected: bool,
    info: String,
}
fn adapters() -> Vec<Adapter> {
    run(&["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "device"]).lines().filter_map(|line| {
        let mut parts = line.split(':');
        let (dev, kind, state) = (parts.next()?, parts.next()?, parts.next().unwrap_or(""));
        if !["ethernet", "wifi"].contains(&kind) {
            return None;
        }
        let mut info = vec![dev.to_string()];
        let speed = fs::read_to_string(format!("/sys/class/net/{dev}/speed")).ok().and_then(|t| t.trim().parse::<i32>().ok());
        match speed {
            Some(mb) if mb >= 1000 => info.push(format!("{} Gb/s", mb as f64 / 1000.0)),
            Some(mb) if mb > 0 => info.push(format!("{mb} Mb/s")),
            _ => {}
        }
        let dns = run(&["nmcli", "-t", "-f", "IP4.DNS", "device", "show", dev]);
        if let Some((_, first)) = dns.lines().find_map(|l| l.split_once(':')) {
            info.push(format!("DNS {first}"));
        }
        Some(Adapter { dev: dev.into(), kind: kind.into(), connected: state.starts_with("connected"), info: info.join(" · ") })
    }).collect()
}
fn radios(found: &[Adapter]) -> Json {
    let wifi = found.iter().any(|a| a.kind == "wifi");
    let bt = fs::read_dir("/sys/class/bluetooth").is_ok_and(|mut d| d.next().is_some());
    let service = bt && run(&["systemctl", "is-active", "bluetooth.service"]).trim() == "active";
    Json::Obj(vec![
        ("wifi", Json::Obj(vec![
            ("present", Json::Bool(wifi)),
            ("on", Json::Bool(wifi && run(&["nmcli", "radio", "wifi"]).trim() == "enabled")),
        ])),
        ("bluetooth", Json::Obj(vec![
            ("present", Json::Bool(bt)),
            ("service", Json::Bool(service)),
            ("on", Json::Bool(service && run_for(&["bluetoothctl", "show"], 2).contains("Powered: yes"))),
        ])),
    ])
}
fn host_name(ip: &Ipv4Addr) -> String {
    let text = run_for(&["getent", "hosts", &ip.to_string()], 1);
    let name = text.split_whitespace().nth(1).unwrap_or("");
    if name.starts_with("localhost") { String::new() } else { name.into() }
}
/// Aplica `job` a cada elemento con varios hilos; resultados en orden.
fn parallel<T: Sync, R: Send>(items: &[T], workers: usize, job: impl Fn(&T) -> R + Sync) -> Vec<R> {
    let next = AtomicUsize::new(0);
    let mut done: Vec<(usize, R)> = thread::scope(|scope| {
        let handles: Vec<_> = (0..workers.min(items.len())).map(|_| scope.spawn(|| {
            let mut mine = Vec::new();
            while let Some((i, item)) = { let i = next.fetch_add(1, Ordering::Relaxed); items.get(i).map(|x| (i, x)) } {
                mine.push((i, job(item)));
            }
            mine
        })).collect();
        handles.into_iter().flat_map(|h| h.join().unwrap()).collect()
    });
    done.sort_by_key(|(i, _)| *i);
    done.into_iter().map(|(_, r)| r).collect()
}
/// Un ping a cada dirección del /24 propio. Solo redes privadas.
fn scan(ip: &str) {
    let Ok(own) = ip.parse::<Ipv4Addr>() else { return };
    if !own.is_private() {
        return;
    }
    let [a, b, c, _] = own.octets();
    let hosts: Vec<String> = (1..=254).map(|d| Ipv4Addr::new(a, b, c, d).to_string()).collect();
    parallel(&hosts, 48, |h| run_for(&["ping", "-n", "-c1", "-W1", h], 3));
}
fn neighbors(lan: &Lan) -> Json {
    if lan.dev.is_empty() {
        return Json::List(vec![]);
    }
    let text = run(&["ip", "-4", "neigh", "show", "dev", &lan.dev]);
    let found: BTreeMap<Ipv4Addr, &str> = text.lines().filter_map(|line| {
        let mac = after("lladdr", line);
        let ip = line.split_whitespace().next()?.parse().ok()?;
        (!mac.is_empty() && !line.contains("FAILED")).then_some((ip, mac))
    }).collect();
    let ips: Vec<Ipv4Addr> = found.keys().copied().collect();
    let names = parallel(&ips, 16, host_name);
    Json::List(ips.iter().zip(names).map(|(ip, name)| {
        let label = if ip.to_string() == lan.gateway { "router".into() } else if name.is_empty() { "dispositivo".into() } else { name };
        Json::Obj(vec![("ip", s(ip.to_string())), ("name", s(label)), ("mac", s(found[ip]))])
    }).collect())
}
fn devices(do_scan: bool) -> Json {
    let lan = lan();
    if do_scan {
        scan(&lan.ip);
    }
    let found = adapters();
    let radios = radios(&found);
    let list = found.into_iter().map(|a| Json::Obj(vec![
        ("dev", s(a.dev)), ("type", s(a.kind)), ("connected", Json::Bool(a.connected)), ("info", s(a.info)),
    ])).collect();
    Json::Obj(vec![("adapters", Json::List(list)), ("radios", radios), ("neighbors", neighbors(&lan))])
}

/// Ida y vuelta al router, en ms: no sale de la red local. -1 = sin respuesta.
fn latency(gateway: &str) -> f64 {
    if gateway.is_empty() {
        return -1.0;
    }
    let text = run_for(&["ping", "-n", "-c1", "-W1", gateway], 3);
    text.split_once("time=").and_then(|(_, t)| t.split_once(" ms")?.0.parse().ok()).unwrap_or(-1.0)
}

fn ports(quick: bool) -> Json {
    let lan = lan();
    let list = |docker: &Containers| ("ports", Json::List(list_ports(docker, &lan.ip).iter().map(Port::json).collect()));
    if quick {
        return Json::Obj(vec![list(&Containers::new())]);
    }
    // Docker, nmcli y ping a la vez: se espera solo al más lento.
    thread::scope(|scope| {
        let docker = scope.spawn(containers);
        let link = scope.spawn(|| adapters().into_iter().find(|a| a.dev == lan.dev).map_or(String::new(), |a| a.kind));
        let ping = scope.spawn(|| latency(&lan.gateway));
        Json::Obj(vec![
            list(&docker.join().unwrap()), ("ip", s(&lan.ip)),
            ("link", s(link.join().unwrap())), ("latency", Json::Num(ping.join().unwrap())),
        ])
    })
}

fn main() {
    let args: Vec<String> = std::env::args_os().skip(1).map(|a| a.to_string_lossy().into_owned()).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    let out = match args[..] {
        ["ports", ref rest @ ..] => ports(rest.contains(&"--quick")),
        ["conns", ..] => Json::Obj(vec![("conns", list_conns())]),
        ["devices", ref rest @ ..] => devices(rest.contains(&"--scan")),
        ["close", key, pid, target] if pid.parse::<i32>().is_ok_and(|p| p >= 0) => {
            let (ok, message) = close_port(key, pid.parse().unwrap(), target);
            Json::Obj(vec![("ok", Json::Bool(ok)), ("message", s(message))])
        }
        _ => {
            eprintln!("uso: net ports [--quick] | conns | devices [--scan] | close CLAVE PID DUEÑO");
            std::process::exit(2);
        }
    };
    let mut text = String::new();
    out.write(&mut text);
    println!("{text}");
}
