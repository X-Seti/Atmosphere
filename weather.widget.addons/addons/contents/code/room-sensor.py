#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: room temperature sensor (Tuya / Smart Life, WiFi)
"""
Reads a WiFi thermometer / hygrometer over the home network, without the cloud.

  room-sensor.py setup   once: gets the sensor's local key through the Smart Life app (type your
                         User Code, scan a QR code), finds the sensor on the network, takes a reading
  room-sensor.py read    prints one reading as JSON: {"t": .., "temperature": .., "humidity": ..}
  room-sensor.py log     the same, and adds it to this month's ~/.local/share/atmosphere-widget/room-YYYY-MM.csv

The sign-in is the one Home Assistant uses: Tuya's own device-sharing package with Home Assistant's
public app registration. No password is typed here, and the sign-in is ended as soon as the key has
been read. Only the sensor's id, key and address are kept, in ~/.config/atmosphere/room-sensor.json,
readable by you alone; the key is never printed.
Needs: tinytuya (reading), tuya-device-sharing-sdk and qrcode (setup only).
"""
##Methods list - die, save, load, find_hosts, raw_status, guess, reading, sign_in, setup, read, write_csv, main
import concurrent.futures, ipaddress, json, os, re, socket, sys, time

CONF = os.path.expanduser("~/.config/atmosphere/room-sensor.json")
CLIENT, SCHEMA = "HA_3y9q4ak7g4ephrvke", "haauthorize"      # Home Assistant's public registration
PORT = 6668


def die(msg):
    print(msg, file=sys.stderr)
    sys.exit(1)


