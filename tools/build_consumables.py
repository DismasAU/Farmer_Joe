"""Build Consumables.lua: best-in-slot raid consumables per class and spec, and where to get them.

Usage:
    python tools/build_consumables.py

Reads the curated lists in consumable_specs.py, then for every item:
  - its recipe from the WoW Forever client (ForeverPath RecipeCatalogue): profession, skill, reagents,
    and the recipe item that teaches it (with where that recipe comes from)
  - for every reagent (and the reagents of reagents that are crafted, e.g. Stonescale Oil):
      vendors that always stock it (ForeverPath_ClassicDB Vendors.lua)
      herb and ore nodes that give it, by zone (ForeverPath_ClassicDB Objects.lua)
      the best mobs to farm it from (CMaNGOS / Wowhead drop rates via classicdb.py)
      fishing notes for fish (consumable_specs.FISHING)
The addon adds the curated Farmer Joe farms whose loot includes a reagent at run time.

Output:
    ns.consumables.specs[CLASS] = { { spec, role, { { itemID, group, alt }, ... } }, ... }
    ns.consumables.items[itemID] = { name, quality, effect, prof, skill, spellID, makes, { matID, count, ... },
                                     recipeItem, recipeSource, source }
    ns.consumables.mats[itemID]  = { name, quality, vendor = { price, "Name (Zone)", ... },
                                     nodes = { skill, kind, "Zone", count, ... },
                                     mobs = { npcID, "Name", "Zone", minLevel, maxLevel, pct, ... },
                                     fish = "text", made = "text", craft = { prof, skill, matID, count, ... } }
"""
import os
import re
import sys
from collections import defaultdict

from classicdb import ClassicDB, _read, ADDONS
from build_writs import read_catalogue
import consumable_specs as S

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "Consumables.lua")
OBJECT_FILE = os.path.join(ADDONS, "ForeverPath_ClassicDB", "Objects.lua")
VENDOR_FILE = os.path.join(ADDONS, "ForeverPath_ClassicDB", "Vendors.lua")
CATALOGUE = os.path.join(ADDONS, "ForeverPath", "Data", "RecipeCatalogue.lua")

MAX_MOBS = 4
MAX_ZONES = 4
MIN_PCT = 1.0
SKIP_RANKS = {2, 3, 4}   # rare elite, boss, rare
FACTION_NPC = {1, 2}


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def read_recipe_extra():
    """spellID -> teachItem (first one), for the recipes read_catalogue keeps."""
    teach = {}
    rx = re.compile(r'\s*\[(\d+)\] = \{ "(?:[^"\\]|\\.)*", \d+, \d+, \d+, \d+, \d+, \d+, \d+, (\{[\d, ]*\}|\d+|false), ')
    section = None
    with open(CATALOGUE, encoding="utf-8") as f:
        for line in f:
            m = re.match(r"(?:Catalogue\.)?(\w+) = \{\s*$", line)
            if m:
                section = m.group(1)
                continue
            if section == "recipes":
                m = rx.match(line)
                if m:
                    t = m.group(2)
                    ids = [int(x) for x in re.findall(r"\d+", t)] if t != "false" else []
                    if ids:
                        teach[int(m.group(1))] = ids[0]
    return teach


def read_nodes(db):
    """item name -> (skill, kind, {uiMapID: spawn count})."""
    out = {}
    text = _read(OBJECT_FILE)
    for m in re.finditer(r'^\[(\d+)\]=\{"((?:[^"\\]|\\.)*)",\d+,(\{[-\d,]*\}|nil),(\d),(\d+)\}', text, re.M):
        name, spawns, lock, skill = m.group(2), m.group(3), int(m.group(4)), int(m.group(5))
        if lock not in (1, 2):
            continue
        gives = []
        if lock == 1:
            gives.append(name)
        else:
            base = re.sub(r"^(Small |Rich |Ooze Covered |Hakkari |Large |Lesser )+", "", name)
            metal = re.sub(r" (Vein|Deposit)$", "", base)
            gives.append(metal + " Ore")
            if metal == "Thorium":
                gives.append("Dense Stone")
            elif metal == "Mithril":
                gives.append("Solid Stone")
        nums = [int(x) for x in re.findall(r"-?\d+", spawns)] if spawns != "nil" else []
        for g in gives:
            sk, kind, zones = out.get(g, (skill, "herb" if lock == 1 else "ore", defaultdict(int)))
            for i in range(0, len(nums) - 2, 3):
                if nums[i] > 0:
                    zones[nums[i]] += 1
            out[g] = (min(sk, skill), kind, zones)
    return out


def read_vendors():
    """itemID -> (price, [npcID, ...]) for items some vendor always stocks."""
    out = {}
    for m in re.finditer(r"^\[(\d+)\]=\{([-\d,]+)\}", _read(VENDOR_FILE), re.M):
        nums = [int(x) for x in m.group(2).split(",") if x]
        npcs = [nums[i] for i in range(2, len(nums) - 1, 2) if nums[i + 1] == 0]
        if npcs:
            out[int(m.group(1))] = (nums[0], npcs)
    return out


