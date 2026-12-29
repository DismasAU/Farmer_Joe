-- Farmer Joe: best-in-slot raid consumables per class and spec (Consumables.lua), most benefit first,
-- with what each costs, whether your professions can make it, and where to farm the materials.
local addonName, ns = ...
-- Newer clients only have the C_Item version; older ones only the global.
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local K = ns.Kit
local C, FS, Solid = K.C, K.FS, K.Solid
local FRIZ, NARROW, DOT = K.FRIZ, K.NARROW, K.DOT
local L = K.Layout

local CLASSES = { "WARRIOR", "ROGUE", "HUNTER", "MAGE", "WARLOCK", "PRIEST", "DRUID", "PALADIN", "SHAMAN" }
local COL_COST_W = 74
local COL_FLAG_W = 92

local page
local state = { offset = 0, selected = nil, shown = nil }

local function Data() return ns.consumables or { specs = {}, items = {}, mats = {} } end
local function Sub() return ns.Flat() and K.GREY or C.bronze end
local function Gold(copper, size) return K.CoinIcons((copper or 0) / 10000, size or 12) end

---------------------------------------------------------------- settings
local function Opt()
  FarmerJoeDB.cons = FarmerJoeDB.cons or {}
  local o = FarmerJoeDB.cons
  if not o.class or not Data().specs[o.class] then o.class = ns.player.class or "WARRIOR" end
  if not Data().specs[o.class] then o.class = "WARRIOR" end
  o.spec = o.spec or {}
  return o
end

local function CurrentSpec()
  local o = Opt()
  local specs = Data().specs[o.class] or {}
  local i = o.spec[o.class] or 1
  if not specs[i] then i = 1 end
  return specs[i], i, specs
end

---------------------------------------------------------------- crafting / cost
-- { status = "can" | "low" | "none" | "drop", prof, skill, rank }
function ns.ConsumableCraft(id)
  local it = Data().items[id]
  if not it then return { status = "none" } end
  if not it.prof then return { status = "drop" } end
  local rank = ns.ProfRank(it.prof)
  local has = ns.HasProf(it.prof)
  local r = { prof = it.prof, skill = it.skill, rank = rank }
  if has and rank >= (it.skill or 0) then
    r.status = "can"
    if IsPlayerSpell and it.spell then
      local ok, known = pcall(IsPlayerSpell, it.spell)
      if ok then r.known = known and true or false end
    end
  elseif has then r.status = "low"
  else r.status = "none" end
  return r
end

-- Price of one unit of a material: your Auctionator price, else what a vendor charges.
local function MatPrice(id)
  local m = ns.ItemMarket(id)
  local mat = Data().mats[id]
  local vend = mat and mat.vendor and mat.vendor.price
  if vend and (not m.price or vend < m.price) then return vend, "vendor" end
  if m.price then return m.price, "ah" end
end

-- Cost to make one: sum of materials (complete = every material has a price).
function ns.ConsumableMatsCost(id)
  local it = Data().items[id]
  if not (it and it.mats) then return nil end
  local total, complete = 0, true
  for i = 1, #it.mats - 1, 2 do
    local p = MatPrice(it.mats[i])
    if p then total = total + p * it.mats[i + 1] else complete = false end
  end
  return total, complete
end