def save(c):
    os.makedirs(os.path.dirname(CONF), mode=0o700, exist_ok=True)
    tmp = CONF + ".tmp"
    if os.path.exists(tmp): os.unlink(tmp)
    with os.fdopen(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as f:
        json.dump(c, f, indent=1)
    os.replace(tmp, CONF)


def load():
    try:
        with open(CONF) as f: return json.load(f)
    except (OSError, ValueError):
        die("The room sensor isn't set up yet: run this with 'setup'")


def find_hosts():
    """Addresses on this home network that answer on Tuya's port."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.connect(("192.0.2.1", 9))                 # sends nothing: just picks the network card
    me = s.getsockname()[0]; s.close()
    if not ipaddress.ip_address(me).is_private: return []
    def try_one(ip):
        try:
            with socket.create_connection((ip, PORT), timeout=1.2): return ip
        except OSError: return None
    ips = [str(i) for i in ipaddress.ip_network(me + "/24", strict=False).hosts() if str(i) != me]
    with concurrent.futures.ThreadPoolExecutor(64) as ex:
        return [i for i in ex.map(try_one, ips) if i]


def raw_status(c, ip, version):
    import tinytuya
    d = tinytuya.Device(c["id"], ip, c["key"], version=version, connection_timeout=4)
    d.set_socketRetryLimit(1)
    try: r = d.status() or {}
    except Exception: r = {}
    finally: d.close()
    return r.get("dps") or None


def guess(dps, status):
    """Which data point is which: match the local numbers to the names the cloud gave."""
    out = {}
    for want, names in (("temperature", ("va_temperature", "temp_current", "temperature")),
                        ("humidity", ("va_humidity", "humidity_value", "humidity_current", "humidity"))):
        for n in names:
            v = status.get(n)
            if v is None: continue
            hit = [k for k, x in dps.items() if type(x) in (int, float) and x == v]
            if hit: out[want] = hit[0]; break
    # the usual places on Tuya thermometers
    if "temperature" not in out and type(dps.get("1")) in (int, float): out["temperature"] = "1"
    if "humidity" not in out and type(dps.get("2")) in (int, float): out["humidity"] = "2"
    return out


def reading(c, dps):
    r = {"t": int(time.time()), "name": c.get("name", "")}
    for k in ("temperature", "humidity"):
        v = dps.get(c.get("dp", {}).get(k, ""))
        if type(v) in (int, float): r[k] = round(v / 10 ** c.get("scale", {}).get(k, 0), 1)
    return r


def sign_in():
    from tuya_sharing import LoginControl, Manager
    import qrcode
    print("In the Smart Life app: Me > the cog (top right) > Account and Security > User Code\n")
    code = input("Your User Code: ").strip()
    if not re.fullmatch(r"[A-Za-z0-9]{4,20}", code): die("That doesn't look like a User Code")
    login = LoginControl()
    r = login.qr_code(CLIENT, SCHEMA, code)
    if not r.get("success"): die("Tuya said no: " + str(r.get("msg", "unknown reason")))
    token = r["result"]["qrcode"]
    q = qrcode.QRCode(border=2)
    q.add_data("tuyaSmart--qrLogin?token=" + token)
    q.print_ascii(invert=True)
    print("Scan this with the Smart Life app's own scanner (Home, + at the top right, Scan) and confirm.")
    print("Waiting", end="", flush=True)
    for _ in range(60):
        time.sleep(3); print(".", end="", flush=True)
        ok, info = login.login_result(token, CLIENT, code)
        if ok: break
    else: die("\nNobody confirmed in 3 minutes - run setup again for a new code")
    print(" signed in")
    keep = {k: info.get(k) for k in ("t", "uid", "expire_time", "access_token", "refresh_token")}
    m = Manager(CLIENT, code, info["terminal_id"], info["endpoint"], keep, None)
    try:
        m.update_device_cache()
        return list(m.device_map.values())
    finally:
        try: m.user_repository.unload(info["terminal_id"])      # end this sign-in again
        except Exception: pass


def setup():
    devs = sign_in()
    if not devs: die("No devices in this Smart Life account")
    def is_sensor(d): return d.category in ("wsdcg", "ldcg") or any(re.search("temp|humid", k) for k in (d.status or {}))
    devs.sort(key=lambda d: not is_sensor(d))
    print("\nDevices in your account:")
    for i, d in enumerate(devs, 1):
        print(f"  {i}. {d.name} ({d.product_name})" + ("  <- looks like the thermometer" if is_sensor(d) else ""))
    a = input("Which one is the room sensor? [1] ").strip() or "1"
    if not a.isdigit() or not 1 <= int(a) <= len(devs): die("No such number")
    d = devs[int(a) - 1]
    status = dict(d.status or {})
    c = {"name": d.name, "id": d.id, "key": d.local_key, "scale": {}, "dp": {}}
    for code, rng in (d.status_range or {}).items():
        try: s = int(json.loads(rng.values).get("scale", 0))
        except (ValueError, AttributeError, TypeError): continue
        if re.search("temp", code) and "current" in code or code == "va_temperature": c["scale"]["temperature"] = s
        if re.search("humid", code) and not re.search("alarm|max|min|sens", code): c["scale"]["humidity"] = s
    save(c)
    print("Key saved. Looking for the sensor on your network...")
    for ip in find_hosts():
        for v in (3.3, 3.4, 3.5):
            dps = raw_status(c, ip, v)
            if dps:
                c.update(ip=ip, version=v, dp=guess(dps, status)); save(c)
                print("Found it at", ip)
                print("Raw values:", {k: x for k, x in dps.items() if type(x) in (int, float, bool)})
                print("Reading:", json.dumps(reading(c, dps)))
                print("\nDoes that match its screen? If so, setup is finished.")
                return
    print("The key is saved, but the sensor didn't answer on this network. Is it on the same WiFi as this machine?")


def write_csv(r):
    if "temperature" not in r: return
    now = time.localtime(r["t"])
    p = os.path.expanduser(time.strftime("~/.local/share/atmosphere-widget/room-%Y-%m.csv", now))
    try:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        new = not os.path.exists(p)
        with open(p, "a") as f:
            if new: f.write("time,temperature_c,humidity_percent\n")
            f.write(f"{time.strftime('%Y-%m-%d %H:%M', now)},{r['temperature']},{r.get('humidity', '')}\n")
    except OSError as e: print("room log:", e, file=sys.stderr)


def read(log=False):
    c = load()
    dps = raw_status(c, c["ip"], c["version"]) if c.get("ip") else None
    if not dps:                                   # the router may have given it a new address
        for ip in find_hosts():
            dps = raw_status(c, ip, c.get("version", 3.3))
            if dps: c["ip"] = ip; save(c); break
    if not dps: die("The room sensor didn't answer")
    r = reading(c, dps)
    if log: write_csv(r)
    print(json.dumps(r))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "setup":
        try: setup()
        except KeyboardInterrupt: die("\nStopped")
    elif cmd == "read": read()
    elif cmd == "log": read(log=True)
    else: print(__doc__)
