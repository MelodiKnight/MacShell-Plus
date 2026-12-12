#!/usr/bin/env python3
"""wifi-locate.py — where am I, from the Wi-Fi networks around (local MacShell addition, used by the weather widget).

Lists nearby access points with nmcli and asks, in order:
  1. Google's Geolocation API, when a key is saved in ~/.config/macshell/google-geolocation.key (Settings > Widgets);
  2. BeaconDB (https://beacondb.net, an open community Wi-Fi location database);
then names the place with OpenStreetMap's reverse geocoding.
Prints {"lat", "lon", "accuracy", "place", "source"} on success, exits 1 when it cannot tell (the widget then falls back to IP).

Privacy: only the IDs (BSSIDs) and signal strengths of nearby networks are sent, never their names; networks
whose name ends in "_nomap" (the owner's opt-out) are left out. The position is rounded to ~100 m before it is used
anywhere else.
"""
import json, os, subprocess, sys, urllib.parse, urllib.request

KEY_FILE = os.path.expanduser("~/.config/macshell/google-geolocation.key")
# Google's free allowance is 10,000 requests a month and its console offers no daily cap for this API, so the cap is here:
# at most 300 a day and 9,000 a calendar month (normal use is ~100 a day). Past either, Google is skipped (BeaconDB/IP).
COUNT_FILE = os.path.expanduser("~/.local/state/macshell/google-geolocation-count.json")
DAY_CAP, MONTH_CAP = 300, 9000


def google_allowed():
    import datetime
    today = datetime.date.today().isoformat()
    try:
        c = json.load(open(COUNT_FILE))
    except Exception:
        c = {}
    if c.get("day") != today:
        c["day"], c["n"] = today, 0
    if c.get("month") != today[:7]:
        c["month"], c["m"] = today[:7], 0
    if c["n"] >= DAY_CAP or c["m"] >= MONTH_CAP:
        return False
    c["n"] += 1; c["m"] += 1                 # counted before the call, so a failed call still counts (Google bills those too)
    os.makedirs(os.path.dirname(COUNT_FILE), exist_ok=True)
    tmp = COUNT_FILE + ".tmp"
    json.dump(c, open(tmp, "w")); os.replace(tmp, COUNT_FILE)
    return True

UA = "MacShell-weather/1.0"


def split_escaped(line):
    """nmcli -t output: fields separated by ':', literal ':' escaped as '\\:'."""
    out, cur, i = [], "", 0
    while i < len(line):
        c = line[i]
        if c == "\\" and i + 1 < len(line):
            cur += line[i + 1]; i += 2; continue
        if c == ":":
            out.append(cur); cur = ""
        else:
            cur += c
        i += 1
    out.append(cur)
    return out


def access_points():
    try:
        txt = subprocess.run(["nmcli", "-t", "-f", "SSID,BSSID,SIGNAL,FREQ", "device", "wifi", "list", "--rescan", "auto"],
                             capture_output=True, text=True, timeout=20).stdout
    except Exception:
        return []
    aps, seen = [], set()
    for line in txt.splitlines():
        f = split_escaped(line)
        if len(f) < 4:
            continue
        ssid, bssid, signal, freq = f[0], f[1].lower(), f[2], f[3]
        if not bssid or bssid in seen or ssid.endswith("_nomap"):
            continue
        seen.add(bssid)
        try:
            sig = int(signal)
        except ValueError:
            continue
        ap = {"macAddress": bssid, "signalStrength": int(sig / 2 - 100)}   # nmcli gives 0-100 %, BeaconDB wants dBm
        try:
            ap["frequency"] = int(freq.split()[0])
        except (ValueError, IndexError):
            pass
        aps.append(ap)
    return aps


def http(url, data=None):
    req = urllib.request.Request(url, data=data, headers={"User-Agent": UA, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=12) as r:
        return json.loads(r.read().decode())


def main():
    aps = access_points()
    if len(aps) < 2:                       # one access point is not enough for a position
        return 1
    body = json.dumps({"considerIp": False, "wifiAccessPoints": aps}).encode()
    services = []
    try:
        key = open(KEY_FILE).read().strip()
        if key and google_allowed():
            services.append(("google", "https://www.googleapis.com/geolocation/v1/geolocate?key=" + urllib.parse.quote(key)))
    except OSError:
        pass
    services.append(("beacondb", "https://api.beacondb.net/v1/geolocate"))
    for source, url in services:
        try:
            o = http(url, body)
            lat, lon = round(o["location"]["lat"], 3), round(o["location"]["lng"], 3)
            acc = int(o.get("accuracy", 0))
            break
        except Exception as e:
            if "-v" in sys.argv:
                msg = e.read().decode()[:300] if hasattr(e, "read") else str(e)
                print(source, "failed:", msg, file=sys.stderr)
    else:
        return 1
    place = ""
    try:
        q = urllib.parse.urlencode({"format": "jsonv2", "lat": lat, "lon": lon, "zoom": 14, "accept-language": "en"})
        a = http("https://nominatim.openstreetmap.org/reverse?" + q).get("address", {})
        for k in ("village", "town", "city", "suburb", "municipality", "county"):
            if a.get(k):
                place = a[k]; break
    except Exception:
        pass
    print(json.dumps({"lat": lat, "lon": lon, "accuracy": acc, "place": place, "source": source}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
