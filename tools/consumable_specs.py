"""Best-in-slot raid consumables for WoW Forever, by class and spec, most benefit first.

Read by build_consumables.py, which looks up each item's recipe, reagents and where to farm them.

Sources for the lists and effects (checked December 2026):
  - RankedBoost, "Best WoW Forever Consumables" (role raid stacks, flask/elixir rules)
  - EllesmereUI Aura Buff Reminders: per-item stat values checked against the WoW Forever
    1.60.1 client's item and spell effect tables (Elixir of the Grizzly +25 Str +2% crit, ...)
  - the WoW Forever client recipe tables (ForeverPath RecipeCatalogue) for what exists and who makes it

Stacking (WoW Forever): one flask (it lasts through death); any number of elixirs, but only the
strongest of two that give the same stat counts; one Well Fed food buff; one oil or stone per weapon;
combat potions share a 2 minute cooldown, runes share their own.

Each entry: (item name, effect, group). `group` names the stat it fills, so the UI can say which
items replace each other. Entries whose name starts with "?" are the "alternative" to the line
above (same group, shown indented).
"""

# effects, by item name
EFFECT = {
    "Flask of the Titans": "+1,200 health. Lasts 2 hours and through death.",
    "Flask of Supreme Power": "+150 spell damage. Lasts 2 hours and through death.",
    "Flask of Distilled Wisdom": "+2,000 mana. Lasts 2 hours and through death.",
    "Elixir of the Grizzly": "+25 Strength and +2% critical strike.",
    "Elixir of the Mongoose": "+25 Agility and +2% critical strike.",
    "Elixir of Ferocity": "+18 Strength and +18 Agility. Weaker than Grizzly plus Mongoose.",
    "Elixir of Brute Force": "+18 Strength and +18 Stamina.",
    "Elixir of the Phalanx": "+400 health and +500 armor.",
    "Elixir of Greater Fortitude": "+400 health. Use it when you have no Phalanx.",
    "Elixir of Greater Defense": "+450 armor. Use it when you have no Phalanx.",
    "Major Troll's Blood Elixir": "Regenerate 20 health every 5 seconds.",
    "Distilled Firewater": "+35 attack power. The same buff as Winterfall Firewater.",
    "Greater Arcane Elixir": "+35 spell damage.",
    "Elixir of Shadow Power": "+40 Shadow spell damage.",
    "Elixir of Frost Power": "+15 Frost spell damage.",
    "Elixir of Nature Power": "+40 Nature spell damage.",
    "Elixir of the Owl": "+25 Intellect and +2% critical strike.",
    "Elixir of Sages": "+25 Spirit and +2% critical strike.",
    "Greater Cleric's Elixir": "+40 healing.",
    "Greater Mageblood Elixir": "Restores 20 mana every 5 seconds.",
    "Brilliant Wizard Oil": "+36 spell damage and +1% spell critical strike on your weapon for 30 minutes.",
    "Brilliant Mana Oil": "+30 healing and 15 mana every 5 seconds on your weapon for 30 minutes.",
    "Elemental Sharpening Stone": "+2% critical strike on a weapon for 30 minutes.",
    "Instant Poison VI": "Coats a weapon with the strongest instant poison: extra Nature damage on hits.",
    "Smoked Desert Dumplings": "Well Fed: +20 Strength.",
    "Swiftstrike Steak": "Well Fed: +20 Agility.",
    "Lobster Stew": "Well Fed: +28 spell damage.",
    "Sage's Tea": "Well Fed: +44 healing.",
    "Savory Turtle Stew": "Well Fed: +20 Stamina.",
    "Mighty Rage Potion": "Instant rage and a short Strength boost. Shares the potion cooldown.",
    "Major Frenzy Potion": "A burst of physical damage for melee and hunters. Shares the potion cooldown.",
    "Major Spellblasting Potion": "A burst of spell damage for casters. Shares the potion cooldown.",
    "Major Mender's Potion": "A burst of healing power for healers. Shares the potion cooldown.",
    "Major Mana Potion": "The biggest mana potion. Shares the potion cooldown.",
    "Major Healing Potion": "The biggest healing potion (made with First Aid in WoW Forever). Shares the potion cooldown.",
    "Greater Stoneshield Potion": "A large armor boost for 2 minutes. Shares the potion cooldown.",
    "Greater Fire Protection Potion": "Absorbs 1,950-3,250 Fire damage. For fire bosses.",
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
    ("Smoked Desert Dumplings", "food"),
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
    ("Major Frenzy Potion", "potion"),
    ("Major Healing Potion", "potion"),
    ("Free Action Potion", "potion"),
]
HUNTER = [
    ("Elixir of the Mongoose", "agility"),
    ("Flask of the Titans", "flask"),
    ("Swiftstrike Steak", "food"),
    ("Major Frenzy Potion", "potion"),
    ("Major Mana Potion", "potion"),
    ("Elixir of the Owl", "intellect"),
    ("Free Action Potion", "potion"),
]
CASTER = [
    ("Flask of Supreme Power", "flask"),
    ("Greater Arcane Elixir", "spell damage"),
    ("SCHOOL", "school damage"),
    ("Brilliant Wizard Oil", "weapon"),
    ("Elixir of the Owl", "intellect"),
    ("Lobster Stew", "food"),
    ("Major Spellblasting Potion", "potion"),
    ("Major Mana Potion", "potion"),
    ("Demonic Rune", "rune"),
    ("Greater Mageblood Elixir", "mana regen"),
]
HEALER = [
    ("Flask of Distilled Wisdom", "flask"),
    ("Greater Cleric's Elixir", "healing"),
    ("Greater Mageblood Elixir", "mana regen"),
    ("Brilliant Mana Oil", "weapon"),
    ("Elixir of the Owl", "intellect"),
    ("Sage's Tea", "food"),
    ("Major Mender's Potion", "potion"),
    ("Major Mana Potion", "potion"),
    ("Dark Rune", "rune"),
    ("Elixir of Sages", "spirit"),
]
TANK = [
    ("Flask of the Titans", "flask"),
    ("Elixir of the Phalanx", "armor"),
    ("?Elixir of Greater Defense", "armor"),
    ("Major Troll's Blood Elixir", "health regen"),
    ("Elixir of Brute Force", "strength"),
    ("Elixir of the Mongoose", "agility"),
    ("Savory Turtle Stew", "food"),
    ("Greater Stoneshield Potion", "potion"),
    ("Elemental Sharpening Stone", "weapon"),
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
        ("Arms / Fury", "Melee damage", role(STR_MELEE, add=[(6, "Mighty Rage Potion", "potion")])),
        ("Protection", "Tank", role(TANK, add=[(8, "Mighty Rage Potion", "potion")])),
    ],
    "ROGUE": [
        ("All specs", "Melee damage", role(AGI_MELEE, add=[(5, "Instant Poison VI", "weapon")])),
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
        ("Feral (bear)", "Tank", role(TANK, drop={"Elemental Sharpening Stone"})),
    ],
    "PALADIN": [
        ("Holy", "Healer", role(HEALER)),
        ("Protection", "Tank", role(TANK, mana=True)),
        ("Retribution", "Melee damage", role(STR_MELEE, mana=True)),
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
}

# Raw materials made by another profession rather than gathered.
MADE_BY = {
    "Large Brilliant Shard": "From disenchanting level 56-65 rare (blue) items, or bought at the auction house.",
}
