"""Complete per-mob drop chances from the CMaNGOS classic-db full dump.

ForeverPath_ClassicDB keeps only the top five sources per item, so most mobs that drop an item
(Essence of Earth: 33 droppers, 4 kept) look as if they don't. This reads the full loot tables:

  python tools/cmangos.py --fetch   # download Full_DB/ClassicDB_*.sql.gz from github.com/cmangos/classic-db
                                    # into tools/.cmangos (gitignored), then build tools/.cmangos/loot.json
  python tools/cmangos.py           # rebuild loot.json from the downloaded dump

Effective chance per kill, in percent:
  group 0      each row rolls on its own at its chance
  group N      the mob gets at most one item from the group: rows with a chance keep it, rows with 0
               split what's left equally
  references   a row with mincountOrRef = -R rolls reference template R (at the row's chance,
               maxcount times); items inside count at their own effective chance in R
Quest-only items (negative chance) are skipped.
"""
import gzip
import json
import os
import re
import sys
import urllib.request
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, ".cmangos")
OUT = os.path.join(DIR, "loot.json")
REPO_API = "https://api.github.com/repos/cmangos/classic-db/contents/Full_DB"

ROW = re.compile(r"\(((?:[^()']|'(?:[^'\\]|\\.)*')*)\)")
VAL = re.compile(r"'((?:[^'\\]|\\.)*)'|([^,]+)")


def fetch():
    os.makedirs(DIR, exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(REPO_API, headers={"User-Agent": "farmer-joe-build"})) as r:
        files = json.loads(r.read())
    dump = next(f for f in files if f["name"].endswith(".sql.gz"))
    path = os.path.join(DIR, dump["name"])
    if not os.path.exists(path):
        print("downloading", dump["name"])
        urllib.request.urlretrieve(dump["download_url"], path)
    return path


def dump_path():
    for n in sorted(os.listdir(DIR)) if os.path.isdir(DIR) else []:
        if n.endswith(".sql.gz"):
            return os.path.join(DIR, n)
    sys.exit("No CMaNGOS dump in tools/.cmangos; run python tools/cmangos.py --fetch")


def rows(line):
    for m in ROW.finditer(line[line.index(" VALUES ") + 8:]):
        yield [q if bare == "" else bare for q, bare in VAL.findall(m.group(1))]


def parse(path):
    tables = {"creature_loot_template": defaultdict(list), "reference_loot_template": defaultdict(list)}
    loot_id, cols = {}, None
    in_ct = False
    with gzip.open(path, "rt", encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("CREATE TABLE `creature_template`"):
                in_ct, cols = True, []
                continue
            if in_ct:
                m = re.match(r"\s+`(\w+)`", line)
                if m:
                    cols.append(m.group(1))
                elif line.startswith(")"):
                    in_ct = False
                continue
            if line.startswith("INSERT INTO `creature_template`"):
                ie, il = cols.index("Entry"), cols.index("LootId")
                for r in rows(line):
                    loot_id[int(r[ie])] = int(r[il])
                continue
            for t, store in tables.items():
                if line.startswith(f"INSERT INTO `{t}`"):
                    for r in rows(line):
                        entry, item, ch, grp, mn, mx = int(r[0]), int(r[1]), float(r[2]), int(r[3]), int(r[4]), int(r[5])
                        store[entry].append((item, ch, grp, mn, mx))
    return loot_id, tables["creature_loot_template"], tables["reference_loot_template"]


def effective(entries, refs, depth=0):
    """item -> effective % per roll of this template (references expanded)."""
    out = defaultdict(float)
    groups = defaultdict(list)
    for e in entries:
        groups[e[2]].append(e)
    for gid, es in groups.items():
        if gid == 0:
            probs = [(e, e[1]) for e in es]
        else:
            fixed = sum(max(e[1], 0) for e in es if e[1] != 0)
            zeros = [e for e in es if e[1] == 0]
            share = max(0.0, 100.0 - fixed) / len(zeros) if zeros else 0.0
            probs = [(e, e[1] if e[1] != 0 else share) for e in es]
        for (item, ch, grp, mn, mx), p in probs:
            if p <= 0:  # quest-only
                continue
            if mn < 0:
                if depth > 4:
                    continue
                inner = effective(refs.get(-mn, []), refs, depth + 1)
                for i, q in inner.items():
                    out[i] += p / 100.0 * q * max(mx, 1)
            else:
                out[item] += p
    return out


def build():
    loot_id, creature, refs = parse(dump_path())
    res = {}
    for npc, lid in loot_id.items():
        if lid and lid in creature:
            eff = effective(creature[lid], refs)
            eff = {i: round(min(p, 100.0), 4) for i, p in eff.items() if p >= 0.01}
            if eff:
                res[npc] = eff
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(res, f)
    print(f"{OUT}: {len(res)} NPCs with loot")


def load():
    """npcID -> {itemID: effective %} or {} when the dump hasn't been fetched."""
    if not os.path.exists(OUT):
        return {}
    with open(OUT, encoding="utf-8") as f:
        return {int(n): {int(i): p for i, p in d.items()} for n, d in json.load(f).items()}


if __name__ == "__main__":
    if "--fetch" in sys.argv:
        fetch()
    build()
