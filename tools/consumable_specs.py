"""Best-in-slot raid consumables for WoW Forever, by class and spec, most benefit first.

Read by build_consumables.py, which looks up each item's recipe, reagents and where to farm them.

Sources for the lists and effects (checked 13 December 2026):
  - ConquestCapped, "WoW Forever Raid Consumables Guide" (updated 9 Dec 2026): role stacks, stat
    values, stacking rules
  - Skycoach, "WoW Forever Raid Consumables Guide" (updated 11 Dec 2026): role stacks, potion values
  - Warcraft Tavern, "Balance Druid Enchants & Consumables" (WoW Forever)
  - RankedBoost, "Best WoW Forever Consumables" (updated 10 Dec 2026)
  - EllesmereUI Aura Buff Reminders: per-item stat values checked against the WoW Forever client
  - the WoW Forever client recipe tables (ForeverPath RecipeCatalogue), corrected by HOTFIX below
  (Wowhead and Icy Veins refuse automated reads, so they couldn't be checked.)

Stacking (WoW Forever): one flask (it lasts through death); one elixir per stat (a second elixir
for the same stat adds nothing, and Grizzly's and Mongoose's crit don't add up); one Well Fed food
buff; one oil or stone per weapon; combat potions share a 2 minute cooldown, runes share their own.
Since the 11 December 2026 hotfix, stat elixirs that lasted 30 minutes last 1 hour.

Each entry: (item name, group). `group` names the stat it fills, so the UI can say which items
replace each other. Names starting with "?" are an alternative to the line above.
"""

# Reagent counts changed by the WoW Forever hotfix of 11 December 2026 (Blizzard's hotfix notes,
# confirmed by Warcraft Tavern; 26 Alchemy recipes, 5 moved from Imbued Vial to Crystal Vial).
# The client recipe tables the addon is built from predate it.  recipe -> { reagent: new count }
HOTFIX_DATE = "11 December 2026"
HOTFIX = {
    "Flask of the Titans": {"Gromsblood": 20, "Stonescale Oil": 6},
    "Flask of Distilled Wisdom": {"Dreamfoil": 20, "Icecap": 6},
    "Flask of Supreme Power": {"Dreamfoil": 20, "Mountain Silversage": 6},
    "Flask of Chromatic Resistance": {"Icecap": 20, "Mountain Silversage": 6},
    "Greater Mageblood Elixir": {"Blindweed": 2, "Arthas' Tears": 1},
    "Elixir of the Phalanx": {"Sungrass": 2},
    "Elixir of Ferocity": {"Gromsblood": 2},
    "Elixir of Cunning": {"Gromsblood": 1},
    "Elixir of the Grizzly": {"Gromsblood": 2},
    "Elixir of the Whale": {"Dreamfoil": 2},
    "Elixir of Sages": {"Dreamfoil": 3, "Imbued Vial": ("Crystal Vial", 1)},
    "Elixir of the Owl": {"Dreamfoil": 3, "Imbued Vial": ("Crystal Vial", 1)},
    "Elixir of Shadow Power": {"Ghost Mushroom": 2},
    "Greater Arcane Elixir": {"Dreamfoil": 2},
    "Elixir of Nature Power": {"Golden Sansam": 3, "Sungrass": 1},
    "Elixir of Wicked Regeneration": {"Dreamfoil": 1},
    "Elixir of Greater Spirit": {"Arthas' Tears": 2},
    "Greater Cleric's Elixir": {"Arthas' Tears": 2},
    "Elixir of Greater Fortitude": {"Sungrass": 3},
    "Distilled Firewater": {"Gromsblood": 1},
    "Major Mana Potion": {"Dreamfoil": 2, "Icecap": 1},
    "Superior Mana Potion": {"Sungrass": 1, "Blindweed": 1},
    "Mighty Rage Potion": {"Gromsblood": 2},
    "Major Mender's Potion": {"Dreamfoil": 2, "Imbued Vial": ("Crystal Vial", 1)},
    "Major Frenzy Potion": {"Plaguebloom": 2, "Imbued Vial": ("Crystal Vial", 1)},
    "Major Spellblasting Potion": {"Imbued Vial": ("Crystal Vial", 1)},
}