-- Every item ID worth scanning for a consumable: itself, its materials and their materials.
local function ScanIDs(ids)
  local out, seen = {}, {}
  local function Add(id)
    if seen[id] then return end
    seen[id] = true
    out[#out + 1] = id
    local mat = Data().mats[id]
    local c = mat and mat.craft
    if c then for i = 1, #c - 1, 2 do Add(c[i]) end end
  end
  for _, id in ipairs(ids) do
    Add(id)
    local it = Data().items[id]
    if it and it.mats then for i = 1, #it.mats - 1, 2 do Add(it.mats[i]) end end
  end
  return out
end

-- Farmer Joe farms (all brackets) whose loot includes an item, most per hour first.
local farmCache
local function FarmsWith(id)
  if not farmCache then
    farmCache = {}
    for _, f in ipairs(ns.data.farms) do
      for _, it in ipairs(f.loot and f.loot.items or {}) do
        local per = it.perHour or 0
        if per > 0 then
          farmCache[it.id] = farmCache[it.id] or {}
          table.insert(farmCache[it.id], { farm = f, perHour = per, prof = it.prof })
        end
      end
    end
    for _, list in pairs(farmCache) do table.sort(list, function(a, b) return a.perHour > b.perHour end) end
  end
  return farmCache[id] or {}
end

---------------------------------------------------------------- list
local function FlagText(id)
  local c = ns.ConsumableCraft(id)
  if c.status == "can" then
    return K.Col("live", "You can make"), c
  elseif c.status == "low" then
    return K.Col("clay", string.format("%s %d/%d", c.prof, c.rank, c.skill)), c
  elseif c.status == "drop" then
    return K.Col("bronze", "Not crafted"), c
  end
  return K.Col("bronze", string.format("%s %d", c.prof, c.skill)), c
end

local function UpdateList()
  local spec = CurrentSpec()
  local list = spec and spec.list or {}
  local p = page
  local n = #list
  p.bar:SetRange(n, p.numRows)
  state.offset = math.max(0, math.min(state.offset, math.max(0, n - p.numRows)))
  p.bar:SetValue(state.offset)
  local rank = 0
  local ranks = {}
  for i, e in ipairs(list) do
    if not e[3] then rank = rank + 1 end
    ranks[i] = rank
  end
  for i, row in ipairs(p.rows) do
    local idx = i + state.offset
    local e = list[idx]
    row.entry = e
    if e then
      local id, group, alt = e[1], e[2], e[3]
      local it = Data().items[id] or {}
      local q = K.QUALITY[it.quality or 1] or C.custard
      row.rank:SetText(alt and "" or tostring(ranks[idx]))
      row.rank:SetTextColor(unpack(ranks[idx] <= 3 and C.mustard or C.bronze))
      row.icon:SetTexture(K.ItemIcon(id) or K.QUESTION)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("LEFT", alt and 46 or 30, 0)
      row.name:SetText((alt and K.Col("bronze", "or ") or "") .. (it.name or ("item " .. id)))
      row.name:SetTextColor(q[1], q[2], q[3])
      row.sub:SetText(K.Capitalise(group) .. "  " .. DOT .. "  " .. (it.effect or ""))
      local flag, c = FlagText(id)
      row.flag:SetText(flag)
      row.can:SetShown(c.status == "can")
      local price = ns.ItemMarket(id).price
      local mats = ns.ConsumableMatsCost(id)
      local cost = price
      if c.status == "can" and mats and (not cost or mats < cost) then cost = mats end
      row.cost:SetText(cost and Gold(cost) or K.Col("bronze", "-"))
      row.zebra:SetShown(idx % 2 == 0)
      local sel = id == state.selected
      row.sel:SetShown(sel); row.selBar:SetShown(sel)
      row:Show()
    else
      row:Hide()
    end
  end
end

---------------------------------------------------------------- detail
local function LinkButton(doc)
  return doc:Acquire("link", function()
    local b = CreateFrame("Button", nil, doc.child)
    b.text = FS(b, NARROW, 12, C.mustard)
    b.text:SetAllPoints()
    b.text:SetWordWrap(false)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(C.mustard[1], C.mustard[2], C.mustard[3], 0.12)
    b:SetScript("OnClick", function(self) if self.farm then ns.ShowFarm(self.farm) end end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self.farm.name, 1, 1, 1)
      GameTooltip:AddLine("Levels " .. (self.farm.bracket or "?") .. ". Click to open it in Gold Farms.", 0.78, 0.78, 0.78, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end)
end

local function Line(doc, label, text, o)
  o = o or {}
  local y = doc.y + (o.top or 3)
  local _, h1 = doc:Text(label, { size = 11, color = Sub(), x = 10, w = 62, y = y + 1, wrap = false, advance = false })
  local _, h2 = doc:Text(text, { size = 12, x = 74, y = y, advance = false })
  doc.y = y + math.max(h1, h2)
end

local function MatSources(doc, id, depth)
  local mat = Data().mats[id]
  if not mat then return end
  local q = K.QUALITY[mat.quality or 1] or C.custard
  local y = doc.y + 10
  doc:Icon(K.ItemIcon(id), 0, y, 16)
  doc:ItemHit(id, 0, y, 200, 18)
  doc:Text(mat.name, { font = FRIZ, size = 12, color = q, x = 22, y = y + 2, wrap = false, advance = false })
  doc.y = y + 18

  -- curated farms that drop it
  local farms = FarmsWith(id)
  if #farms > 0 then
    local y0 = doc.y + 3
    doc:Text("Farms", { size = 11, color = Sub(), x = 10, w = 62, y = y0 + 1, wrap = false, advance = false })
    for i, fr in ipairs(farms) do
      if i > 3 then break end
      local b = LinkButton(doc)
      b.farm = fr.farm
      b.text:SetText(string.format("%s |cffAF9B46(%s)  %s/hr%s|r", fr.farm.name, fr.farm.bracket or "?", K.FormatQty(math.floor(fr.perHour * 10 + 0.5) / 10),
        fr.prof and (" with " .. K.Capitalise(fr.prof)) or ""))
      b:SetPoint("TOPLEFT", doc.child, "TOPLEFT", L.DOC_X + 74, -(y0 + (i - 1) * 16))
      b:SetSize(L.DOC_W - 74, 15)
    end
    doc.y = y0 + math.min(3, #farms) * 16
  end
  if mat.nodes then
    local n = mat.nodes
    local zones = {}
    for i = 1, #n, 2 do zones[#zones + 1] = n[i] end
    Line(doc, n.kind == "herb" and "Herbalism" or "Mining", string.format("%s (skill %d)", table.concat(zones, ", "), n.skill or 0))
  end
  if mat.vendor then
    local v = mat.vendor
    local who = {}
    for i = 1, #v do who[#who + 1] = v[i] end
    Line(doc, "Vendor", Gold(v.price or 0, 11) .. (#who > 0 and ("  " .. table.concat(who, ", ")) or ""))
  end
  if mat.mobs then
    local parts = {}
    for i, m in ipairs(mat.mobs) do
      if i > 3 then break end
      local lv = m[4] == m[5] and tostring(m[4]) or (m[4] .. "-" .. m[5])
      parts[#parts + 1] = string.format("%s (%s, %s) %s", m[2], lv, m[3], K.Col("custard", string.format("%.0f%%", m[6])))
    end
    Line(doc, "Mobs", table.concat(parts, "\n"))
  end
  if mat.fish then Line(doc, "Fishing", mat.fish) end
  if mat.made then Line(doc, "Made", mat.made) end
  if mat.craft then
    local c = mat.craft
    local parts = {}
    for i = 1, #c - 1, 2 do
      local sub = Data().mats[c[i]]
      parts[#parts + 1] = c[i + 1] .. " " .. (sub and sub.name or ("item " .. c[i]))
    end
    local you = ns.HasProf(c.prof) and ns.ProfRank(c.prof) >= (c.skill or 0)
    Line(doc, "Made by", string.format("%s %d from %s%s", c.prof, c.skill or 0, table.concat(parts, ", "),
      you and K.Col("live", "  (you can)") or ""))
    if (depth or 0) < 1 then
      for i = 1, #c - 1, 2 do
        local sub = Data().mats[c[i]]
        if sub and not sub.vendor then MatSources(doc, c[i], (depth or 0) + 1) end
      end
    end
  end
end

local function UpdateDetail(reset)
  local dp = page.detail
  local doc = dp.doc
  doc:Begin()
  page.scan:Hide()
  local id = state.selected
  local it = id and Data().items[id]
  if not it then dp:Finish(true); return end

  -- hero
  local y0 = doc.y
  local q = K.QUALITY[it.quality or 1] or C.custard
  doc:Icon(K.ItemIcon(id), 1, y0 + 1, 38, { edge = q })
  doc:ItemHit(id, 0, y0, 40, 40)
  local _, nh = doc:Text(it.name, { font = FRIZ, size = 14, color = q, x = 50, w = L.DOC_W - 50, y = y0, advance = false })
  local _, eh = doc:Text(it.effect or "", { size = 12, color = C.custard, x = 50, w = L.DOC_W - 50, y = y0 + nh + 3, advance = false })
  doc.y = y0 + math.max(40, nh + 3 + eh)

  -- can you make it?
  local c = ns.ConsumableCraft(id)
  if c.status == "can" then
    doc:Callout(string.format("Your %s (%d) is high enough to make this%s", c.prof, c.rank,
      c.known and ", and you know the recipe." or " once you have the recipe."), C.live, { top = 10 })
  elseif c.status == "low" then
    doc:Callout(string.format("You have %s at %d; this needs %d.", c.prof, c.rank, c.skill), C.clay, { top = 10 })
  elseif c.status == "none" then
    doc:Callout(string.format("Made with %s %d. You don't have %s, so buy it or ask a crafter.", c.prof, c.skill, c.prof), C.bronze, { top = 10 })
  end

  -- prices
  local price = ns.ItemMarket(id).price
  local mats, complete = ns.ConsumableMatsCost(id)
  doc:Tiles({
    { "Auction", price and Gold(price, 14) or nil, C.mustard },
    { "Materials", mats and mats > 0 and (Gold(mats, 14) .. (complete and "" or "+")) or nil },
    { "Profit", price and mats and complete and (price * (1 - ns.AH_CUT) - mats > 0
        and Gold(price * (1 - ns.AH_CUT) - mats, 14) or K.Col("red", "none")) or nil },
  }, 50, { top = 10 })
  doc:Text(not ns.HasAuctionator() and "Prices come from Auctionator, which isn't loaded."
    or "Prices from your Auctionator scans; materials use the vendor price when it's cheaper. Profit is after the auction house cut.",
    { size = 11, color = Sub(), top = 5 })
  if ns.CanScan() then
    local b = page.scan
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", dp.child, "TOPLEFT", L.DOC_X, -(doc.y + 8))
    b:Show()
    doc.y = doc.y + 8 + 22
  end

  if it.prof then
    doc:Heading("Recipe")
    Line(doc, "Profession", string.format("%s %d", it.prof, it.skill or 0), { top = 0 })
    if it.recipeItem then
      local name = GetItemInfo(it.recipeItem)
      Line(doc, "Learn from", (name or "a recipe") .. ": " .. (it.recipeSource or ""))
    else
      Line(doc, "Learn from", "A profession trainer.")
    end
    local rows = {}
    for i = 1, #it.mats - 1, 2 do
      local mid, n = it.mats[i], it.mats[i + 1]
      local mat = Data().mats[mid] or {}
      local p = MatPrice(mid)
      rows[#rows + 1] = { mat.name or ("item " .. mid), tostring(n), p and Gold(p * n, 11) or "-",
        icon = K.ItemIcon(mid), itemID = mid, nameColor = K.QUALITY[mat.quality or 1] }
    end
    doc:Table({ { "Materials" }, { "Qty", 30 }, { "Cost", 70 } }, rows, { top = 8 })

    doc:Heading("Where to get the materials")
    for i = 1, #it.mats - 1, 2 do MatSources(doc, it.mats[i], 0) end
  else
    doc:Heading("Where to get it")
    doc:Text(it.source or "Check the auction house.")
    if it.mobs then
      local parts = {}
      for _, m in ipairs(it.mobs) do
        local lv = m[4] == m[5] and tostring(m[4]) or (m[4] .. "-" .. m[5])
        parts[#parts + 1] = string.format("%s (%s, %s) %s", m[2], lv, m[3], K.Col("custard", string.format("%.0f%%", m[6])))
      end
      Line(doc, "Mobs", table.concat(parts, "\n"), { top = 6 })
    end
  end
  dp:Finish(reset or state.shown ~= id)
  state.shown = id
end

---------------------------------------------------------------- header
local function UpdateHeader()
  local o = Opt()
  local spec, si, specs = CurrentSpec()
  local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[o.class]
  local cname = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[o.class]) or K.Capitalise(o.class:lower())
  page.classLabel:SetText(cname)
  if cc then page.classLabel:SetTextColor(cc.r, cc.g, cc.b) else page.classLabel:SetTextColor(C.mustard[1], C.mustard[2], C.mustard[3]) end
  page.mine:SetShown(o.class ~= ns.player.class and ns.player.class ~= nil)
  for i, b in ipairs(page.specTabs) do
    local s = specs[i]
    if s then
      b.text:SetText(s.spec)
      b:SetWidth(math.ceil(b.text:GetStringWidth()) + 16)
      local on = i == si
      local c = on and C.mustard or Sub()
      b.color = c
      b.text:SetTextColor(c[1], c[2], c[3])
      b.under:SetShown(on)
      b.tip = s.role
      b:Show()
    else
      b:Hide()
    end
  end
end

local function UpdateFooter()
  local spec = CurrentSpec()
  local can, total = 0, 0
  for _, e in ipairs(spec and spec.list or {}) do
    if not e[3] then
      total = total + 1
      if ns.ConsumableCraft(e[1]).status == "can" then can = can + 1 end
    end
  end
  local profs = {}
  for name in pairs(ns.player.profs or {}) do
    for _, p in ipairs({ "alchemy", "cooking", "enchanting", "blacksmithing", "first aid", "poisons", "engineering" }) do
      if name == p then profs[#profs + 1] = K.Capitalise(p) .. " " .. ns.ProfRank(p) end
    end
  end
  table.sort(profs)
  page.foot.text:SetText(string.format("%s: %s  %s  you can make %d of these %d",
    spec and spec.role or "?", #profs > 0 and table.concat(profs, ", ") or "no crafting professions", DOT, can, total))
end

local function Update(reset)
  if not page or not page:IsVisible() then return end
  local spec = CurrentSpec()
  local found = false
  for _, e in ipairs(spec and spec.list or {}) do if e[1] == state.selected then found = true end end
  if not found then state.selected = spec and spec.list[1] and spec.list[1][1]; reset = true end
  UpdateHeader()
  UpdateList()
  UpdateDetail(reset)
  UpdateFooter()
end

local function SetClass(cls)
  Opt().class = cls
  state.offset = 0
  state.selected = nil
  Update(true)
end

---------------------------------------------------------------- build
local function BuildRow(list, i)
  local row = CreateFrame("Button", nil, list)
  row:SetHeight(L.ROW_H)
  row:SetPoint("TOPLEFT", 1, -(1 + (i - 1) * L.ROW_H))
  row:SetPoint("RIGHT", list, "RIGHT", -(1 + L.BAR_ROOM), 0)
  row.zebra = Solid(row, "BACKGROUND", 1, C.custard, 0.035)
  row.zebra:SetAllPoints()
  row.can = Solid(row, "BACKGROUND", 2, C.live, 0.07)
  row.can:SetAllPoints()
  row.sel = Solid(row, "BACKGROUND", 3, C.mustard, 0.12)
  row.sel:SetAllPoints()
  row.selBar = Solid(row, "BORDER", 0, C.mustard, 1)
  row.selBar:SetPoint("TOPLEFT"); row.selBar:SetPoint("BOTTOMLEFT"); row.selBar:SetWidth(2)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(C.mustard[1], C.mustard[2], C.mustard[3], 0.07)
  row.rank = FS(row, FRIZ, 12, C.bronze)
  row.rank:SetJustifyH("CENTER"); row.rank:SetJustifyV("MIDDLE")
  row.rank:SetPoint("LEFT", 2, 0); row.rank:SetWidth(24)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(22, 22)
  row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.cost = FS(row, NARROW, 12, C.custard)
  row.cost:SetJustifyH("RIGHT"); row.cost:SetJustifyV("MIDDLE")
  row.cost:SetPoint("RIGHT", -6, 0); row.cost:SetWidth(COL_COST_W)
  row.flag = FS(row, NARROW, 11, C.bronze)
  row.flag:SetJustifyH("RIGHT"); row.flag:SetJustifyV("MIDDLE")
  row.flag:SetPoint("RIGHT", row.cost, "LEFT", -8, 0); row.flag:SetWidth(COL_FLAG_W)
  row.name = FS(row, FRIZ, 12, C.custard)
  row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 2)
  row.name:SetPoint("RIGHT", row.flag, "LEFT", -6, 0)
  row.sub = FS(row, NARROW, 11, Sub())
  row.sub:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, -12)
  row.sub:SetPoint("RIGHT", row.flag, "LEFT", -6, 0)
  row:SetScript("OnClick", function(self)
    local e = self.entry
    if not e then return end
    if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
      local _, link = GetItemInfo(e[1])
      if link then ChatEdit_InsertLink(link) end
      return
    end
    state.selected = e[1]
    Update()
  end)
  row:SetScript("OnEnter", function(self) if self.entry then K.ShowItemTip(self, self.entry[1]) end end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:Hide()
  return row
end

local function Build(p)
  page = p

  -- header: class picker, spec tabs
  local hdr = CreateFrame("Frame", nil, p)
  hdr:SetPoint("TOPLEFT", L.PAD, -L.HEADER_Y)
  hdr:SetPoint("TOPRIGHT", -L.PAD, -L.HEADER_Y)
  hdr:SetHeight(L.HEADER_H)
  local function Step(d)
    local o = Opt()
    local idx = 1
    for i, c in ipairs(CLASSES) do if c == o.class then idx = i end end
    SetClass(CLASSES[(idx - 1 + d) % #CLASSES + 1])
  end
  local prev = K.ArrowButton(hdr, "Prev")
  prev:SetPoint("LEFT", 0, 0)
  prev:SetScript("OnClick", function() Step(-1) end)
  local plate = CreateFrame("Frame", nil, hdr)
  plate:SetSize(112, 24)
  plate:SetPoint("LEFT", prev, "RIGHT", 2, 0)
  local pbg = Solid(plate, "BACKGROUND", 0, C.white, 0.06)
  pbg:SetAllPoints()
  p.classLabel = FS(plate, FRIZ, 13, C.mustard)
  p.classLabel:SetJustifyH("CENTER"); p.classLabel:SetJustifyV("MIDDLE")
  p.classLabel:SetAllPoints()
  local nxt = K.ArrowButton(hdr, "Next")
  nxt:SetPoint("LEFT", plate, "RIGHT", 2, 0)
  nxt:SetScript("OnClick", function() Step(1) end)
  p.mine = K.ClayButton(hdr, "My class", 11)
  p.mine:SetPoint("LEFT", nxt, "RIGHT", 8, 0)
  p.mine:SetScript("OnClick", function() SetClass(ns.player.class) end)

  p.specTabs = {}
  local last
  for i = 1, 4 do
    local b = K.TextButton(hdr, "", 12, Sub(), nil, 22)
    if last then b:SetPoint("LEFT", last, "RIGHT", 2, 0) else b:SetPoint("LEFT", nxt, "RIGHT", 84, 0) end
    b.under = Solid(b, "ARTWORK", 0, C.mustard, 0.9)
    b.under:SetPoint("BOTTOMLEFT", 6, 0); b.under:SetPoint("BOTTOMRIGHT", -6, 0); b.under:SetHeight(1)
    b:SetScript("OnClick", function()
      local o = Opt()
      o.spec[o.class] = i
      state.offset = 0
      state.selected = nil
      Update(true)
    end)
    b:HookScript("OnEnter", function(self)
      if self.tip then
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(self.tip, 1, 1, 1)
        GameTooltip:Show()
      end
    end)
    p.specTabs[i] = b
    last = b
  end

  -- list
  local list = CreateFrame("Frame", nil, p)
  list:SetPoint("TOPLEFT", L.PAD, -L.BODY_Y)
  list:SetPoint("BOTTOMLEFT", L.PAD, L.BODY_BOTTOM)
  list:SetWidth(L.LIST_W)
  K.Inset(list, C.detailTop, C.detailBottom)
  p.rows = {}
  p.numRows = math.floor((L.H - L.BODY_Y - L.BODY_BOTTOM - 2) / L.ROW_H)
  for i = 1, p.numRows do p.rows[i] = BuildRow(list, i) end
  p.bar = K.SlimBar(list, function(v) state.offset = v; Update() end)
  p.bar:SetPoint("TOPRIGHT", list, "TOPRIGHT", -3, -4)
  p.bar:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -3, 4)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, d) p.bar:Scroll(d) end)

  -- detail
  p.detail = K.NewDocPanel(p)
  p.scan = K.ClayButton(p.detail.child, "Scan these prices", 11, nil, 20)
  p.scan:SetScript("OnClick", function()
    local spec = CurrentSpec()
    local ids = {}
    for _, e in ipairs(spec and spec.list or {}) do ids[#ids + 1] = e[1] end
    ns.ScanItems(ScanIDs(ids))
  end)
  p.scan:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Scan this spec's consumables", 1, 1, 1)
    GameTooltip:AddLine("Searches the auction house for every consumable in the list and its materials.", 0.78, 0.78, 0.78, true)
    GameTooltip:Show()
  end)
  p.scan:SetScript("OnLeave", function() GameTooltip:Hide() end)
  p.scan:Hide()

  p.foot = K.PageFooter(p)
end

ns.RegisterPage({
  key = "consumables", label = "Consumables", order = 2, sub = "Best raid consumables for your class",
  tip = "Best-in-slot consumables for each class and spec, most benefit first, with what your professions can make and where to farm the materials.",
  build = Build, update = function() Update(true) end,
})

-- prices, professions and item names change while it's open
if ns.Refresh then hooksecurefunc(ns, "Refresh", function() Update() end) end
local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
local queued = false
ev:SetScript("OnEvent", function()
  if queued or not (page and page:IsVisible()) then return end
  queued = true
  C_Timer.After(0.3, function() queued = false; Update() end)
end)
