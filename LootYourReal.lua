-- Loot Your Real: a boss that drops a Tarnished Undermine Real dies, and a glowing coin with
-- "LOOT YOUR REAL" comes up in the middle of your screen. It stays until the Real is in your bags.
--
-- Where: the level 60 dungeons whose bosses drop one (Blackrock Depths, Blackrock Spire, Dire Maul,
-- Scholomance, Stratholme, Shaper's Terrace, Blackmaw Hold), and any dungeon where you have ever
-- looted one. Each boss gives one a day, so a boss you already looted today does not remind again.
--
--   right-click the small line under it   put it away for today
--   shift + right-click it                this boss never has a Real for me: never remind me of it
--   /lyr                       the options: its size, its place, its sound
--   /lyr test                  show the reminder for a few seconds
--   /lyr move                  unlock to drag it, again to lock it
--   /lyr sound                 its sound on or off
--   /lyr bounce                the coin bounces, or stays still
--   /lyr stone                 the automatic yes for Corruptor's Scourgestones, on or off
--   /lyr reset                 back to the middle; forget the bosses you told it to skip

local ADDON = ...
local LYR = {}
LootYourReal = LYR

local REAL_ITEM = 226404 -- Tarnished Undermine Real
local REAL_NAME = "Tarnished Undermine Real"
local STONE_ITEM = 12843 -- Corruptor's Scourgestone
-- the dungeons, by the game's number for each; the two new ones by name (their numbers are learned)
local DUNGEONS = {[230] = true, [229] = true, [429] = true, [289] = true, [329] = true, [109] = true, [2974] = true, [3001] = true}
local DUNGEON_NAMES = {["Shaper's Terrace"] = true, ["The Shaper's Terrace"] = true, ["Blackmaw Hold"] = true}
-- The bosses that hold a Real on Forever (the game's own database, 79 of them), plus a few names the
-- game may give the fight instead of the boss. In the dungeons above, a boss that is not here gets no
-- reminder (Quartermaster Zigris, for one). Should the list ever miss one, it is learned: see Looted.
local BOSSES = {
	["Alzzin the Wildshaper"] = true, ["Ambassador Flamelash"] = true, ["Archivist Galford"] = true,
	["Atal'alarion"] = true, ["Bael'Gar"] = true, ["Baron Rivendare"] = true, ["Baroness Anastari"] = true,
	["Blackmaw Behemoth"] = true, ["Bonesnout the Unbroken"] = true, ["Cannon Master Willey"] = true,
	["Darkmaster Gandling"] = true, ["Direhorn Matriarch"] = true, ["Doctor Theolen Krastinov"] = true,
	["Dreamscythe"] = true, ["Elder Shaman Bloodmane"] = true, ["Emperor Dagran Thaurissan"] = true,
	["Ezra Grimm"] = true, ["Fineous Darkvire"] = true, ["General Angerforge"] = true,
	["General Drakkisath"] = true, ["Gizrul the Slavener"] = true, ["Golem Lord Argelmach"] = true,
	["Grand Crusader Dathrohan"] = true, ["Halycon"] = true, ["Highlord Omokk"] = true,
	["Hurley Blackbreath"] = true, ["Hydrospawn"] = true, ["Illyanna Ravenoak"] = true, ["Immol'thar"] = true,
	["Impaan the Imprisoner"] = true, ["Instructor Malicia"] = true, ["Jammal'an the Prophet"] = true,
	["Jandice Barov"] = true, ["King Gordok"] = true, ["Kirtonos the Herald"] = true,
	["Lady Illucia Barov"] = true, ["Lethtendris"] = true, ["Lord Alexei Barov"] = true,
	["Lord Incendius"] = true, ["Lorekeeper Polkelt"] = true, ["Magister Kalendris"] = true,
	["Magistrate Barthilas"] = true, ["Magmus"] = true, ["Maleki the Pallid"] = true,
	["Malor the Zealous"] = true, ["Marduk Blackpool"] = true, ["Morphaz"] = true,
	["Mother Smolderweb"] = true, ["Nanaya"] = true, ["Nerub'enkan"] = true, ["Overlord Wyrmthalak"] = true,
	["Phalanx"] = true, ["Postmaster Malown"] = true, ["Prince Tortheldrin"] = true, ["Pusillin"] = true,
	["Pyroguard Emberseer"] = true, ["Ramstein the Gorger"] = true, ["Ras Frostwhisper"] = true,
	["Rattlegore"] = true, ["Shade of Eranikus"] = true, ["Shade of Hakkar"] = true,
	["Shadow Hunter Vosh'gajin"] = true, ["Tendris Warpwood"] = true, ["The Beast"] = true,
	["The Ravenian"] = true, ["The Unforgiven"] = true, ["Thunderhoof"] = true, ["Timmy the Cruel"] = true,
	["Titanosaur"] = true, ["Tor'Rel"] = true, ["Unbound Spirit"] = true, ["Urok Doomhowl"] = true,
	["Varrox Bleakhoof"] = true, ["Vectus"] = true, ["Venomridge"] = true, ["War Master Voone"] = true,
	["Warchief Rend Blackhand"] = true, ["Withermaw"] = true, ["Zevrim Thornhoof"] = true,
	["Balnazzar"] = true, ["Avatar of Hakkar"] = true, ["Wardens of the Dream"] = true,
	["Morphaz and Hazzas"] = true, ["Dreamscythe and Weaver"] = true, ["Lord Aurius Rivendare"] = true,
	-- (the game's own table of fights, checked against this list: these two are the only fights in the
	-- watched dungeons whose name is not the boss's own)
	["Kirtonos"] = true, ["Ras Frostwhisperer"] = true,
}
local LEARN_WITHIN = 600
local ICON = "Interface\\Icons\\INV_Misc_Coin_17"
local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
local SIZE = 64
local BOUNCE = 22 -- how high the coin hops
local LOG_MAX = 200
local RECOUNT_AFTER = 0.3

local db
local looted -- this character's bosses done today: boss -> the daily reset until which it is done
local pending = {}   -- bosses whose Real is waiting: {key, name, at}, oldest first
local carried        -- how many Reals you carried at the last count (nil = not counted yet)
local testUntil

local function Hidden(v) return issecretvalue and issecretvalue(v) end
local function Say(text) print("|cffffd100Loot Your Real:|r " .. text) end

local function Log(text)
	if not db then return end
	local log = db.log
	log[#log + 1] = date("%m-%d %H:%M:%S") .. " " .. text
	while #log > LOG_MAX do table.remove(log, 1) end
end

-- the game's number and name for where you are, and whether it is a dungeon or a raid
local function Where()
	local ok, name, kind, _, _, _, _, _, id = pcall(GetInstanceInfo)
	if not ok then return nil end
	if Hidden(kind) or (kind ~= "party" and kind ~= "raid") then return nil end
	if Hidden(id) or type(id) ~= "number" then id = nil end
	if Hidden(name) or type(name) ~= "string" then name = nil end
	return id, name
end

-- one of the dungeons the list was written for (not one learned later: there every boss reminds)
local function InListedDungeon()
	local id, name = Where()
	return (id and DUNGEONS[id] or name and DUNGEON_NAMES[name]) and true or false
end

local function InRealDungeon()
	local id, name = Where()
	if not id and not name then return false end
	if id and (DUNGEONS[id] or db.dungeons[id]) then return true end
	if name and DUNGEON_NAMES[name] then return true end
	return false
end

-- the moment today's Reals stop counting (the daily reset)
local function ResetAt()
	local now = time()
	local ask = C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset
	if type(ask) == "function" then
		local ok, left = pcall(ask)
		if ok and type(left) == "number" and not Hidden(left) and left > 0 then return now + left end
	end
	return now + 24 * 3600
end

-- How many Reals you have. On Forever a looted Real does not sit in your bags: it is counted as a
-- currency (seen: the reminder stayed after the Real was looted). So both are asked: the item in
-- your bags, and the currency, found by its number once that is known or by its name in your list.
local function CurrencyCount()
	local C = C_CurrencyInfo
	if not C then return nil end
	if db.currency and C.GetCurrencyInfo then
		local ok, info = pcall(C.GetCurrencyInfo, db.currency)
		if ok and type(info) == "table" and not Hidden(info) and type(info.quantity) == "number" and not Hidden(info.quantity) then
			return info.quantity
		end
	end
	if C.GetCurrencyListSize and C.GetCurrencyListInfo then
		local ok, n = pcall(C.GetCurrencyListSize)
		if ok and type(n) == "number" and not Hidden(n) then
			for i = 1, n do
				local ok2, info = pcall(C.GetCurrencyListInfo, i)
				if ok2 and type(info) == "table" and not Hidden(info) and info.name == REAL_NAME
					and type(info.quantity) == "number" and not Hidden(info.quantity) then
					return info.quantity
				end
			end
		end
	end
	return nil
end
local function Count()
	local total, any = 0, false
	local ask = (C_Item and C_Item.GetItemCount) or GetItemCount
	if type(ask) == "function" then
		local ok, n = pcall(ask, REAL_ITEM, false)
		if ok and not Hidden(n) and type(n) == "number" then total, any = total + n, true end
	end
	local ok, c = pcall(CurrencyCount)
	if ok and type(c) == "number" then total, any = total + c, true end
	if not any then return nil end
	return total
end

---------------------------------------------------------------------------
-- The reminder on screen
---------------------------------------------------------------------------
local frame = CreateFrame("Button", "LootYourRealFrame", UIParent)
frame:SetSize(260, SIZE + 44)
frame:SetFrameStrata("HIGH")
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()

frame.glow = frame:CreateTexture(nil, "BACKGROUND")
frame.glow:SetTexture(GLOW)
frame.glow:SetBlendMode("ADD")
frame.glow:SetVertexColor(1, 0.82, 0.2)
frame.glow:SetPoint("CENTER", frame, "TOP", 0, -SIZE / 2)
frame.glow:SetSize(SIZE * 2.1, SIZE * 2.1)

frame.icon = frame:CreateTexture(nil, "ARTWORK")
frame.icon:SetTexture(ICON)
frame.icon:SetSize(SIZE, SIZE)
frame.icon:SetPoint("TOP", frame, "TOP", 0, 0)

frame.title = frame:CreateFontString(nil, "OVERLAY")
frame.title:SetFont(STANDARD_TEXT_FONT, 22, "OUTLINE")
frame.title:SetPoint("TOP", frame.icon, "BOTTOM", 0, -6)
frame.title:SetTextColor(1, 0.82, 0.2)
frame.title:SetText("LOOT YOUR REAL")

frame.boss = frame:CreateFontString(nil, "OVERLAY")
frame.boss:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
frame.boss:SetPoint("TOP", frame.title, "BOTTOM", 0, -3)
frame.boss:SetTextColor(1, 1, 1)

frame.hint = frame:CreateFontString(nil, "OVERLAY")
frame.hint:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
frame.hint:SetPoint("TOP", frame.boss, "BOTTOM", 0, -4)
frame.hint:SetTextColor(0.7, 0.7, 0.7)
frame.hint:Hide()
-- Only the small line under it takes clicks. The reminder sits in the middle of the screen, right where
-- you right-click a boss's corpse to loot it: the coin and the words let those clicks through (seen in
-- the log: a reminder "put away by hand" one second before its Real was looted).
frame.away = CreateFrame("Button", nil, frame)
frame.away:SetPoint("TOPLEFT", frame.hint, "TOPLEFT", -6, 3)
frame.away:SetPoint("BOTTOMRIGHT", frame.hint, "BOTTOMRIGHT", 6, -3)
frame.away:RegisterForClicks("RightButtonUp")
frame.away:Hide()

-- The Real's own picture: the item's, or the currency's once its number is known. Until the game has
-- it (it loads an item's picture on first ask), a plain coin stands in.
local function SetIcon()
	local tex
	local ask = C_Item and C_Item.GetItemIconByID
	if type(ask) == "function" then
		local ok, icon = pcall(ask, REAL_ITEM)
		if ok and icon and not Hidden(icon) then tex = icon end
	end
	if not tex and db and db.currency and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
		local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, db.currency)
		if ok and type(info) == "table" and not Hidden(info) and info.iconFileID and not Hidden(info.iconFileID) then tex = info.iconFileID end
	end
	if not tex and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then pcall(C_Item.RequestLoadItemDataByID, REAL_ITEM) end
	frame.icon:SetTexture(tex or ICON)
	LYR.iconIsReal = tex and true or false
end

local function ApplyLook()
	frame:SetScale(db.scale or 1)
end

local function Place()
	frame:ClearAllPoints()
	local p = db.point
	if p then
		frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	end
end

local phase = 0
frame:SetScript("OnUpdate", function(self, elapsed)
	phase = phase + elapsed
	local wave = 0.5 + 0.5 * math.sin(phase * 4.2)
	self.glow:SetAlpha(0.45 + 0.55 * wave)
	local grow = SIZE * (2.0 + 0.25 * wave)
	self.glow:SetSize(grow, grow)
	self.title:SetAlpha(0.75 + 0.25 * wave)
	-- the bounce (an option): the coin hops up and falls back, the glow with it
	local lift = (db and db.bounce) and BOUNCE * math.abs(math.sin(phase * 5.5)) or 0
	if lift ~= LYR.lift then
		LYR.lift = lift
		self.icon:SetPoint("TOP", self, "TOP", 0, lift)
		self.glow:SetPoint("CENTER", self, "TOP", 0, lift - SIZE / 2)
	end
	if testUntil and GetTime() >= testUntil then
		testUntil = nil
		LYR.Refresh()
	end
end)

function LYR.Refresh()
	if not db then return end
	local n = #pending
	local show = n > 0 or testUntil ~= nil or LYR.unlocked or LYR.optionsOpen
	if not show then frame:Hide() return end
	if n > 0 then
		local newest = pending[n]
		frame.boss:SetText(n == 1 and newest.name or (newest.name .. "  (+" .. (n - 1) .. " more)"))
		frame.hint:SetText("right-click here: put it away")
	elseif LYR.unlocked then
		frame.boss:SetText("drag me, then /lyr move")
		frame.hint:SetText("")
	elseif LYR.optionsOpen and not testUntil then
		frame.boss:SetText("the boss's name shows here")
		frame.hint:SetText("")
	else
		frame.boss:SetText("a test: it goes by itself")
		frame.hint:SetText("")
	end
	frame.hint:SetShown(n > 0)
	frame.away:SetShown(n > 0)
	frame:EnableMouse(LYR.unlocked and true or false) -- (only to be dragged; otherwise clicks go through it)
	frame:Show()
end

-- The sounds to choose from: the game's own, by its name for each where it has one, else by number.
local SOUNDS = {
	{key = "RAID",    name = "Raid warning",         kit = "RAID_WARNING",           id = 8959},
	{key = "AUCTION", name = "Auction house opens",  kit = "AUCTION_WINDOW_OPEN",    id = 5274},
	{key = "AUCTION2", name = "Auction house closes", kit = "AUCTION_WINDOW_CLOSE",  id = 5275},
	{key = "COINS",   name = "Gold coins",           kit = "LOOT_WINDOW_COIN_SOUND", id = 120},
	{key = "PURSE",   name = "Coin purse",           kit = "MONEY_FRAME_OPEN",       id = 891},
	{key = "QUEST",   name = "Quest complete",       kit = "IG_QUEST_LIST_COMPLETE", id = 878},
}
LYR.SOUNDS = SOUNDS
local function Tone()
	for i, s in ipairs(SOUNDS) do if s.key == db.tone then return s, i end end
	return SOUNDS[1], 1
end
local function Sound(always)
	if not db.sound and not always then return end
	local s = Tone()
	local id = type(SOUNDKIT) == "table" and type(SOUNDKIT[s.kit]) == "number" and SOUNDKIT[s.kit] or s.id
	if type(PlaySound) == "function" then pcall(PlaySound, id, "Master") end
end

---------------------------------------------------------------------------
-- Bosses and Reals
---------------------------------------------------------------------------
local function BossKey(id, name)
	if type(id) == "number" and not Hidden(id) then return "e" .. id end
	if type(name) == "string" and not Hidden(name) then return "n" .. name end
	return nil
end

-- Is this fight's name one of the listed bosses? The game does not always give the fight the boss's
-- full name (seen: the fight "Kirtonos" for Kirtonos the Herald, so the reminder came only once the
-- Real showed in the loot window). So a name also counts when its words are a run of words inside a
-- listed name, or the other way round. Nor does it always spell it the same (seen: the fight
-- "Ras Frostwhisperer" for Ras Frostwhisper), so one telling word in common is enough too: a word of
-- six letters or more that is not a title, where one spelling begins with the other and is at most
-- three letters longer ("black" is not Blackbreath).
local TITLES = {}
for w in ("ambassador archivist baron baroness cannon master doctor elder shaman emperor general golem grand " ..
	"crusader highlord instructor lorekeeper magister magistrate mother overlord postmaster prince pyroguard " ..
	"shade shadow hunter warchief unbound spirit matriarch blackmaw wardens dream avatar quartermaster " ..
	"captain commander guard guardian chief high priest priestess darkmaster"):gmatch("%a+") do TITLES[w] = true end
local bossWords, bossTelling
local function Words(name)
	return " " .. name:lower():gsub("[^%w' ]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") .. " "
end
local function OnList(name)
	if BOSSES[name] or db.extra[name] then return true end
	if #name < 5 then return false end
	if not bossWords then
		bossWords = {}
		bossTelling = {}
		for boss in pairs(BOSSES) do
			bossWords[#bossWords + 1] = Words(boss)
			for w in Words(boss):gmatch("[%w']+") do if #w >= 5 and not TITLES[w] then bossTelling[#bossTelling + 1] = w end end
		end
	end
	local mine = Words(name)
	for _, theirs in ipairs(bossWords) do
		if theirs:find(mine, 1, true) or mine:find(theirs, 1, true) then return true end
	end
	for w in mine:gmatch("[%w']+") do
		if #w >= 5 and not TITLES[w] then
			for _, t in ipairs(bossTelling) do
				if #w >= 6 and #t >= 6 and math.abs(#w - #t) <= 3 and (w:sub(1, #t) == t or t:sub(1, #w) == w) then return true end
			end
		end
	end
	return false
end

local unlisted -- the last boss that got no reminder for not being on the list: {name, at}
local function Killed(id, name)
	if not db or not InRealDungeon() then return end
	local key = BossKey(id, name)
	local shown = (type(name) == "string" and not Hidden(name)) and name or "a boss"
	if shown ~= "a boss" and not OnList(shown) and InListedDungeon() then
		if not unlisted or unlisted.name ~= shown then Log("killed " .. shown .. ": not a boss with a Real") end
		unlisted = {name = shown, at = GetTime()}
		return
	end
	if key then
		if db.skip[key] then Log("killed " .. shown .. ": told to skip it") return end
		for _, p in ipairs(pending) do if p.key == key then return end end -- (the game says a kill twice)
		local till = looted[key]
		if type(till) == "number" and time() < till then Log("killed " .. shown .. ": already killed today, no Real this time") return end
		-- One Real a boss a day for each character: the boss counts as done for today from this kill on,
		-- so killing it again today brings no reminder, whether or not the Real was picked up.
		looted[key] = ResetAt()
	end
	pending[#pending + 1] = {key = key, name = shown, at = GetTime()}
	Log("killed " .. shown .. ": reminder up (" .. #pending .. " waiting)")
	Sound()
	LYR.Refresh()
end

-- A Real was looted: one waiting boss is done (the one killed last). It can be noticed three ways (the
-- count going up, the loot window's Real being taken, the game's own "you receive" line), so one loot
-- within a moment counts once.
-- (The game says one loot several ways. The ways that name the Real, within a second of each other,
-- are one loot; and the count going up shortly after one of those is that same loot, not another.)
local saidAt, countDueUntil
local function Looted(how, byCount)
	local now = GetTime()
	if byCount then
		if countDueUntil and now < countDueUntil then countDueUntil = nil return end
	else
		if saidAt and now - saidAt < 1 then return end
		saidAt = now
		countDueUntil = now + 4
	end
	local id = Where()
	if id and not DUNGEONS[id] and not db.dungeons[id] then
		db.dungeons[id] = true -- (a dungeon that gives Reals: remembered from now on)
		Log("a Real looted in dungeon " .. id .. ": remembered")
	end
	local done = table.remove(pending)
	-- a Real with no listed boss waiting, shortly after a boss that is not on the list: the list
	-- misses that one, so it is remembered and reminds from now on
	if (not done or done.found) and unlisted and now - unlisted.at < LEARN_WITHIN then
		db.extra[unlisted.name] = true
		Log(unlisted.name .. " had a Real after all: remembered")
		unlisted = nil
	end
	if done then
		if done.key then looted[done.key] = ResetAt() end
		Log("Real looted (" .. how .. "): " .. done.name .. " done, " .. #pending .. " waiting")
	else
		Log("Real looted (" .. how .. "), nothing was waiting")
	end
	LYR.Refresh()
end

local function Recount()
	local n = Count()
	if n == nil then return end
	if carried ~= nil and n > carried then Looted("count " .. carried .. " -> " .. n, true) end
	carried = n
end

-- Is this the Real? (a loot slot's or a chat line's text: its name, or its item number in the link)
local function IsReal(text)
	if type(text) ~= "string" or Hidden(text) then return false end
	return (text:find(REAL_NAME, 1, true) or text:find("item:" .. REAL_ITEM, 1, true)) and true or false
end

-- The corpse you have open: whose is it? (You right-click a corpse to loot it, which also targets it.)
local function Readable(v) return type(v) == "string" and not Hidden(v) end
local function CorpseName()
	if type(UnitName) ~= "function" then return nil end
	local ok, name = pcall(UnitName, "target")
	if not ok or not Readable(name) then return nil end
	local ok2, dead = pcall(UnitIsDead, "target")
	if not ok2 or Hidden(dead) or not dead then return nil end
	-- where the game tells both, the window's loot must come from that very corpse
	if type(GetLootSourceInfo) == "function" and type(UnitGUID) == "function" then
		local ok3, guid = pcall(UnitGUID, "target")
		local ok4, source = pcall(GetLootSourceInfo, 1)
		if ok3 and ok4 and Readable(guid) and Readable(source) and guid ~= source then
			local mine = false
			for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
				local src = {pcall(GetLootSourceInfo, slot)}
				for i = 2, #src, 2 do if Readable(src[i]) and src[i] == guid then mine = true end end
			end
			if not mine then return nil end
		end
	end
	return name
end

-- A waiting boss's own corpse is open and there is no Real in it: it has none this time, so there is
-- nothing to remind of (seen in the log: Quartermaster Zigris, opened five times, never a Real).
local function NoRealHere()
	local name = CorpseName()
	if not name then return end
	for i = #pending, 1, -1 do
		local p = pending[i]
		if p.name == name then
			table.remove(pending, i)
			if p.key then looted[p.key] = ResetAt() end
			Log("no Real on " .. name .. "'s corpse: put away, " .. #pending .. " waiting")
			LYR.Refresh()
			return
		end
	end
end

-- The loot window: which of its slots hold a Real. Taking one of those is the loot.
local realSlots = {}
local function LootOpened()
	for k in pairs(realSlots) do realSlots[k] = nil end
	if type(GetNumLootItems) ~= "function" then return end
	local ok, n = pcall(GetNumLootItems)
	if not ok or type(n) ~= "number" or Hidden(n) then return end
	local seen = {}
	for slot = 1, n do
		local ok2, _, name, _, currencyID = pcall(GetLootSlotInfo, slot)
		local link
		if type(GetLootSlotLink) == "function" then local ok3, l = pcall(GetLootSlotLink, slot) if ok3 then link = l end end
		local shown = (type(name) == "string" and not Hidden(name)) and name or "?"
		if ok2 and (IsReal(name) or IsReal(link)) then
			realSlots[slot] = true
			if type(currencyID) == "number" and not Hidden(currencyID) and currencyID > 0 and db.currency ~= currencyID then
				db.currency = currencyID
				Log("the Real is currency " .. currencyID)
				if LYR.SetIcon and not LYR.iconIsReal then LYR.SetIcon() end
			end
			shown = shown .. "*"
		end
		seen[#seen + 1] = shown
	end
	if #pending == 0 then
		-- a Real lying in the loot window with no reminder up (a boss the list does not know): remind now
		if next(realSlots) ~= nil then
			pending[1] = {name = CorpseName() or "in the loot window", at = GetTime(), found = true}
			Log("a Real in the loot window with nothing waiting: reminder up (" .. table.concat(seen, ", ") .. ")")
			Sound()
			LYR.Refresh()
		end
		return
	end
	Log("loot window: " .. table.concat(seen, ", "))
	if next(realSlots) == nil and n > 0 then NoRealHere() end
end

local recountAt
local counter = CreateFrame("Frame")
counter:Hide()
counter:SetScript("OnUpdate", function(self)
	if recountAt and GetTime() >= recountAt then
		recountAt = nil
		self:Hide()
		local ok, err = pcall(Recount)
		if not ok then Log("count: " .. tostring(err)) end
	end
end)
local function RecountSoon()
	recountAt = GetTime() + RECOUNT_AFTER
	counter:Show()
end

-- right-click: done for today (it comes back tomorrow). Shift + right-click: this boss never has one.
frame.away:SetScript("OnClick", function()
	local done = table.remove(pending)
	if not done then return end
	if IsShiftKeyDown and IsShiftKeyDown() then
		if done.key then db.skip[done.key] = true end
		Log("skipped for good by hand: " .. done.name)
		Say(done.name .. ": I won't remind you about this boss again. /lyr reset brings it back.")
	else
		if done.key then looted[done.key] = ResetAt() end
		Log("put away by hand: " .. done.name)
	end
	LYR.Refresh()
end)
frame:SetScript("OnDragStart", function(self) if LYR.unlocked then self:StartMoving() end end)
frame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local a, _, b, x, y = self:GetPoint(1)
	db.point = {a, b, x, y}
end)

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
local handlers = {}
function handlers.ADDON_LOADED(name)
	if name ~= ADDON then return end
	LootYourRealDB = LootYourRealDB or {}
	db = LootYourRealDB
	db.log = db.log or {}
	-- boss -> the daily reset until which it is done, kept PER CHARACTER: each character gets one Real
	-- a boss a day. (It was one list for the whole account: what was in it goes to this character.)
	db.chars = db.chars or {}
	local who = "?"
	do
		local ok, name = pcall(UnitName, "player")
		local ok2, realm = pcall(GetRealmName)
		if ok and type(name) == "string" and not Hidden(name) then
			who = name .. "-" .. ((ok2 and type(realm) == "string" and not Hidden(realm)) and realm or "?")
		end
	end
	-- (The character's own number where the game gives it: on Forever a name comes back as its first
	-- word only and the realm empty, seen as "Tk-", which two of your characters could share. What
	-- was kept under the name goes to the number, once.)
	local ok3, guid = pcall(UnitGUID, "player")
	if ok3 and type(guid) == "string" and not Hidden(guid) and guid ~= "" then
		if not db.chars[guid] and db.chars[who] then db.chars[guid], db.chars[who] = db.chars[who], nil end
		who = guid
	end
	db.chars[who] = db.chars[who] or db.looted or {}
	db.looted = nil
	looted = db.chars[who]
	LYR.looted = looted
	db.skip = db.skip or {}         -- boss -> true: you said it has none
	db.extra = db.extra or {}       -- boss name -> true: not on the list, but it gave a Real
	db.dungeons = db.dungeons or {} -- dungeons where a Real was looted
	if db.sound == nil then db.sound = true end
	if db.stone == nil then db.stone = true end
	LYR.db = db
	Place()
	ApplyLook()
	SetIcon()
end
function handlers.GET_ITEM_INFO_RECEIVED(id)
	if db and not LYR.iconIsReal and (Hidden(id) or id == REAL_ITEM) then SetIcon() end
end
function handlers.PLAYER_ENTERING_WORLD()
	if not db then return end
	if not LYR.iconIsReal then SetIcon() end
	carried = Count()
	-- out of the dungeon: nothing is waiting any more
	if #pending > 0 and not InRealDungeon() then
		Log("left the dungeon with " .. #pending .. " waiting: cleared")
		for i = #pending, 1, -1 do pending[i] = nil end
	end
	LYR.Refresh()
end
function handlers.ENCOUNTER_END(id, name, _, _, success)
	if Hidden(success) then return end
	if success == 1 or success == true then Killed(id, name) end
end
function handlers.BOSS_KILL(id, name) Killed(id, name) end
handlers.BAG_UPDATE_DELAYED = function() if db then RecountSoon() end end
handlers.LOOT_CLOSED = function() if db then RecountSoon() end end
handlers.LOOT_OPENED = function() if db then LootOpened() end end
handlers.LOOT_READY = handlers.LOOT_OPENED
function handlers.LOOT_SLOT_CLEARED(slot)
	if not db or Hidden(slot) or not realSlots[slot] then return end
	realSlots[slot] = nil
	Looted("taken from the loot window")
	RecountSoon()
end
-- the game's own "You receive ..." line, for loot and for currency
local function Received(msg)
	if not db then return end
	if IsReal(msg) then Looted("the game said so") end
	RecountSoon()
end
handlers.CHAT_MSG_LOOT = Received
handlers.CHAT_MSG_CURRENCY = Received
function handlers.CURRENCY_DISPLAY_UPDATE(id, _, change)
	if not db then return end
	if db.currency and id == db.currency and type(change) == "number" and not Hidden(change) and change > 0 then
		Looted("currency +" .. change)
	end
	RecountSoon()
end

-- "Are you sure?" after you roll Need or Greed on a Corruptor's Scourgestone: answered yes (an option).
-- It never rolls for you, and every other item still asks.
function handlers.CONFIRM_LOOT_ROLL(rollID, rollType)
	if not db or not db.stone or Hidden(rollID) or Hidden(rollType) then return end
	local link = GetLootRollItemLink(rollID)
	if type(link) ~= "string" or Hidden(link) then return end
	if tonumber(link:match("item:(%d+)")) ~= STONE_ITEM then return end
	ConfirmLootRoll(rollID, rollType)
	-- only this roll's question is closed, whether the game put it up before or after this
	StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID)
	C_Timer.After(0, function() StaticPopup_Hide("CONFIRM_LOOT_ROLL", rollID) end)
	Log("said yes to the roll on a Corruptor's Scourgestone")
end

events:SetScript("OnEvent", function(_, event, ...)
	local fn = handlers[event]
	if not fn then return end
	local ok, err = pcall(fn, ...)
	if not ok then Log(event .. ": " .. tostring(err)) end
end)
-- (an event this game does not know cannot be registered: each on its own)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

LYR.SetIcon = SetIcon

---------------------------------------------------------------------------
-- The options: one small window (/lyr). While it is open the reminder shows, so its size and its
-- place can be seen as they are set.
---------------------------------------------------------------------------
local options
local function Words(parent, size, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_TEXT_FONT, size, "")
	fs:SetTextColor(r or 1, g or 1, b or 1)
	return fs
end
local function MakeButton(parent, label, width, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, 22)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.bg:SetColorTexture(0.22, 0.22, 0.27, 1)
	b.hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.hl:SetAllPoints(b)
	b.hl:SetColorTexture(1, 1, 1, 0.12)
	b.text = Words(b, 11, 1, 0.82, 0)
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.text:SetText(label)
	b:SetScript("OnClick", onClick)
	return b
end
local function MakeCheck(parent, label, get, set)
	local c = CreateFrame("Button", nil, parent)
	c:SetSize(250, 20)
	c.box = c:CreateTexture(nil, "BACKGROUND")
	c.box:SetSize(14, 14)
	c.box:SetPoint("LEFT", c, "LEFT", 2, 0)
	c.box:SetColorTexture(0.08, 0.08, 0.10, 1)
	c.mark = c:CreateTexture(nil, "ARTWORK")
	c.mark:SetSize(8, 8)
	c.mark:SetPoint("CENTER", c.box, "CENTER", 0, 0)
	c.mark:SetColorTexture(1, 0.82, 0, 1)
	c.text = Words(c, 11)
	c.text:SetPoint("LEFT", c.box, "RIGHT", 7, 0)
	c.text:SetText(label)
	c.Refresh = function() c.mark:SetShown(get() and true or false) end
	c:SetScript("OnClick", function() set(not get()) c.Refresh() end)
	return c
end
local function MakeSlider(parent, label, low, high, step, get, set, show)
	local h = CreateFrame("Frame", nil, parent)
	h:SetSize(250, 34)
	h.label = Words(h, 11)
	h.label:SetPoint("TOPLEFT", h, "TOPLEFT", 2, 0)
	h.label:SetText(label)
	h.value = Words(h, 11, 1, 0.82, 0)
	h.value:SetPoint("TOPRIGHT", h, "TOPRIGHT", -2, 0)
	local sl = CreateFrame("Slider", nil, h)
	sl:SetOrientation("HORIZONTAL")
	sl:SetSize(246, 14)
	sl:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 2, 2)
	sl.track = sl:CreateTexture(nil, "BACKGROUND")
	sl.track:SetPoint("LEFT", sl, "LEFT", 0, 0)
	sl.track:SetPoint("RIGHT", sl, "RIGHT", 0, 0)
	sl.track:SetHeight(4)
	sl.track:SetColorTexture(0.08, 0.08, 0.10, 1)
	local thumb = sl:CreateTexture(nil, "ARTWORK")
	thumb:SetSize(10, 14)
	thumb:SetColorTexture(1, 0.82, 0, 1)
	sl:SetThumbTexture(thumb)
	sl:SetMinMaxValues(low, high)
	sl:SetValueStep(step)
	if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
	sl:EnableMouse(true)
	sl:SetScript("OnValueChanged", function(_, v)
		if h.loading or type(v) ~= "number" then return end
		v = math.floor(v / step + 0.5) * step
		set(v)
		h.value:SetText(show(v))
	end)
	h.slider = sl
	h.Refresh = function()
		h.loading = true
		sl:SetValue(get())
		h.loading = false
		h.value:SetText(show(get()))
	end
	return h
end

local function BuildOptions()
	local f = CreateFrame("Frame", "LootYourRealOptions", UIParent)
	f:SetSize(274, 324)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
	f:SetFrameStrata("DIALOG")
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints(f)
	f.bg:SetColorTexture(0.05, 0.05, 0.07, 0.94)
	f.top = f:CreateTexture(nil, "BORDER")
	f.top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.top:SetHeight(26)
	f.top:SetColorTexture(0.14, 0.14, 0.18, 1)
	f.title = Words(f, 13, 1, 0.82, 0)
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -7)
	f.title:SetText("Loot Your Real")
	f.close = MakeButton(f, "x", 22, function() f:Hide() end)
	f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

	f.size = MakeSlider(f, "Size", 50, 250, 5,
		function() return math.floor((db.scale or 1) * 100 + 0.5) end,
		function(v) db.scale = v / 100 ApplyLook() end,
		function(v) return v .. "%" end)
	f.size:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -40)

	f.move = MakeButton(f, "Move it", 122, function()
		LYR.unlocked = not LYR.unlocked
		LYR.Refresh()
		f.move.text:SetText(LYR.unlocked and "Lock it" or "Move it")
	end)
	f.move:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -86)
	f.back = MakeButton(f, "Back to the middle", 122, function() db.point = nil Place() end)
	f.back:SetPoint("LEFT", f.move, "RIGHT", 6, 0)

	-- which sound: one button, each click is the next one and plays it (only there while the sound is on)
	local function ToneLabel() f.tone.text:SetText("Sound: " .. Tone().name .. "  >") end
	f.sound = MakeCheck(f, "Sound when it comes up", function() return db.sound end, function(v)
		db.sound = v and true or false
		f.tone:SetShown(db.sound)
	end)
	f.sound:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -144)
	f.bounce = MakeCheck(f, "Bounce the coin", function() return db.bounce end, function(v) db.bounce = v and true or false end)
	f.bounce:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -120)
	f.tone = MakeButton(f, "", 250, function()
		local _, i = Tone()
		db.tone = SOUNDS[i % #SOUNDS + 1].key
		ToneLabel()
		Sound(true)
	end)
	f.tone:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -170)

	f.note = Words(f, 10, 0.62, 0.62, 0.68)
	f.note:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -202)
	f.note:SetWidth(250)
	f.note:SetJustifyH("LEFT")
	f.note:SetText("Right-click the small line under the reminder to put it away for today. Shift + right-click: that boss never has a Real.")

	-- its own part of the window: loot rolls
	f.line = f:CreateTexture(nil, "ARTWORK")
	f.line:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -248)
	f.line:SetSize(250, 1)
	f.line:SetColorTexture(0.3, 0.3, 0.36, 1)
	f.rolls = Words(f, 12, 1, 0.82, 0)
	f.rolls:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -256)
	f.rolls:SetText("Loot rolls")
	f.stone = MakeCheck(f, "Auto-yes: Corruptor's Scourgestone", function() return db.stone end, function(v) db.stone = v and true or false end)
	f.stone:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -272)
	f.stoneNote = Words(f, 10, 0.62, 0.62, 0.68)
	f.stoneNote:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -296)
	f.stoneNote:SetWidth(250)
	f.stoneNote:SetJustifyH("LEFT")
	f.stoneNote:SetText("Skips \"are you sure\" after you pick Need or Greed. You still roll yourself.")

	f:SetScript("OnShow", function()
		f.size.Refresh() f.sound.Refresh() f.bounce.Refresh() f.stone.Refresh()
		ToneLabel() f.tone:SetShown(db.sound and true or false)
		f.move.text:SetText(LYR.unlocked and "Lock it" or "Move it")
		LYR.optionsOpen = true
		LYR.Refresh()
	end)
	f:SetScript("OnHide", function()
		LYR.optionsOpen = nil
		LYR.unlocked = nil
		LYR.Refresh()
	end)
	if UISpecialFrames then table.insert(UISpecialFrames, "LootYourRealOptions") end -- (Escape closes it)
	f:Hide()
	return f