# effects, by item name
EFFECT = {
    "Flask of the Titans": "+1,200 health. Lasts 2 hours and through death.",
    "Flask of Supreme Power": "+150 spell damage. Lasts 2 hours and through death.",
    "Flask of Distilled Wisdom": "+2,000 mana. Lasts 2 hours and through death.",
    "Elixir of the Grizzly": "+25 Strength and +2% critical strike. 1 hour.",
    "Elixir of the Mongoose": "+25 Agility and +2% critical strike. 1 hour. Its crit doesn't add to Grizzly's.",
    "Elixir of Cunning": "+25 Agility and +25 Intellect. 1 hour. Takes the Agility slot, so it replaces Mongoose.",
    "Elixir of Ferocity": "+18 Strength and +18 Agility. Weaker than Grizzly plus Mongoose.",
    "Elixir of Brute Force": "+18 Strength and +18 Stamina. 1 hour.",
    "Elixir of the Phalanx": "+400 health and +500 armor. 1 hour.",
    "Elixir of Greater Fortitude": "+400 health. Use it when you have no Phalanx.",
    "Elixir of Greater Defense": "+450 armor. Use it when you have no Phalanx.",
    "Major Troll's Blood Elixir": "Regenerate 20 health every 5 seconds. 1 hour.",
    "Distilled Firewater": "+35 melee attack power for 30 minutes. The same buff as Winterfall Firewater.",
    "Greater Arcane Elixir": "+35 spell damage. 1 hour.",
    "Elixir of Shadow Power": "+40 Shadow spell damage. 1 hour.",
    "Elixir of Frost Power": "+15 Frost spell damage.",
    "Elixir of Nature Power": "+40 Nature spell damage. 1 hour.",
    "Elixir of Holy Power": "+40 Holy spell damage. 1 hour.",
    "Elixir of the Owl": "+25 Intellect and +2% critical strike. 1 hour.",
    "Elixir of Sages": "+25 Spirit and +2% critical strike. 1 hour.",
    "Greater Cleric's Elixir": "+40 healing. 1 hour.",
    "Greater Mageblood Elixir": "Restores 20 mana every 5 seconds. 1 hour.",
    "Wizard Oil": "+24 spell damage and healing on your weapon for 30 minutes.",
    "Brilliant Wizard Oil": "+36 spell damage and +1% spell crit on your weapon. Better than Wizard Oil if you can get it.",
    "Lesser Mana Oil": "10 mana every 5 seconds and +20 healing on your weapon for 30 minutes.",
    "Brilliant Mana Oil": "+30 healing and 15 mana every 5 seconds. Better than Lesser Mana Oil if you can get it.",
    "Elemental Sharpening Stone": "+2% critical strike on a weapon for 30 minutes.",
    "Dense Sharpening Stone": "+8 damage on a sword, axe or dagger for 30 minutes.",
    "Dense Weightstone": "+8 damage on a mace or staff for 30 minutes.",
    "Instant Poison VI": "Coats a weapon with the strongest instant poison: extra Nature damage on hits.",
    "Steaming Stag Steak": "Well Fed: +20 Strength.",
    "Smoked Desert Dumplings": "Well Fed: +20 Strength.",
    "Swiftstrike Steak": "Well Fed: +20 Agility.",
    "Grilled Squid": "Well Fed: Agility (critical strike).",
    "Lobster Stew": "Well Fed: +28 spell damage.",
    "Baked Salmon": "Well Fed: spell damage.",
    "Sage's Tea": "Well Fed: +44 healing.",
    "Savory Turtle Stew": "Well Fed: +20 Stamina.",
    "Dirge's Kickin' Chimaerok Chops": "Well Fed: +25 Stamina.",
    "Mighty Rage Potion": "Instant rage and a short Strength boost. Shares the potion cooldown.",
    "Major Frenzy Potion": "+80 attack power for 30 seconds. Shares the potion cooldown.",
    "Major Spellblasting Potion": "+47 spell damage for 30 seconds. Shares the potion cooldown.",
    "Major Mender's Potion": "+88 healing for 30 seconds. Shares the potion cooldown.",
    "Major Mana Potion": "The biggest mana potion. Shares the potion cooldown.",
    "Major Healing Potion": "The biggest healing potion (made with First Aid in WoW Forever). Shares the potion cooldown.",
    "Greater Stoneshield Potion": "+2,000 armor for 2 minutes. Shares the potion cooldown.",
    "Greater Fire Protection Potion": "Absorbs 1,950-3,250 Fire damage. The best potion for Onyxia.",
    "Free Action Potion": "Immune to stuns and movement slows for 30 seconds.",
    "Demonic Rune": "Trades health for mana. Uses the rune cooldown, not the potion one.",
    "Dark Rune": "Trades health for mana. Uses the rune cooldown, not the potion one.",
}

