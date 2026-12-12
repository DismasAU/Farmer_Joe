"""Read the latest Auctionator scan prices from WTF SavedVariables (CBOR per realm), copper per item ID.

Only used by the build tools to rank items by what they actually sell for; the addon itself prices
items live through Auctionator's API.
"""
import glob
import os
import re

from questiedb import cbor

HERE = os.path.dirname(os.path.abspath(__file__))
WTF = os.path.join(HERE, "..", "..", "..", "..", "WTF", "Account")

ESC = {ord("n"): 10, ord("t"): 9, ord("r"): 13, ord("a"): 7, ord("b"): 8, ord("f"): 12, ord("v"): 11,
       92: 92, 34: 34, 39: 39, 10: 10}


def lua_unescape(b):
    out, i = bytearray(), 0
    while i < len(b):
        c = b[i]
        if c != 92:
            out.append(c)
            i += 1
            continue
        n = b[i + 1]
        if 48 <= n <= 57:
            j = i + 1
            while j < len(b) and j < i + 4 and 48 <= b[j] <= 57:
                j += 1
            out.append(int(b[i + 1:j]))
            i = j
        else:
            out.append(ESC[n])
            i += 2
    return bytes(out)


STR = re.compile(rb'\n\["([^"]+)"\] = "((?:[^"\\]|\\.|\\\n)*)"', re.S)


def load_prices():
    """realm -> {itemID: copper}, each item's latest minimum buyout ('m')."""
    out = {}
    for path in glob.glob(os.path.join(WTF, "*", "SavedVariables", "Auctionator.lua")):
        data = open(path, "rb").read()
        start = data.index(b"AUCTIONATOR_PRICE_DATABASE = {")
        end = data.index(b"\n}", start)
        for m in STR.finditer(data[start:end]):
            realm = m.group(1).decode()
            try:
                db = cbor(lua_unescape(m.group(2)))
            except Exception as e:
                print("skip", realm, e)
                continue
            prices = {}
            for k, v in db.items():  # Auctionator's CBOR encodes Lua strings as byte strings
                if isinstance(k, bytes):
                    k = k.decode("utf-8", "replace")
                if isinstance(k, str) and k.isdigit() and isinstance(v, dict) and v.get(b"m"):
                    prices[int(k)] = v[b"m"]
            out[realm] = prices
    return out


if __name__ == "__main__":
    for r, d in load_prices().items():
        print(r, len(d), "items;", "Essence of Air", d.get(7082), "Elemental Fire", d.get(7068), "Essence of Earth", d.get(7076))
