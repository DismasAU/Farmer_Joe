# Farmer Joe

**A gold farming companion for WoW Classic Era / WoW Forever.** Farmer Joe shows the best gold farms for your level and prices them from your own Auctionator scans. It lists the best raid consumables for your class and where to farm their materials, prices Craftsman's Writs, and tracks your farming sessions, including ones you save as your own farms.

The window has four tabs: **Gold Farms**, **Consumables**, **Writs** and **My Farms**. A **Start farming here** button beside them starts a session anywhere.

> **Status: beta.** Farmer Joe has only been tested against a mocked game client, so expect rough edges in game. Bug reports are welcome under [Issues](../../issues).

---

## Features

### Farm guide by level bracket
- Covers levels 1 to 60 in 5-level brackets and opens on your own bracket.
- Each farm shows gold per hour, difficulty (1 to 5), the zone and the mob levels.
- Farms are ranked by gold per hour weighed against difficulty.
- **Filters:** *Only farms I can do* checks your professions and class. *Hide thin/crashing* hides farms whose market is weak.
- **Detail panel for each farm:**
  - Numbered how-to steps.
  - Required and bonus professions, shown green if you have them and red if you don't.
  - The full loot table with drop chances, amounts per hour and item tooltips. Shift-click an item to link it in chat.
  - Fishing farms also list their containers and pools.

### Live prices from Auctionator *(optional)*
- With [Auctionator](https://www.curseforge.com/wow/addons/auctionator) installed, gold per hour is worked out from **your** latest scans, so it matches your server and faction.
- **THIN** warns when the main item had few listings in your last scan. **CRASHING** warns when its price fell 40% or more over about a week.
- When the auction house is open, a scan button prices a farm's items, or a whole bracket, in one go.
- Without Auctionator, farms show their bundled gold-per-hour estimates instead.

### Live farm finder
- Farmer Joe checks every tradeable mob drop against your Auctionator prices. The most profitable mobs in each bracket are added to the list, tagged **LIVE**.
- Farms whose items are selling 50% or more above their 14-day average are tagged **HOT**.
- The list changes as prices move, so you can spot a spike before everyone else does.

### World map pins
- One click opens the world map on the farm's zone. It drops a pin on the main spot, adds dots at the other spawn points and sets a waypoint.
- Right-click a pin to clear the pins. The Farmer Joe window comes back when you close the map.

### Consumables
- The best raid consumables for every class and spec (for example Arms / Fury and Protection for warriors), most benefit first: flask, elixirs, weapon oil or stone, food, then potions and runes.
- The list is built for WoW Forever: it uses the client's own recipes and its new items (Elixir of the Grizzly, Elixir of the Phalanx, Greater Cleric's Elixir, Distilled Firewater and so on), with stat values checked against the client's spell tables. Reagent counts include the 11 December 2026 hotfix that cut the herbs needed for 26 Alchemy recipes.
- **Your professions are flagged.** Each row says *You can make* when you have the profession at a high enough skill, shows your skill against the one needed when you're short, or names the profession you'd need.
- **Detail panel:** the effect, auction price against materials cost and profit after the house cut, where the recipe comes from, the materials table, and **where to get each material**:
  - Farmer Joe farms that drop it (click one to open it in Gold Farms).
  - Herb or ore nodes by zone, with the skill needed.
  - The best mobs to farm it from, with level, zone and drop chance.
  - Vendors, fishing, and materials that are themselves crafted (for example Stonescale Oil).
- At the auction house, **Scan these prices** searches the whole list and its materials.

### My Farms: your own farming spots
- **Start farming here** (top right of the window, the My Farms tab, or `/fj start`) starts a session that isn't tied to a listed farm, so you can test any spot.
- When you stop, choose **Save as farm** in the session tracker and give it a name and description. Farmer Joe remembers where you were standing (zone, subzone and map position).
- Each later session started on a saved farm adds a run. Its gold per hour, best run, time farmed and loot per hour build up over time.
- Show a saved farm on the world map, rename or edit its description, or delete it.

### Farming session tracker
- Start a session from any farm, from one of your saved farms, or a free session anywhere. It then records every item you loot and every coin you pick up.
- **Live stats:**
  - Time farmed.
  - Total value.
  - Gold per hour, compared with the farm's estimate.
  - A breakdown into coin, vendor value and auction value.