# Where an item comes from when it isn't crafted (shown instead of a recipe).
SOURCE = {
    "Dark Rune": "Drops from undead in Scholomance and Stratholme; tradeable, so check the auction house.",
}

# Where a recipe comes from when no vendor or mob in the data has it.
CLASSIC_RECIPE = "Drops in dungeons or comes from a reputation vendor; check the auction house."
FOREVER_RECIPE = ("A WoW Forever recipe. Many come from Merchant's Favor: Nina Surefire (Alliance) "
                  "or Apothecary Durelle (Horde). Check the auction house too.")

# role building blocks (priority order)
STR_MELEE = [
    ("Flask of the Titans", "flask"),
    ("Elixir of the Grizzly", "strength"),
    ("Elixir of the Mongoose", "agility"),
    ("Distilled Firewater", "attack power"),
    ("Elemental Sharpening Stone", "weapon"),
    ("Steaming Stag Steak", "food"),
    ("?Smoked Desert Dumplings", "food"),
    ("Major Frenzy Potion", "potion"),
    ("Major Healing Potion", "potion"),
    ("Free Action Potion", "potion"),
]
AGI_MELEE = [
    ("Flask of the Titans", "flask"),
    ("Elixir of the Mongoose", "agility"),
    ("Elixir of the Grizzly", "strength"),
    ("Distilled Firewater", "attack power"),
    ("Elemental Sharpening Stone", "weapon"),
    ("Swiftstrike Steak", "food"),
    ("?Grilled Squid", "food"),
    ("Major Frenzy Potion", "potion"),
    ("Major Healing Potion", "potion"),
    ("Free Action Potion", "potion"),
]
HUNTER = [
    ("Flask of the Titans", "flask"),
    ("Elixir of the Mongoose", "agility"),
    ("?Elixir of Cunning", "agility"),
    ("Swiftstrike Steak", "food"),
    ("?Grilled Squid", "food"),
    ("Major Frenzy Potion", "potion"),
    ("Major Mana Potion", "potion"),
    ("Free Action Potion", "potion"),
]
CASTER = [
    ("Flask of Supreme Power", "flask"),
    ("Greater Arcane Elixir", "spell damage"),
    ("SCHOOL", "school damage"),
    ("Elixir of the Owl", "intellect"),
    ("Wizard Oil", "weapon"),
    ("?Brilliant Wizard Oil", "weapon"),
    ("Lobster Stew", "food"),
    ("?Baked Salmon", "food"),
    ("Major Spellblasting Potion", "potion"),
    ("Major Mana Potion", "potion"),
    ("Demonic Rune", "rune"),
    ("?Dark Rune", "rune"),
    ("Greater Mageblood Elixir", "mana regen"),
]
HEALER = [
    ("Flask of Distilled Wisdom", "flask"),
    ("Greater Cleric's Elixir", "healing"),
    ("Greater Mageblood Elixir", "mana regen"),
    ("Elixir of the Owl", "intellect"),
    ("Sage's Tea", "food"),
    ("Lesser Mana Oil", "weapon"),
    ("?Brilliant Mana Oil", "weapon"),
    ("Major Mana Potion", "potion"),
    ("Major Mender's Potion", "potion"),
    ("Dark Rune", "rune"),
    ("?Demonic Rune", "rune"),
    ("Elixir of Sages", "spirit"),
]
TANK = [
    ("Flask of the Titans", "flask"),
    ("Elixir of the Phalanx", "armor"),
    ("?Elixir of Greater Defense", "armor"),
    ("Greater Stoneshield Potion", "potion"),
    ("Savory Turtle Stew", "food"),
    ("?Dirge's Kickin' Chimaerok Chops", "food"),
    ("Elixir of the Grizzly", "strength"),
    ("?Elixir of Brute Force", "strength"),
    ("Elixir of the Mongoose", "agility"),
    ("Major Troll's Blood Elixir", "health regen"),
    ("Dense Sharpening Stone", "weapon"),
    ("?Dense Weightstone", "weapon"),
    ("Greater Fire Protection Potion", "potion"),
    ("Major Healing Potion", "potion"),
    ("Free Action Potion", "potion"),
]