end
function LYR.ToggleOptions()
	if not options then options = BuildOptions() LYR.options = options end
	if options:IsShown() then options:Hide() else options:Show() end
end

---------------------------------------------------------------------------
-- /lyr
---------------------------------------------------------------------------
SLASH_LOOTYOURREAL1 = "/lyr"
SLASH_LOOTYOURREAL2 = "/lootyourreal"
SlashCmdList["LOOTYOURREAL"] = function(msg)
	if not db then return end
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "" or msg == "options" or msg == "config" then
		LYR.ToggleOptions()
	elseif msg == "test" then
		testUntil = GetTime() + 6
		Sound()
		LYR.Refresh()
	elseif msg == "move" or msg == "lock" or msg == "unlock" then
		LYR.unlocked = not LYR.unlocked
		LYR.Refresh()
		Say(LYR.unlocked and "unlocked. Drag it, then type /lyr move again." or "locked.")
	elseif msg == "sound" then
		db.sound = not db.sound
		Say("sound " .. (db.sound and "on." or "off."))
	elseif msg == "bounce" then
		db.bounce = not db.bounce
		Say("bounce " .. (db.bounce and "on." or "off."))
	elseif msg == "stone" then
		db.stone = not db.stone
		if options and options:IsShown() then options.stone.Refresh() end
		Say("automatic yes for Corruptor's Scourgestones " .. (db.stone and "on." or "off."))
	elseif msg == "reset" then
		db.point = nil
		for k in pairs(db.skip) do db.skip[k] = nil end
		Place()
		Say("back in the middle, and no boss is skipped any more.")
	else
		local n = Count()
		Say((n and ("you carry " .. n .. " Reals. ") or "") .. "/lyr for the options, /lyr test, /lyr move, /lyr sound, /lyr bounce, /lyr stone, /lyr reset.")
	end
end

-- for the tests
LYR.frame, LYR.events, LYR.counter, LYR.pending = frame, events, counter, pending