- **Sell advice for each item:**
  - **Auction** when the auction price minus a 20% house cut still beats the vendor price.
  - **Vendor** otherwise. Soulbound items always get Vendor.
  - **Keep** for quest items and items with no price.
- Grey items count as vendor trash unless they auction for 5g or more.
- Hover an item to see its vendor price, its auction price, the price after the cut, and why it got its badge.
- Pause and resume whenever you like. Sessions survive `/reload` and logging out, and time spent offline doesn't count.
- Stopping a session prints a summary to chat. A free session can then be saved as one of your farms.

### Craftsman's Writs
- Prices all 150 Craftsman's Writs (45 Journeyman, 60 Expert, 45 Artisan) from your Auctionator scans and puts the cheapest to fill on top.
- **Cost to fill** = the item the writ asks for at the auction house, plus the writ's own auction price if you don't have the writ. Anything already in your bags or bank counts as free.
- **Craft when cheaper** uses the materials' cost instead, when crafting the item costs less than buying it.
- Sort by total cost, or by cost per 100 reputation (about 75 / 125 / 200 rep for Journeyman / Expert / Artisan).
- Filter by tier, show only the writs you have, and hide the ones already handed in today (each writ is a daily).
- At the auction house, **Scan writs** searches every writ shown and its item. Clicking a row searches just that one.
- Open it with the **Writs** tab, `/fj writs`, or shift-click the minimap button.

---

## Install

1. Download the latest `FarmerJoe-x.y.z.zip` from [Releases](../../releases).
2. Extract it into your game's AddOns folder so you get:
   ```
   World of Warcraft/_classic_era_/Interface/AddOns/Farmer Joe/Farmer Joe.toc
   ```
   Use your client's folder in place of `_classic_era_` if it's different.
3. **Restart the game fully.** `/reload` doesn't pick up new texture files.
4. *(Optional)* Install Auctionator and run a full scan at the auction house to get live prices.

Supported client: Classic Era, `## Interface: 16001`.

---

## Usage

| Action | How |
|---|---|
| Open / close the guide | `/fj`, or left-click the minimap button |
| Session tracker | `/fj session`, or right-click the minimap button |
| Start a free session | `/fj start`, or **Start farming here** in the window |
| Best consumables for your class | `/fj consumables`, or the **Consumables** tab |
| Your saved farms | `/fj myfarms`, or the **My Farms** tab |
| Craftsman's Writs | `/fj writs`, the **Writs** tab, or shift-click the minimap button |
| Pause / resume a session | `/fj pause` |
| Stop a session | `/fj stop` |
| Scan your bracket's items (at the AH) | `/fj scan` |
| Show / hide live finds | `/fj live` |
| Clear map pins | `/fj clearpins` |
| Show / hide the minimap button | `/fj minimap` |
| Recentre the window | `/fj reset` |
| Switch between the flat and classic looks | `/fj theme`, then `/reload` |
| Data and Auctionator status | `/fj info` |
| Client build and TOC version | `/fj build` |
| All commands | `/fj help` |

Drag either window by its title bar. The minimap button can be dragged around the minimap.

### Tuning the sell advice
The thresholds are at the top of `Session.lua`:
```lua
ns.AH_CUT = 0.20       -- share of the auction price lost to the house
ns.GREY_AH_MIN = 50000 -- copper (5g): greys below this auction price are always vendored
```

---

## How the numbers work