def role(base, school=None, drop=(), add=(), mana=False):
    out = []
    for name, group in base:
        if name == "SCHOOL":
            if school:
                out.append((school, group))
            continue
        if name.lstrip("?") in drop:
            continue
        out.append((name, group))
    for pos, name, group in add:
        out.insert(pos, (name, group))
    if mana and not any(n == "Major Mana Potion" for n, _ in out):
        out.append(("Major Mana Potion", "potion"))
    return out


# class token -> [ (spec label, role label, list) ]
CLASSES = {
    "WARRIOR": [
        ("Arms / Fury", "Melee damage", role(STR_MELEE, add=[(7, "Mighty Rage Potion", "potion")])),
        ("Protection", "Tank", role(TANK, add=[(10, "Mighty Rage Potion", "potion")])),
    ],
    "ROGUE": [
        ("All specs", "Melee damage", role(AGI_MELEE, add=[(5, "?Instant Poison VI", "weapon")])),
    ],
    "HUNTER": [
        ("All specs", "Ranged damage", HUNTER),
    ],
    "MAGE": [
        ("Fire / Arcane", "Spell damage", role(CASTER)),
        ("Frost", "Spell damage", role(CASTER, school="Elixir of Frost Power")),
    ],
    "WARLOCK": [
        ("All specs", "Spell damage", role(CASTER, school="Elixir of Shadow Power")),
    ],
    "PRIEST": [
        ("Holy / Discipline", "Healer", role(HEALER)),
        ("Shadow", "Spell damage", role(CASTER, school="Elixir of Shadow Power")),
    ],
    "DRUID": [
        ("Restoration", "Healer", role(HEALER)),
        ("Balance", "Spell damage", role(CASTER, school="Elixir of Nature Power")),
        ("Feral (cat)", "Melee damage", role(AGI_MELEE, drop={"Elemental Sharpening Stone"})),
        ("Feral (bear)", "Tank", role(TANK, drop={"Dense Sharpening Stone", "Dense Weightstone"})),
    ],
    "PALADIN": [
        ("Holy", "Healer", role(HEALER)),
        ("Protection", "Tank", role(TANK, mana=True, add=[(6, "Elixir of Holy Power", "holy damage")])),
        ("Retribution", "Melee damage", role(STR_MELEE, mana=True, add=[(4, "Elixir of Holy Power", "holy damage")])),
    ],
    "SHAMAN": [
        ("Restoration", "Healer", role(HEALER)),
        ("Elemental", "Spell damage", role(CASTER, school="Elixir of Nature Power")),
        ("Enhancement", "Melee damage", role(STR_MELEE, mana=True)),
    ],
}

# Raw materials that come from fishing (the loot tables don't cover fishing pools).
FISHING = {
    "Stonescale Eel": "Fishing: Stonescale Eel schools along the coasts of Azshara, Feralas and the Swamp of Sorrows (fishing skill 300+ helps).",
    "Darkclaw Lobster": "Fishing in high-level coastal waters such as Azshara and Feralas (fishing skill 300+ helps).",
    "Oily Blackmouth": "Fishing: Oily Blackmouth schools in coastal waters such as Westfall, Darkshore, the Wetlands and the Barrens coast.",
    "Raw Nightfin Snapper": "Fishing at night in high-level waters (Azshara, Feralas, Western and Eastern Plaguelands).",
    "Firefin Snapper": "Fishing: Firefin Snapper schools in coastal waters such as Westfall, the Wetlands, Darkshore and the Barrens coast.",
}

# Raw materials made by another profession rather than gathered.
MADE_BY = {
    "Large Brilliant Shard": "From disenchanting level 56-65 rare (blue) items, or bought at the auction house.",
    "Illusion Dust": "From disenchanting level 46-60 green items, or bought at the auction house.",
    "Dream Dust": "From disenchanting level 36-45 green items, or bought at the auction house.",
}
