-- Farmer Joe: your own farms.
-- Any farming session (including one started with "Start farming here", not tied to a listed farm)
-- can be saved as a farm with a name and description. A saved farm remembers where you stood, and
-- every later session you start on it adds a run, so its gold per hour and loot build up over time.
--   FarmerJoeDB.myFarms = { nextId = n, list = { farm, ... } }
--   farm = { id, name, desc, zone, subzone, mapID, x, y, level, created,
--            runs = { { at, secs, total, coin, vendor, auction, items = { [itemID] = count } }, ... } }
local addonName, ns = ...
-- Newer clients only have the C_Item version; older ones only the global.
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local MIN_RUN_SECS = 60 -- shorter sessions aren't logged as runs

---------------------------------------------------------------- data
local function Store()
  FarmerJoeDB.myFarms = FarmerJoeDB.myFarms or { nextId = 1, list = {} }
  local st = FarmerJoeDB.myFarms
  st.list = st.list or {}
  st.nextId = st.nextId or (#st.list + 1)
  return st
end

function ns.MyFarms() return Store().list end

function ns.MyFarm(id)
  for _, f in ipairs(Store().list) do if f.id == id then return f end end
end

local listeners = {}
function ns.OnMyFarmsChanged(fn) listeners[#listeners + 1] = fn end
local function Changed() for _, fn in ipairs(listeners) do pcall(fn) end end

local function Run(s, t)
  local items = {}
  for id, n in pairs(s.items or {}) do items[id] = n end
  return { at = s.stoppedAt or time(), secs = t.elapsed, total = t.total, coin = t.coin, vendor = t.vendor,
    auction = t.auction, items = items }
end

-- Save a session (default: the current one) as a new farm. Returns the farm.
function ns.SaveSessionAsFarm(name, desc, s)
  s = s or ns.Session()
  if not s then return end
  local st = Store()
  local spot = s.spot or {}
  local f = {
    id = st.nextId, name = name, desc = desc ~= "" and desc or nil,
    zone = spot.zone or s.zone, subzone = spot.subzone, mapID = spot.mapID, x = spot.x, y = spot.y,
    level = s.level, created = time(), runs = {},
  }
  st.nextId = st.nextId + 1
  if ns.SessionElapsed(s) > 0 then f.runs[1] = Run(s, ns.SessionTotals(s)) end
  table.insert(st.list, 1, f)
  s.savedAs = f.id
  ns.Print(string.format("Saved \"%s\" to your farms. Find it in Farmer Joe under My Farms.", name))
  Changed()
  if ns.SessionChanged then ns.SessionChanged() end
  return f
end

-- Called when a session on a saved farm stops.
function ns.LogFarmRun(id, s, t)
  local f = ns.MyFarm(id)
  if not f or (t.elapsed or 0) < MIN_RUN_SECS then return end
  f.runs = f.runs or {}
  f.runs[#f.runs + 1] = Run(s, t)
  s.savedAs = id
  Changed()
end

function ns.EditMyFarm(id, name, desc)
  local f = ns.MyFarm(id)
  if not f then return end
  f.name, f.desc = name, desc ~= "" and desc or nil
  Changed()
end

function ns.DeleteMyFarm(id)
  local list = Store().list
  for i, f in ipairs(list) do
    if f.id == id then table.remove(list, i); break end
  end
  Changed()
end

-- Totals over every run: { runs, secs, total, gph (copper/hr), best (copper/hr), items = { {id, count, perHour}, ... } }
function ns.MyFarmStats(f)
  local r = { runs = 0, secs = 0, total = 0, items = {} }
  local counts = {}
  for _, run in ipairs(f.runs or {}) do
    r.runs = r.runs + 1
    r.secs = r.secs + (run.secs or 0)
    r.total = r.total + (run.total or 0)
    if (run.secs or 0) >= MIN_RUN_SECS then
      local g = run.total / (run.secs / 3600)
      if not r.best or g > r.best then r.best = g end
    end
    for id, n in pairs(run.items or {}) do counts[id] = (counts[id] or 0) + n end
  end
  if r.secs >= MIN_RUN_SECS then r.gph = r.total / (r.secs / 3600) end
  for id, n in pairs(counts) do
    r.items[#r.items + 1] = { id = id, count = n, perHour = r.secs > 0 and n / (r.secs / 3600) or nil }
  end
  table.sort(r.items, function(a, b) return a.count > b.count end)
  return r
end

-- The farm as a session target (gives the session tracker its estimate to compare against).
local function SessionFarm(f)
  local st = ns.MyFarmStats(f)
  local g = st.gph and st.gph / 10000
  return { name = f.name, zone = f.zone, custom = f.id, gphLow = g, gphHigh = g }
end

function ns.StartMyFarm(f) ns.StartFreeSession(SessionFarm(f)) end

function ns.ShowMyFarmOnMap(f)
  if not (f.mapID and f.x and f.y) then
    ns.Print("No map position was recorded for " .. f.name .. ".")
    return
  end
  local x, y = math.floor(f.x * 1000 + 0.5), math.floor(f.y * 1000 + 0.5)
  ns.ShowFarmOnMap({ name = f.name, map = { id = f.mapID, zone = f.zone, points = { x, y } } })
end

---------------------------------------------------------------- save / edit dialog
local K = ns.Kit -- UI.lua loads first
local dialog

local function EditBox(parent, w, h, multi)
  local C = K.C
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(w, h)
  local bg = K.Solid(box, "BACKGROUND", 0, C.black, 0.55)
  bg:SetAllPoints()
  K.Edge(box, 0, 1, ns.Flat() and C.white or C.checkEdge, ns.Flat() and 0.22 or 1, "BORDER")
  local eb = CreateFrame("EditBox", nil, box)
  eb:SetPoint("TOPLEFT", 6, -5); eb:SetPoint("BOTTOMRIGHT", -6, 5)
  eb:SetFont(K.NARROW, 13, "")
  eb:SetTextColor(C.white[1], C.white[2], C.white[3])
  eb:SetAutoFocus(false)
  eb:SetMultiLine(multi and true or false)
  eb:SetMaxLetters(multi and 300 or 48)
  eb:SetScript("OnEscapePressed", function() dialog:Hide() end)
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() eb:SetFocus() end)
  box.eb = eb
  return box
end

local function BuildDialog()
  K = ns.Kit
  local C = K.C
  dialog = CreateFrame("Frame", "FarmerJoeSaveFarmDialog", UIParent)
  dialog:SetSize(340, 232)
  dialog:SetPoint("CENTER", 0, 80)
  dialog:SetFrameStrata("DIALOG")
  dialog:SetToplevel(true)
  dialog:EnableMouse(true)
  dialog:SetMovable(true)
  dialog:SetClampedToScreen(true)
  tinsert(UISpecialFrames, "FarmerJoeSaveFarmDialog")
  if ns.Flat() then
    K.FlatChrome(dialog, nil, 0.9)
  else
    local bg = K.Solid(dialog, "BACKGROUND", -7, C.coffee, 0.97)
    bg:SetAllPoints()
    K.Edge(dialog, 0, 1, C.black, 1, "BORDER", 0)
    K.Edge(dialog, 1, 2, C.bronze, 1, "BORDER", 0)
  end
  local bar = K.FlatTitle(dialog, "Save as farm", nil, function() dialog:Hide() end, 13)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() dialog:StartMoving() end)
  bar:SetScript("OnDragStop", function() dialog:StopMovingOrSizing() end)
  dialog.titleBar = bar

  local sub = ns.Flat() and K.GREY or C.bronze
  dialog.where = K.FS(dialog, K.NARROW, 11, sub)
  dialog.where:SetPoint("TOPLEFT", 14, -34)
  dialog.where:SetWidth(312)

  local l1 = K.FS(dialog, K.NARROW, 10, sub)
  l1:SetPoint("TOPLEFT", 14, -56)
  l1:SetText("NAME")
  dialog.name = EditBox(dialog, 312, 26)
  dialog.name:SetPoint("TOPLEFT", 14, -70)
  local l2 = K.FS(dialog, K.NARROW, 10, sub)
  l2:SetPoint("TOPLEFT", 14, -104)
  l2:SetText("DESCRIPTION  (what you kill, the route, what to bring)")
  dialog.desc = EditBox(dialog, 312, 74, true)
  dialog.desc:SetPoint("TOPLEFT", 14, -118)
  dialog.name.eb:SetScript("OnTabPressed", function() dialog.desc.eb:SetFocus() end)
  dialog.desc.eb:SetScript("OnTabPressed", function() dialog.name.eb:SetFocus() end)

  dialog.save = K.ClayButton(dialog, "Save", 12, 90, 22)
  dialog.save:SetPoint("BOTTOMRIGHT", -14, 12)
  local cancel = K.ClayButton(dialog, "Cancel", 12, 90, 22)
  cancel:SetPoint("RIGHT", dialog.save, "LEFT", -8, 0)
  cancel:SetScript("OnClick", function() dialog:Hide() end)

  local function Accept()
    local name = (dialog.name.eb:GetText() or ""):match("^%s*(.-)%s*$")
    if name == "" then dialog.name.eb:SetFocus(); return end
    local desc = (dialog.desc.eb:GetText() or ""):match("^%s*(.-)%s*$")
    if dialog.editId then ns.EditMyFarm(dialog.editId, name, desc) else ns.SaveSessionAsFarm(name, desc) end
    dialog:Hide()
  end
  dialog.save:SetScript("OnClick", Accept)
  dialog.name.eb:SetScript("OnEnterPressed", Accept)
  dialog:Hide()
end

-- Open the dialog: editFarm = a saved farm to rename, or nil to save the current session.
function ns.OpenSaveFarmDialog(editFarm)
  if not dialog then BuildDialog() end
  local s = ns.Session()
  dialog.editId = editFarm and editFarm.id
  dialog.titleBar.title:SetText(editFarm and "Edit farm" or "Save as farm")
  dialog.save.label:SetText(editFarm and "Save" or "Save farm")
  if editFarm then
    dialog.where:SetText(table.concat({ editFarm.subzone or "", editFarm.zone or "" }, editFarm.subzone and ", " or ""))
    dialog.name.eb:SetText(editFarm.name or "")
    dialog.desc.eb:SetText(editFarm.desc or "")
  else
    if not s then return end
    local spot = s.spot or {}
    local t = ns.SessionTotals(s)
    local where = spot.subzone and (spot.subzone .. ", " .. (spot.zone or "")) or (spot.zone or s.zone or "Unknown place")
    dialog.where:SetText(string.format("%s  %s  %s farmed, %s", where, K.DOT, ns.FormatDuration(t.elapsed),
      ns.FormatGold((t.total or 0) / 10000) or "0c"))
    dialog.name.eb:SetText(spot.subzone or spot.zone or s.zone or "")
    dialog.desc.eb:SetText("")
  end
  dialog:Show()
  dialog.name.eb:SetFocus()
  dialog.name.eb:HighlightText()
end

StaticPopupDialogs.FARMERJOE_DELETE_FARM = {
  text = "Delete your farm \"%s\" and all its runs?",
  button1 = DELETE or "Delete",
  button2 = CANCEL or "Cancel",
  OnAccept = function(self, id) ns.DeleteMyFarm(id or self.data) end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

---------------------------------------------------------------- page
local page, state = nil, { selected = nil, offset = 0 }
local Update

local function Gold(copper, size) return K.CoinIcons((copper or 0) / 10000, size or 12) end

local function RunsText(st)
  if st.runs == 0 then return "no runs yet" end
  return string.format("%d run%s, %s", st.runs, st.runs == 1 and "" or "s", ns.FormatDuration(st.secs))
end

local function BuildRow(list, i)
  local C, L = K.C, K.Layout
  local row = CreateFrame("Button", nil, list)
  row:SetHeight(L.ROW_H)
  row:SetPoint("TOPLEFT", 1, -(1 + (i - 1) * L.ROW_H))
  row:SetPoint("RIGHT", list, "RIGHT", -1, 0)
  row.zebra = K.Solid(row, "BACKGROUND", 1, C.custard, 0.035)
  row.zebra:SetAllPoints()
  row.sel = K.Solid(row, "BACKGROUND", 2, C.mustard, 0.12)
  row.sel:SetAllPoints()
  row.selBar = K.Solid(row, "BORDER", 0, C.mustard, 1)
  row.selBar:SetPoint("TOPLEFT"); row.selBar:SetPoint("BOTTOMLEFT"); row.selBar:SetWidth(2)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(C.mustard[1], C.mustard[2], C.mustard[3], 0.07)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(22, 22)
  row.icon:SetPoint("LEFT", 10, 0)
  row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.gph = K.FS(row, K.NARROW, 13, C.custard)
  row.gph:SetJustifyH("RIGHT"); row.gph:SetJustifyV("MIDDLE")
  row.gph:SetPoint("RIGHT", -10, 0)
  row.gph:SetWidth(110)
  row.name = K.FS(row, K.FRIZ, 12, C.custard)
  row.name:SetPoint("TOPLEFT", 42, -4)
  row.name:SetPoint("RIGHT", row.gph, "LEFT", -8, 0)
  row.sub = K.FS(row, K.NARROW, 11, ns.Flat() and K.GREY or C.bronze)
  row.sub:SetPoint("TOPLEFT", 42, -17)
  row.sub:SetPoint("RIGHT", row.gph, "LEFT", -8, 0)
  row:SetScript("OnClick", function(self)
    state.selected = self.farm and self.farm.id
    Update(true)
  end)
  return row
end

local function BuildPage(p)
  K = ns.Kit
  page = p
  local C, L = K.C, K.Layout
  local sub = ns.Flat() and K.GREY or C.bronze

  -- header: free session controls
  local hdr = CreateFrame("Frame", nil, p)
  hdr:SetPoint("TOPLEFT", L.PAD, -L.HEADER_Y)
  hdr:SetPoint("TOPRIGHT", -L.PAD, -L.HEADER_Y)
  hdr:SetHeight(L.HEADER_H)
  p.start = K.ClayButton(hdr, "Start farming session here", 12, nil, 24)
  p.start:SetPoint("LEFT", 0, 0)
  p.start:SetScript("OnClick", function(self)
    if self.open then ns.ShowSessionWindow() else ns.StartFreeSession() end
  end)
  p.start:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(self.open and "Open the session tracker" or "Track farming anywhere", 1, 1, 1)
    GameTooltip:AddLine("A session that isn't tied to a Farmer Joe farm: test any spot, then save it as one of your own farms when you stop.", 0.78, 0.78, 0.78, true)
    GameTooltip:Show()
  end)
  p.start:SetScript("OnLeave", function() GameTooltip:Hide() end)
  p.saveLast = K.ClayButton(hdr, "Save last session as a farm", 12, nil, 24)
  p.saveLast:SetPoint("LEFT", p.start, "RIGHT", 8, 0)
  p.saveLast:SetScript("OnClick", function() ns.OpenSaveFarmDialog() end)
  p.where = K.FS(hdr, K.NARROW, 12, sub)
  p.where:SetJustifyH("RIGHT"); p.where:SetJustifyV("MIDDLE")
  p.where:SetPoint("RIGHT", 0, 0)
  p.where:SetWidth(330)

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
  p.list = list

  p.empty = K.FS(list, K.NARROW, 13, sub)
  p.empty:SetWordWrap(true)
  p.empty:SetJustifyH("CENTER")
  p.empty:SetWidth(L.LIST_W - 80)
  p.empty:SetPoint("CENTER", 0, 10)
  p.empty:SetText("You haven't saved any farms yet.\n\nPress |cffF7CE5BStart farming session here|r anywhere, even somewhere Farmer Joe doesn't list. When you stop, choose |cffF7CE5BSave as farm|r and give it a name and description. Each later session on it adds a run, so its gold per hour builds up.")

  -- detail
  local dp = K.NewDocPanel(p)
  p.detail = dp
  local function Btn(label, fn, tip)
    local b = K.ClayButton(dp.child, label, 11, nil, 22)
    b:SetScript("OnClick", function() local f = ns.MyFarm(state.selected); if f then fn(f) end end)
    if tip then
      b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(tip, 1, 1, 1, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    b:Hide()
    return b
  end
  p.bStart = Btn("Start session", function(f)
    local s = ns.Session()
    if s and s.custom == f.id and ns.SessionState(s) ~= "finished" then ns.ShowSessionWindow() else ns.StartMyFarm(f) end
  end, "Each session on this farm adds a run to its totals.")
  p.bMap = Btn("Map", ns.ShowMyFarmOnMap, "Show where you started on the world map.")
  p.bEdit = Btn("Edit", function(f) ns.OpenSaveFarmDialog(f) end, "Rename it or change its description.")
  p.bDelete = Btn("Delete", function(f) StaticPopup_Show("FARMERJOE_DELETE_FARM", f.name, nil, f.id) end)
  p.noSel = K.FS(dp.panel, K.NARROW, 13, sub)
  p.noSel:SetPoint("CENTER", 0, 0)
  p.noSel:SetWidth(L.DETAIL_W - 40)
  p.noSel:SetWordWrap(true)
  p.noSel:SetJustifyH("CENTER")
  p.noSel:SetText("Pick one of your farms to see its runs and loot.")

  p.foot = K.PageFooter(p)
end

local function UpdateHeader()
  local s = ns.Session()
  local st = ns.SessionState(s)
  local open = st == "running" or st == "paused"
  page.start.open = open
  page.start.label:SetText(open and "Session running: open tracker" or "Start farming session here")
  page.start:SetWidth(math.ceil(page.start.label:GetStringWidth()) + 26)
  page.saveLast:SetShown(st == "finished" and not s.savedAs and ns.SessionElapsed(s) > 0)
  page.saveLast:SetWidth(math.ceil(page.saveLast.label:GetStringWidth()) + 26)
  local spot = ns.PlayerSpot()
  page.where:SetText("You're in " .. K.Col("custard", spot.subzone and (spot.subzone .. ", " .. (spot.zone or "")) or (spot.zone or "?")))
end

local function UpdateList()
  local farms = ns.MyFarms()
  local p, n = page, #ns.MyFarms()
  p.bar:SetRange(n, p.numRows)
  state.offset = math.max(0, math.min(state.offset, math.max(0, n - p.numRows)))
  p.bar:SetValue(state.offset)
  for i, row in ipairs(p.rows) do
    local idx = i + state.offset
    local f = farms[idx]
    row.farm = f
    if f then
      local st = ns.MyFarmStats(f)
      row.name:SetText(f.name)
      row.sub:SetText((f.subzone and (f.subzone .. ", ") or "") .. (f.zone or "?") .. "  " .. K.DOT .. "  " .. RunsText(st))
      row.gph:SetText(st.gph and (Gold(st.gph, 12) .. K.Col("bronze", " /hr")) or K.Col("bronze", "-"))
      local top = st.items[1]
      row.icon:SetTexture(top and K.ItemIcon(top.id) or "Interface\\Icons\\INV_Misc_Bag_10")
      row.zebra:SetShown(idx % 2 == 0)
      local sel = f.id == state.selected
      row.sel:SetShown(sel); row.selBar:SetShown(sel)
      row:Show()
    else
      row:Hide()
    end
  end
  p.empty:SetShown(n == 0)
  local total, secs = 0, 0
  for _, f in ipairs(farms) do local st = ns.MyFarmStats(f); total = total + st.total; secs = secs + st.secs end
  p.foot.text:SetText(n == 0 and "Saved farms are shared by all your characters."
    or string.format("%d farm%s  %s  %s farmed  %s  %s in all", n, n == 1 and "" or "s", K.DOT, ns.FormatDuration(secs), K.DOT,
      ns.FormatGold(total / 10000) or "0c"))
end

local function UpdateDetail(reset)
  local p, dp = page, page.detail
  local doc = dp.doc
  local f = state.selected and ns.MyFarm(state.selected)
  doc:Begin()
  for _, b in ipairs({ p.bStart, p.bMap, p.bEdit, p.bDelete }) do b:Hide() end
  if not f then
    p.noSel:SetShown(#ns.MyFarms() > 0)
    dp:Finish(true)
    return
  end
  p.noSel:Hide()
  local C, L = K.C, K.Layout
  local sub = ns.Flat() and K.GREY or C.bronze
  local st = ns.MyFarmStats(f)

  doc:Text(f.name, { font = K.FRIZ, size = 14, color = C.mustard })
  local where = (f.subzone and (f.subzone .. ", ") or "") .. (f.zone or "?")
  if f.x and f.y then where = where .. string.format(" (%.0f, %.0f)", f.x * 100, f.y * 100) end
  doc:Text(where, { size = 12, color = sub, top = 3 })
  doc:Text(string.format("Saved %s%s", date("%d %b %Y", f.created or time()), f.level and (", at level " .. f.level) or ""),
    { size = 11, color = sub, top = 2 })

  -- buttons
  local s = ns.Session()
  local here = s and s.custom == f.id and ns.SessionState(s) ~= "finished"
  p.bStart.label:SetText(here and "Open tracker" or "Start session")
  local x, y = 0, doc.y + 10
  for _, b in ipairs({ p.bStart, p.bMap, p.bEdit, p.bDelete }) do
    if b ~= p.bMap or (f.mapID and f.x) then
      b:SetWidth(math.ceil(b.label:GetStringWidth()) + 20)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", dp.child, "TOPLEFT", L.DOC_X + x, -y)
      b:Show()
      x = x + b:GetWidth() + 5
    end
  end
  doc.y = y + 22

  doc:Tiles({
    { "Gold / hr", st.gph and Gold(st.gph, 14) or nil, C.mustard },
    { "Best run", st.best and Gold(st.best, 14) or nil },
    { "Farmed", st.secs > 0 and ns.FormatDuration(st.secs) or nil },
  }, 50, { top = 10 })
  doc:Text(st.runs > 0 and string.format("%s earned over %d run%s. Gold counts coin plus what the loot sells for.",
    ns.FormatGold(st.total / 10000) or "0c", st.runs, st.runs == 1 and "" or "s")
    or "No runs yet: start a session here to record one.", { size = 11, color = sub, top = 5 })

  if f.desc then
    doc:Heading("Description")
    doc:Text(f.desc)
  end

  if #st.items > 0 then
    doc:Heading("Loot")
    local rows = {}
    for i, it in ipairs(st.items) do
      if i > 14 then break end
      local name, _, quality = GetItemInfo(it.id)
      local q = K.QUALITY[quality or 1] or C.custard
      rows[#rows + 1] = { name or ("item " .. it.id), tostring(it.count),
        it.perHour and K.FormatQty(math.floor(it.perHour * 10 + 0.5) / 10) or "-",
        icon = K.ItemIcon(it.id), itemID = it.id, nameColor = q }
    end
    doc:Table({ { "Item" }, { "Looted", 48 }, { "Per hr", 48 } }, rows)
    if #st.items > 14 then doc:Text(string.format("And %d more.", #st.items - 14), { size = 11, color = sub, top = 4 }) end
  end

  if st.runs > 0 then
    doc:Heading("Runs")
    local rows = {}
    for i = #f.runs, math.max(1, #f.runs - 9), -1 do
      local r = f.runs[i]
      local g = (r.secs or 0) >= 60 and r.total / (r.secs / 3600)
      rows[#rows + 1] = { date("%d %b, %H:%M", r.at), ns.FormatDuration(r.secs or 0), ns.FormatGold((r.total or 0) / 10000) or "0c",
        g and ns.FormatGold(g / 10000) or "-" }
    end
    doc:Table({ { "When" }, { "Time", 58 }, { "Gold", 54 }, { "Per hr", 54 } }, rows)
  end
  dp:Finish(reset)
end

Update = function(reset)
  if not page or not page:IsVisible() then return end
  if state.selected and not ns.MyFarm(state.selected) then state.selected = nil end
  if not state.selected and ns.MyFarms()[1] then state.selected = ns.MyFarms()[1].id; reset = true end
  UpdateHeader()
  UpdateList()
  UpdateDetail(reset)
end

ns.RegisterPage({
  key = "myfarms", label = "My Farms", order = 4, sub = "Your own farming spots",
  tip = "Start a farming session anywhere and save it as your own farm with a name and description.",
  build = BuildPage, update = function() Update(true) end,
})

ns.OnMyFarmsChanged(function() Update() end)
ns.OnSessionChanged(function() Update() end)
local ev = CreateFrame("Frame")
ev:RegisterEvent("ZONE_CHANGED")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local queued = false
ev:SetScript("OnEvent", function()
  if queued or not (page and page:IsVisible()) then return end
  queued = true
  C_Timer.After(0.3, function() queued = false; Update() end)
end)