def best_mobs(db, iid):
    rows = []
    for nid, pct in db.drops.get(iid, {}).items():
        n = db.npcs.get(nid)
        if not n or pct < MIN_PCT or pct >= 95 or n["max"] > 63:
            continue
        if n["rank"] in SKIP_RANKS or n["side"] in FACTION_NPC or len(n["spawns"]) < 3:
            continue
        zone, x, y, inst = db.npc_location(nid)
        if not zone:
            continue
        score = pct * min(len(n["spawns"]), 40) * (0.3 if inst else 1)
        rows.append((score, nid, n, zone, pct, inst))
    rows.sort(key=lambda r: -r[0])
    out, seen = [], set()
    for score, nid, n, zone, pct, inst in rows:
        key = (n["name"], zone)
        if key in seen:
            continue
        seen.add(key)
        out.append((nid, n["name"], zone + (" (dungeon)" if inst else ""), n["min"], n["max"], pct))
        if len(out) >= MAX_MOBS:
            break
    return out


def main():
    db = ClassicDB()
    recipes, profs = read_catalogue()
    teach = read_recipe_extra()
    nodes = read_nodes(db)
    vendors = read_vendors()

    def item_id(name):
        it = db.item(name)
        if not it:
            sys.exit("unknown item: " + name)
        return it["id"]

    specs, used = {}, []
    for cls, rows in S.CLASSES.items():
        specs[cls] = []
        for spec, role_, lst in rows:
            entries = []
            for name, group in lst:
                alt = name.startswith("?")
                iid = item_id(name.lstrip("?"))
                entries.append((iid, group, alt))
                if iid not in used:
                    used.append(iid)
            specs[cls].append((spec, role_, entries))

    def recipe_info(iid):
        r = recipes.get(iid)
        if not r:
            return None
        sl, minsk, yel, grey, mats, spell = r
        # trainer recipes carry minSkill 1; the skill to learn them is about 15 below yellow
        skill = minsk if minsk > 1 else max(1, yel - 15)
        return profs.get(sl, str(sl)), skill, spell, apply_hotfix(iid, list(mats))

    hotfixed = []

    def apply_hotfix(iid, mats):
        """Reagent counts from the WoW Forever hotfix the client tables predate (S.HOTFIX)."""
        fix = S.HOTFIX.get(db.items[iid]["name"]) if iid in db.items else None
        if not fix:
            return mats
        for reagent, new in fix.items():
            rid = item_id(reagent)
            if rid not in mats[0::2]:
                sys.exit(f"hotfix: {reagent} is not a reagent of {db.items[iid]['name']}")
            k = mats.index(rid)
            if isinstance(new, tuple):          # reagent replaced by another
                mats[k], mats[k + 1] = item_id(new[0]), new[1]
            else:
                mats[k + 1] = new
        hotfixed.append(db.items[iid]["name"])
        return mats

    def vendor_names(iid):
        """One Alliance and one Horde vendor that always stock the item, 'Name (Zone)'."""
        names = []
        npcs = vendors.get(iid, (0, []))[1]
        for side in (1, 2):
            for nid in npcs:
                n = db.npcs.get(nid)
                if n and n["side"] == side:
                    zone = db.npc_location(nid)[0]
                    if zone:
                        names.append(f"{n['name']} ({zone})")
                        break
        if not names:
            for nid in npcs[:2]:
                n = db.npcs.get(nid)
                zone = n and db.npc_location(nid)[0]
                if zone:
                    names.append(f"{n['name']} ({zone})")
        return names

    def source_text(iid):
        """Where a non-crafted item (or a recipe item) comes from."""
        if iid in vendors:
            names = vendor_names(iid)
            return "Sold by " + (" or ".join(names) if names else "vendors")
        mobs = best_mobs(db, iid)
        if mobs:
            return "Drops from " + ", ".join(f"{m[1]} ({m[2]})" for m in mobs[:2])
        return None

    items, mats_needed = {}, []
    for iid in used:
        it = db.items[iid]
        name = it["name"]
        rec = recipe_info(iid)
        e = {"name": name, "quality": it["quality"], "effect": S.EFFECT.get(name, "")}
        if rec:
            prof, skill, spell, mats = rec
            e.update(prof=prof, skill=skill, spell=spell, mats=mats)
            ti = teach.get(spell)
            if ti and ti in db.items:
                e["recipeItem"] = ti
                e["recipeSource"] = source_text(ti) or (S.FOREVER_RECIPE if ti >= 200000 else S.CLASSIC_RECIPE)
            for i in range(0, len(mats), 2):
                if mats[i] not in mats_needed:
                    mats_needed.append(mats[i])
        else:
            e["source"] = S.SOURCE.get(name) or source_text(iid) or "Not crafted; check the auction house."
            if iid not in mats_needed and db.tradeable(iid):
                pass
            e["mobs"] = best_mobs(db, iid)
        items[iid] = e

    # reagents, one level of sub-reagents for crafted ones
    mats = {}
    i = 0
    while i < len(mats_needed):
        mid = mats_needed[i]
        i += 1
        it = db.items.get(mid)
        if not it:
            continue
        name = it["name"]
        m = {"name": name, "quality": it["quality"]}
        if mid in vendors:
            m["vendor"] = (vendors[mid][0], vendor_names(mid))
        else:
            if name in nodes:
                sk, kind, zones = nodes[name]
                top = sorted(zones.items(), key=lambda kv: -kv[1])
                zl = [(db.zones.get(z), c) for z, c in top if db.zones.get(z)][:MAX_ZONES]
                if zl:
                    m["nodes"] = (sk, kind, zl)
            mobs = best_mobs(db, mid)
            if m.get("nodes"):   # gathered: only mobs that drop it often are worth listing
                mobs = [x for x in mobs if x[5] >= 5]
            if name in S.FISHING:
                mobs = []        # fish drop rates from mobs are quest or vendor artefacts
            if mobs:
                m["mobs"] = mobs
            if name in S.FISHING:
                m["fish"] = S.FISHING[name]
            if name in S.MADE_BY:
                m["made"] = S.MADE_BY[name]
            rec = recipe_info(mid)
            if rec and not m.get("nodes"):
                prof, skill, spell, sub = rec
                m["craft"] = (prof, skill, sub)
                for j in range(0, len(sub), 2):
                    if sub[j] not in mats_needed:
                        mats_needed.append(sub[j])
        mats[mid] = m

    # ------------------------------------------------------------ write
    L = ["-- Generated by tools/build_consumables.py from tools/consumable_specs.py. Do not edit by hand.",
         "-- Best-in-slot raid consumables for WoW Forever by class and spec (most benefit first), with",
         "-- recipes from the client tables and reagent sources from CMaNGOS classic-db and Wowhead.",
         "local _, ns = ...",
         "ns.consumables = {", "  specs = {"]
    for cls, rows in specs.items():
        L.append(f"    {cls} = {{")
        for spec, role_, entries in rows:
            es = ", ".join("{ %d, %s%s }" % (iid, q(g), ", true" if alt else "") for iid, g, alt in entries)
            L.append(f"      {{ spec = {q(spec)}, role = {q(role_)}, list = {{ {es} }} }},")
        L.append("    },")
    L.append("  },")
    L.append("  items = {")
    for iid, e in items.items():
        parts = [f"name = {q(e['name'])}", f"quality = {e['quality']}", f"effect = {q(e['effect'])}"]
        if "prof" in e:
            parts += [f"prof = {q(e['prof'])}", f"skill = {e['skill']}", f"spell = {e['spell']}",
                      "mats = { " + ", ".join(str(x) for x in e["mats"]) + " }"]
            if "recipeItem" in e:
                parts += [f"recipeItem = {e['recipeItem']}", f"recipeSource = {q(e['recipeSource'])}"]
        else:
            parts.append(f"source = {q(e['source'])}")
            if e.get("mobs"):
                parts.append("mobs = { " + ", ".join("{ %d, %s, %s, %d, %d, %.1f }" % (a, q(b), q(c), d, f, g)
                                                    for a, b, c, d, f, g in e["mobs"]) + " }")
        L.append(f"    [{iid}] = {{ " + ", ".join(parts) + " },")
    L.append("  },")
    L.append("  mats = {")
    for mid, m in mats.items():
        parts = [f"name = {q(m['name'])}", f"quality = {m['quality']}"]
        if "vendor" in m:
            price, names = m["vendor"]
            parts.append(f"vendor = {{ price = {price}" + "".join(", " + q(n) for n in names) + " }")
        if "nodes" in m:
            sk, kind, zl = m["nodes"]
            parts.append(f"nodes = {{ skill = {sk}, kind = {q(kind)}" + "".join(f", {q(z)}, {c}" for z, c in zl) + " }")
        if "mobs" in m:
            parts.append("mobs = { " + ", ".join("{ %d, %s, %s, %d, %d, %.1f }" % (a, q(b), q(c), d, f, g)
                                                for a, b, c, d, f, g in m["mobs"]) + " }")
        if "fish" in m:
            parts.append(f"fish = {q(m['fish'])}")
        if "made" in m:
            parts.append(f"made = {q(m['made'])}")
        if "craft" in m:
            prof, skill, sub = m["craft"]
            parts.append(f"craft = {{ prof = {q(prof)}, skill = {skill}, " + ", ".join(str(x) for x in sub) + " }")
        L.append(f"    [{mid}] = {{ " + ", ".join(parts) + " },")
    L.append("  },")
    L.append("}")
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")
    missing = sorted(set(S.HOTFIX) - set(hotfixed))
    print(f"hotfix applied to {len(set(hotfixed))} recipes; not in the build: {', '.join(missing) or 'none'}")
    print(f"wrote {OUT}: {sum(len(v) for v in specs.values())} specs, {len(items)} consumables, {len(mats)} materials")
    for mid, m in mats.items():
        if not any(k in m for k in ("vendor", "nodes", "mobs", "fish", "made", "craft")):
            print("  no source:", m["name"])


if __name__ == "__main__":
    main()