- **Gold per hour** is the sum of each item's price × its expected amount per hour, plus fixed extras such as fishing containers. Items that need a profession you don't have (for example, Skinning) are left out.
- **Difficulty** is an editorial 1 to 5 rating: Easy, Steady, Tricky, Hard, Brutal.
- **Top 10 per level range**: each level range lists only its 10 best farms, ranked by gold per hour ÷ difficulty from your scans (or the bundled research figures when you have none). The footer says how many more are ranked below; the Scan button prices all of them, so a farm can climb into the top 10.
- **Drop chances** come from the full CMaNGOS classic-db loot tables, with Wowhead's rates used instead where it has them. Chances that had to be estimated are marked in game.
- **What each farm lists**: the headline items, plus anything else its mobs drop at least 1 in 100 kills that you can sell: cloth, elemental mats and essences, meat, hides, potions, and recipes (from 1 in 200 kills). Quest items, gear and things vendors sell are left out.
- **Kills per hour** comes from how many spawn points the mobs have (counted from QuestieDB): about 5 kills an hour per spawn point, up to 100 for big spawn areas, so a small camp of 8 spawns gets 40. Elites are capped at 50. Group runs, AoE farms and Devilsaurs keep hand-set rates. Your results will vary, which is what the session tracker is for.
- **Random world-drop greens** share one roll per kill (about 2 in 100 kills give a green), so they're counted as a single "Random green" line priced at the median auction price of greens for that level, never as dozens of separate items. Wowhead's per-mob rates for them come from small samples and add up to far more than one green per kill.
- **Session gold per hour** = (coin + what your loot sells for) ÷ time farmed. Each item is valued at its vendor price or its auction price after the cut, whichever its badge says.

---

## Repository layout

```
Farmer Joe.toc      addon manifest
Core.lua            player state, filters, formatting, slash commands
Data.lua            farm list by bracket (generated)
Loot.lua            per-farm loot tables (generated)
DropIndex.lua       mob drop index for the live farm finder (generated)
Consumables.lua     best-in-slot consumables per class and spec, recipes and material sources (generated)
Prices.lua          Auctionator pricing, thin/crashing/HOT flags, ranking
Dynamic.lua         live farm finder
MapPins.lua         world map pins and waypoints
Session.lua         farming session tracking and sell advice
UI.lua              main window, its tabs and the Gold Farms page
SessionUI.lua       session tracker window
ConsumablesUI.lua   Consumables page
Writs.lua           every Craftsman's Writ, its item, tier and recipe (generated)
WritsUI.lua         Craftsman's Writs pricing and the Writs page
MyFarms.lua         saved farms, the Save as farm dialog and the My Farms page
Minimap.lua         minimap button
Media/              textures (generated by tools/make_textures.py)
tools/              Python scripts that build the data and texture files
```

### Rebuilding the data (developers)
The generated Lua files are built with the Python scripts in `tools/`. Python 3 and Pillow are needed (Pillow only for the textures). The data scripts read item, NPC and drop data from other installed addons' databases (ForeverPath, ForeverPath_ClassicDB and QuestieDB). `tools/classicdb.py` lists the paths it expects.

```bash
python tools/build_data.py      # Data.lua (farms.json research file, plus farms only in tools/farms_seed.json)
python tools/cmangos.py --fetch # full CMaNGOS loot tables into tools/.cmangos (run once, before the scripts below)
python tools/build_loot.py      # Loot.lua (farm loot specs live in tools/farm_specs.py)
python tools/build_drops.py     # DropIndex.lua (kill rates from QuestieDB spawn points; tools/kills.py has the rules)
python tools/build_writs.py     # Writs.lua (checks every writ against Wowhead; --scan looks for new ones)
python tools/build_consumables.py # Consumables.lua (lists and effects live in tools/consumable_specs.py)
python tools/make_textures.py   # Media/*.tga
```

---

## Credits

- Drop data: CMaNGOS classic-db and Wowhead (via QuestieDB).
- Craftsman's Writs: writ, quest and item IDs from the WoW: Forever client (as extracted by SKTools), checked against Wowhead; recipes from ForeverPath's client extract.
- Consumables: role stacks from the WoW Forever raid consumables guides by ConquestCapped, Skycoach, Warcraft Tavern and RankedBoost; reagent counts corrected for Blizzard's 11 December 2026 Alchemy hotfix; stat values from EllesmereUI's buff reminder tables (checked against the WoW Forever client); recipes from ForeverPath's client extract; herb and ore nodes and vendors from ForeverPath_ClassicDB.
- Live pricing: [Auctionator](https://www.curseforge.com/wow/addons/auctionator)'s public API.
- Design: the "Coffee" palette and window design from the `WoW Forever Addon UI Mockups` handoff in this repository.

---

## License

Farmer Joe is free software, licensed under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it. If you distribute a modified version, it must also be released under GPL-3.0 with its source code available.

The bundled drop data is derived from CMaNGOS classic-db (GPL-3.0) and from Wowhead drop rates collected by QuestieDB.
