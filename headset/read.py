#!/usr/bin/env python3
"""Read-only snapshot of the Corsair HS80 RGB Wireless for the shell.

Uses the Hs80 class of ../hs80-headset/hs80_client.py, which only sends GET requests (no property is ever written),
and prints ONE json line: {"ok": true, ...values} or {"ok": false, "error": "..."}.
Errors: "no-dongle" (no 1b1c:0a6b hidraw), "permission", "silent" (dongle plugged in, headset does not answer).
Values are the decoded properties: battery (percent), batteryState (1 charging, 2 discharging, 3 full), micMuted,
boomUp, sidetoneMuted, sidetone, micLevel (percent), powerSaving, shutoffMin, fwHeadset, fwBootloader, fwDongle (u32).
"""
import glob
import json
import os
import sys

sys.path.insert(0, "/home/tk421/Development/hs80-headset")
import hs80_client as hs  # noqa: E402


def nodes():
    found = []
    for uevent in sorted(glob.glob("/sys/class/hidraw/hidraw*/device/uevent")):
        try:
            text = open(uevent).read()
        except OSError:
            continue
        if "00001B1C:00000A6B" in text.upper():
            found.append("/dev/" + uevent.split("/")[4])
    return found


def main():
    paths = nodes()
    if not paths:
        print(json.dumps({"ok": False, "error": "no-dongle"}))
        return
    denied = False
    for path in paths:
        try:
            dev = hs.Hs80(path)
        except PermissionError:
            denied = True
            continue
        except OSError:
            continue
        try:
            first = dev.get(0x0F, timeout=1.2)
            if first is None or first[0] != 0:
                continue
            raw = {0x0F: first[1]}
            for prop in (0x10, 0x8E, 0xA6, 0x46, 0x47, 0x8F, 0x0B, 0x0E, 0x13, 0x14, 0x15):
                r = dev.get(prop, timeout=0.8)
                if r is not None and r[0] == 0:
                    raw[prop] = r[1]
            out = {"ok": True, "node": os.path.basename(path)}
            pct = lambda v: round((v & 0xFFFF) / 10, 1)
            out["battery"] = pct(raw[0x0F])
            names = {
                0x10: ("batteryState", lambda v: v & 0xFF), 0x8E: ("micMuted", lambda v: bool(v & 0xFF)),
                0xA6: ("boomUp", lambda v: bool(v & 0xFF)), 0x46: ("sidetoneMuted", lambda v: bool(v & 0xFF)),
                0x47: ("sidetone", pct), 0x8F: ("micLevel", pct), 0x0B: ("powerSaving", lambda v: bool(v & 0xFF)),
                0x0E: ("shutoffMin", lambda v: round(v / 60000)), 0x13: ("fwHeadset", lambda v: v),
                0x14: ("fwBootloader", lambda v: v), 0x15: ("fwDongle", lambda v: v),
            }
            for prop, (key, conv) in names.items():
                if prop in raw:
                    out[key] = conv(raw[prop])
            print(json.dumps(out))
            return
        finally:
            dev.close()
    print(json.dumps({"ok": False, "error": "permission" if denied else "silent"}))


if __name__ == "__main__":
    main()
