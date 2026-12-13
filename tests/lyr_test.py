import sys
from lupa import lua51 as L
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.globals().SRC = open(sys.argv[1], encoding='utf-8').read()
lua.execute(r'''
local now = 1000
function GetTime() return now end
function advance(s) now = now + s end
function date() return "t" end
function time() return 5000000 + math.floor(now) end
function issecretvalue(v) return v == SECRET end
SECRET = {}
STANDARD_TEXT_FONT = "f"
SlashCmdList = {}
said, sounds = {}, 0
function print(...) said[#said + 1] = table.concat({...}, " ") end
function PlaySound(id) sounds = sounds + 1 lastSound = id end
local function obj()
  local o = {shown = true, scripts = {}, events = {}}
  return setmetatable(o, {__index = function(t, k)
    if k == "Show" then return function(s) local was = s.shown s.shown = true if not was and s.scripts.OnShow then s.scripts.OnShow(s) end end end
    if k == "Hide" then return function(s) local was = s.shown s.shown = false if was and s.scripts.OnHide then s.scripts.OnHide(s) end end end
    if k == "IsShown" then return function(s) return s.shown end end
    if k == "SetScale" then return function(s, v) s.scale = v end end
    if k == "SetTexture" then return function(s, v) s.tex = v end end
    if k == "SetValue" then return function(s, v) s.value = v if s.scripts.OnValueChanged then s.scripts.OnValueChanged(s, v) end end end
    if k == "SetShown" then return function(s, v) assert(type(v) == "boolean", "SetShown wants true or false") s.shown = v end end
    if k == "SetText" then return function(s, x) s.text = x end end
    if k == "SetScript" then return function(s, n, f) s.scripts[n] = f end end
    if k == "RegisterEvent" then return function(s, e) s.events[e] = true end end
    if k == "CreateTexture" or k == "CreateFontString" then return function() return obj() end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 10, 20 end end
    if k == "EnableMouse" then return function(s, v) s.mouse = v end end
    return function() end
  end})
end
UIParent = obj()
function CreateFrame() return obj() end
inst, instName, instKind = 229, "Blackrock Spire", "raid"
function GetInstanceInfo() return instName, instKind, 1, "", 10, 0, false, inst end
reals = 4
realIcon = nil
UISpecialFrames = {}
C_Item = {GetItemCount = function(id) assert(id == 226404) return reals end,
  GetItemIconByID = function(id) assert(id == 226404) return realIcon end,
  RequestLoadItemDataByID = function() asked = true end}
C_DateAndTime = {GetSecondsUntilDailyReset = function() return 3600 end}
shift = false
function IsShiftKeyDown() return shift end
loot = {}
target, targetDead = nil, false
player = "Tester"
function UnitName(u) if u == "player" then return player end assert(u == "target") return target end
function GetRealmName() return "Realm" end
function UnitIsDead(u) return targetDead end
function GetNumLootItems() return #loot end
function GetLootSlotInfo(i) return "icon", loot[i][1], 1, loot[i][2] end
function GetLootSlotLink(i) return loot[i][3] end
currencies = {}
C_CurrencyInfo = {
  GetCurrencyListSize = function() return #currencies end,
  GetCurrencyListInfo = function(i) return currencies[i] end,
  GetCurrencyInfo = function(id) for _, c in ipairs(currencies) do if c.id == id then return c end end end,
}
local f = assert(loadstring(SRC, "LootYourReal.lua")) f("LootYourReal")
local A = LootYourReal
local function ev(...) A.events.scripts.OnEvent(A.events, ...) end
local function tick(sec) for i = 1, math.floor(sec / 0.1 + 0.5) do advance(0.1)
  if A.counter.shown then A.counter.scripts.OnUpdate(A.counter, 0.1) end
  if A.frame.shown then A.frame.scripts.OnUpdate(A.frame, 0.1) end end end
for _, e in ipairs({"ADDON_LOADED", "ENCOUNTER_END", "BOSS_KILL", "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD"}) do assert(A.events.events[e], "not listening to "..e) end

ev("ADDON_LOADED", "Other") assert(not A.db)
ev("ADDON_LOADED", "LootYourReal") assert(A.db and LootYourRealDB.sound == true)
ev("PLAYER_ENTERING_WORLD")
assert(not A.frame.shown, "nothing to remind of yet")

-- a wipe is not a kill
ev("ENCOUNTER_END", 276, "Pyroguard Emberseer", 1, 10, 0) tick(0.5)
assert(not A.frame.shown, "a wipe must not remind")
-- THE BOSS DIES: the reminder comes up, with its sound, and stays
ev("ENCOUNTER_END", 276, "Pyroguard Emberseer", 1, 10, 1) tick(0.5)
assert(A.frame.shown and A.frame.boss.text == "Pyroguard Emberseer" and sounds == 1, "the reminder should come up: "..tostring(A.frame.boss.text))
ev("BOSS_KILL", 276, "Pyroguard Emberseer") tick(0.5)
assert(#A.pending == 1 and sounds == 1, "the game saying the kill twice is one reminder")
tick(120) assert(A.frame.shown, "it stays until you loot")
assert(A.frame.mouse == false and A.frame.away.shown and A.frame.scripts.OnClick == nil, "the coin lets clicks through (you loot corpses there); only the small line takes them")
-- other loot goes into your bags: still waiting
ev("BAG_UPDATE_DELAYED") tick(1) assert(A.frame.shown, "other loot is not the Real")
-- YOU LOOT THE REAL: gone
reals = 5 ev("BAG_UPDATE_DELAYED") tick(1)
assert(not A.frame.shown and #A.pending == 0, "the Real is in your bags: the reminder goes")
-- the same boss again today: no reminder
ev("ENCOUNTER_END", 276, "Pyroguard Emberseer", 1, 10, 1) tick(0.5)
assert(not A.frame.shown, "already looted today")
-- after the daily reset it reminds again
advance(3700)
ev("ENCOUNTER_END", 276, "Pyroguard Emberseer", 1, 10, 1) tick(0.5)
assert(A.frame.shown, "a new day: it reminds again")
reals = 6 ev("CHAT_MSG_LOOT", "x") tick(1) assert(not A.frame.shown)

-- two bosses waiting: the newest is named, with the count; each Real takes one off
ev("ENCOUNTER_END", 278, "Warchief Rend Blackhand", 1, 10, 1) ev("ENCOUNTER_END", 279, "The Beast", 1, 10, 1) tick(0.5)
assert(A.frame.boss.text == "The Beast  (+1 more)", tostring(A.frame.boss.text))
reals = 7 ev("BAG_UPDATE_DELAYED") tick(1)
assert(A.frame.shown and A.frame.boss.text == "Warchief Rend Blackhand", "one Real, one boss done: "..tostring(A.frame.boss.text))
-- SHIFT + RIGHT-CLICK: this boss never has one. Gone, and never again for that boss
shift = true A.frame.away.scripts.OnClick(A.frame.away) shift = false
assert(not A.frame.shown and LootYourRealDB.skip.e278 == true)
advance(90000) ev("ENCOUNTER_END", 278, "Warchief Rend Blackhand", 1, 10, 1) tick(0.5)
assert(not A.frame.shown, "a skipped boss stays skipped")

-- the game hides the boss's name or number: still a reminder, no error
ev("ENCOUNTER_END", SECRET, SECRET, 1, 10, 1) tick(0.5)
assert(A.frame.shown and A.frame.boss.text == "a boss", tostring(A.frame.boss.text))
ev("ENCOUNTER_END", 300, "X", 1, 10, SECRET) tick(0.5)
reals = SECRET ev("BAG_UPDATE_DELAYED") tick(1) assert(A.frame.shown, "a hidden count changes nothing")
reals = 8 ev("BAG_UPDATE_DELAYED") tick(1) assert(not A.frame.shown)

-- ON FOREVER THE REAL IS A CURRENCY: it never shows in your bags. Taking it from the loot window is the loot...
ev("ENCOUNTER_END", 281, "Golem Lord Argelmach", 1, 10, 1) tick(0.5) assert(A.frame.shown)
loot = {{"Some Sword", nil, "|Hitem:123|h[Some Sword]|h"}, {"Tarnished Undermine Real", 3350, "|Hcurrency:3350|h[Tarnished Undermine Real]|h"}}
ev("LOOT_OPENED") tick(0.2)
assert(LootYourRealDB.currency == 3350, "the Real's currency number should be learned from the loot window")
ev("LOOT_SLOT_CLEARED", 1) tick(0.5) assert(A.frame.shown, "taking the sword is not taking the Real")
ev("LOOT_SLOT_CLEARED", 2) tick(0.5)
assert(not A.frame.shown and #A.pending == 0, "the Real taken from the loot window: the reminder goes")
ev("CHAT_MSG_CURRENCY", "You receive currency: [Tarnished Undermine Real].") ev("CURRENCY_DISPLAY_UPDATE", 3350, 9, 1) tick(1)
assert(#A.pending == 0, "the same loot said three ways is one loot")
-- ... and so is the game's own line, or the currency going up, when no loot window was seen (auto loot)
advance(5)
ev("ENCOUNTER_END", 282, "Overlord Wyrmthalak", 1, 10, 1) tick(0.5) assert(A.frame.shown)
ev("CHAT_MSG_CURRENCY", "You receive currency: [Tarnished Undermine Real] x3.") tick(0.5)
assert(not A.frame.shown, "the game's own line should take the reminder away")
advance(5)
ev("ENCOUNTER_END", 283, "Mother Smolderweb", 1, 10, 1) tick(0.5)
ev("CURRENCY_DISPLAY_UPDATE", 3350, 13, 1) tick(0.5) assert(not A.frame.shown, "the currency going up")
advance(5)
-- ... or its count in your currency list going up
currencies = {{id = 3350, name = "Tarnished Undermine Real", quantity = 13}}
ev("PLAYER_ENTERING_WORLD")
ev("ENCOUNTER_END", 284, "Urok Doomhowl", 1, 10, 1) tick(0.5) assert(A.frame.shown)
currencies[1].quantity = 14 ev("BAG_UPDATE_DELAYED") tick(1) assert(not A.frame.shown, "the currency count going up")
advance(5)
-- RIGHT-CLICK: put away for today; it reminds again tomorrow
ev("ENCOUNTER_END", 285, "War Master Voone", 1, 10, 1) tick(0.5)
A.frame.away.scripts.OnClick(A.frame.away) assert(not A.frame.shown and not LootYourRealDB.skip.e285, "a plain right-click only puts it away")
ev("ENCOUNTER_END", 285, "War Master Voone", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "not again today")
advance(3700) ev("ENCOUNTER_END", 285, "War Master Voone", 1, 10, 1) tick(0.5) assert(A.frame.shown, "but again tomorrow")
A.frame.away.scripts.OnClick(A.frame.away)
currencies = {} LootYourRealDB.currency = nil ev("PLAYER_ENTERING_WORLD")

-- A BOSS WITH NO REAL: its own corpse is opened and there is none in it: the reminder goes by itself
advance(90000)
ev("ENCOUNTER_END", 287, "Highlord Omokk", 1, 10, 1) tick(0.5) assert(A.frame.shown)
loot = {{"Plans: Annihilator", nil, "|Hitem:1|h[Plans: Annihilator]|h"}}
target, targetDead = "Blackhand Veteran", true ev("LOOT_OPENED") tick(0.2)
assert(A.frame.shown, "another corpse without a Real says nothing about the boss")
target, targetDead = "Highlord Omokk", false ev("LOOT_OPENED") tick(0.2)
assert(A.frame.shown, "a living namesake is not the corpse")
target = SECRET targetDead = true ev("LOOT_OPENED") tick(0.2)
assert(A.frame.shown, "a hidden name changes nothing")
target, targetDead = "Highlord Omokk", true ev("LOOT_READY") ev("LOOT_OPENED") tick(0.2)
assert(not A.frame.shown and #A.pending == 0, "the boss's own corpse has no Real: the reminder goes")
ev("ENCOUNTER_END", 287, "Highlord Omokk", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "and not again today")
-- its corpse with the Real in it: the reminder stays until the Real is taken
ev("ENCOUNTER_END", 286, "Halycon", 1, 10, 1) tick(0.5)
loot = {{"Ironweave Bracers", nil, "x"}, {"Tarnished Undermine Real", 3350, "|Hcurrency:3350|h[Tarnished Undermine Real]|h"}}
target = "Halycon" ev("LOOT_OPENED") tick(0.2) assert(A.frame.shown, "the Real is there: keep reminding")
ev("LOOT_SLOT_CLEARED", 2) tick(0.5) assert(not A.frame.shown)
target, targetDead, loot = nil, false, {} LootYourRealDB.currency = nil advance(5)

-- THE LIST: a boss that holds no Real on Forever brings no reminder at all
ev("ENCOUNTER_END", 272, "Quartermaster Zigris", 1, 10, 1) ev("BOSS_KILL", 272, "Quartermaster Zigris") tick(0.5)
assert(not A.frame.shown and #A.pending == 0, "Zigris is not on the list: no reminder")
loot = {{"Plans: Annihilator", nil, "x"}} target, targetDead = "Quartermaster Zigris", true ev("LOOT_OPENED") tick(0.2)
assert(not A.frame.shown)
-- a name the game gives the fight instead of the boss still reminds
ev("ENCOUNTER_END", 449, "Balnazzar", 1, 10, 1) tick(0.5) assert(A.frame.shown, "Balnazzar is Dathrohan's fight")
A.frame.away.scripts.OnClick(A.frame.away)
-- a fight named by the boss's first name only (seen in game: "Kirtonos" for Kirtonos the Herald) reminds at once
advance(5)
ev("ENCOUNTER_END", 451, "Kirtonos", 1, 10, 1) tick(0.5) assert(A.frame.shown and #A.pending == 1, "a shortened name is still the listed boss")
A.frame.away.scripts.OnClick(A.frame.away)
ev("ENCOUNTER_END", 452, "Gandling", 1, 10, 1) tick(0.5) assert(A.frame.shown, "the last word of the name too")
A.frame.away.scripts.OnClick(A.frame.away)
ev("ENCOUNTER_END", 454, "Ras Frostwhisperer", 1, 10, 1) tick(0.5) assert(A.frame.shown, "spelled a little differently (seen in game)")
A.frame.away.scripts.OnClick(A.frame.away)
ev("ENCOUNTER_END", 455, "Lord Somebody", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "a title in common is not a name in common")
ev("ENCOUNTER_END", 456, "Black Guard Swordsmith", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "black is not Blackbreath")
ev("ENCOUNTER_END", 453, "The", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "a scrap of a name is nobody")
-- SHOULD THE LIST MISS ONE: its Real in the loot window brings the reminder up, and the boss is learned
advance(5)
ev("ENCOUNTER_END", 777, "Somebody New", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "not on the list")
loot = {{"Tarnished Undermine Real", 3350, "|Hcurrency:3350|h[Tarnished Undermine Real]|h"}}
target, targetDead = "Somebody New", true ev("LOOT_OPENED") ev("LOOT_READY") tick(0.2)
assert(A.frame.shown and #A.pending == 1 and A.frame.boss.text == "Somebody New", "a Real in the window: remind now")
ev("LOOT_SLOT_CLEARED", 1) tick(0.5)
assert(not A.frame.shown and LootYourRealDB.extra["Somebody New"] == true, "taken, and the boss is remembered")
advance(5) ev("ENCOUNTER_END", 777, "Somebody New", 1, 10, 1) tick(0.5) assert(A.frame.shown, "it reminds from now on")
A.frame.away.scripts.OnClick(A.frame.away)
target, targetDead, loot = nil, false, {} LootYourRealDB.currency = nil advance(5)
-- Sunken Temple is one of the dungeons
local was = inst inst = 109
ev("ENCOUNTER_END", 488, "Jammal'an the Prophet", 1, 10, 1) tick(0.5) assert(A.frame.shown, "Sunken Temple")
A.frame.away.scripts.OnClick(A.frame.away) inst = was

-- leaving the dungeon with one waiting: cleared
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) tick(0.5) assert(A.frame.shown)
instKind, inst, instName = "none", 0, "Burning Steppes" ev("PLAYER_ENTERING_WORLD") tick(0.5)
assert(not A.frame.shown and #A.pending == 0, "out of the dungeon nothing is waiting")

-- ONE REAL A BOSS A DAY FOR EACH CHARACTER: the same boss again today brings nothing, looted or not
instKind, inst, instName = "party", 229, "Blackrock Spire"
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) ev("BOSS_KILL", 280, "General Drakkisath") tick(0.5)
assert(not A.frame.shown and #A.pending == 0, "killed once today already: no reminder the second time")
-- another character of yours has its own day
player = "Alt" ev("ADDON_LOADED", "LootYourReal")
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) tick(0.5) assert(A.frame.shown, "another character is still reminded")
A.frame.away.scripts.OnClick(A.frame.away) tick(0.5)
player = "Tester" ev("ADDON_LOADED", "LootYourReal")
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "back on the first one: still done today")
assert(LootYourRealDB.looted == nil and LootYourRealDB.chars["Tester-Realm"] and LootYourRealDB.chars["Alt-Realm"], "kept per character")
-- where the game gives the character's own number, that is the key, and what was kept under the name moves to it
function UnitGUID(u) if u == "player" then return "Player-1-" .. player end end
ev("ADDON_LOADED", "LootYourReal")
assert(LootYourRealDB.chars["Player-1-Tester"] and not LootYourRealDB.chars["Tester-Realm"], "moved to the character's number")
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) tick(0.5) assert(not A.frame.shown, "and still done today")
-- after the daily reset it reminds again
advance(3700)
ev("ENCOUNTER_END", 280, "General Drakkisath", 1, 10, 1) tick(0.5) assert(A.frame.shown, "a new day: reminded again")
A.frame.away.scripts.OnClick(A.frame.away) tick(0.5)
instKind, inst, instName = "none", 0, "Burning Steppes" ev("PLAYER_ENTERING_WORLD") tick(0.5)

-- a dungeon without Reals: no reminder
instKind, inst, instName = "party", 36, "Deadmines"
ev("ENCOUNTER_END", 90, "Edwin VanCleef", 1, 5, 1) tick(0.5) assert(not A.frame.shown, "not a Real dungeon")
-- ... unless you ever loot a Real there: then it is remembered
reals = 9 ev("BAG_UPDATE_DELAYED") tick(1)
assert(LootYourRealDB.dungeons[36] == true, "a dungeon that gave a Real is remembered")
ev("ENCOUNTER_END", 91, "Cookie", 1, 5, 1) tick(0.5) assert(A.frame.shown, "and reminds from then on")
reals = 10 ev("BAG_UPDATE_DELAYED") tick(1)
-- the two new dungeons are known by name
instKind, inst, instName = "party", 99999, "Blackmaw Hold"
ev("ENCOUNTER_END", 500, "Withermaw", 1, 5, 1) tick(0.5) assert(A.frame.shown, "Blackmaw Hold by its name")
reals = 11 ev("BAG_UPDATE_DELAYED") tick(1) assert(not A.frame.shown)

-- /lyr
SlashCmdList.LOOTYOURREAL("test") assert(A.frame.shown and A.frame.boss.text:find("test"))
tick(7) assert(not A.frame.shown, "the test goes by itself")
SlashCmdList.LOOTYOURREAL("move") assert(A.unlocked and A.frame.shown)
A.frame.scripts.OnDragStop(A.frame) assert(LootYourRealDB.point[3] == 10)
SlashCmdList.LOOTYOURREAL("move") assert(not A.unlocked and not A.frame.shown)
local s0 = sounds
SlashCmdList.LOOTYOURREAL("sound") assert(LootYourRealDB.sound == false)
ev("ENCOUNTER_END", 501, "Varrox Bleakhoof", 1, 5, 1) tick(0.5) assert(A.frame.shown and sounds == s0, "sound off: no sound")
SlashCmdList.LOOTYOURREAL("reset") assert(LootYourRealDB.point == nil and next(LootYourRealDB.skip) == nil)
SlashCmdList.LOOTYOURREAL("help") assert(said[#said]:find("you carry 11 Reals"), said[#said])
A.frame.away.scripts.OnClick(A.frame.away) tick(0.5) assert(not A.frame.shown)

-- THE REAL'S OWN PICTURE: a coin stands in until the game has it, then the Real's is used
assert(A.frame.icon.tex == "Interface\\Icons\\INV_Misc_Coin_17" and asked, "a coin until the Real's picture is known, and the game asked for it")
realIcon = 4638724 ev("GET_ITEM_INFO_RECEIVED", 226404)
assert(A.frame.icon.tex == 4638724 and A.iconIsReal, "the Real's own picture: "..tostring(A.frame.icon.tex))

-- THE OPTIONS: /lyr opens a small window; the reminder shows while it is open
SlashCmdList.LOOTYOURREAL("")
local O = A.options
assert(O and O.shown and A.frame.shown and UISpecialFrames[1] == "LootYourRealOptions", "the options open, with the reminder to look at")
assert(O.size.value.text == "100%")
O.size.slider:SetValue(152) assert(LootYourRealDB.scale == 1.5 and A.frame.scale == 1.5 and O.size.value.text == "150%", "the size slider, in steps of 5")
O.move.scripts.OnClick(O.move) assert(A.unlocked and O.move.text.text == "Lock it")
A.frame.scripts.OnDragStop(A.frame) assert(LootYourRealDB.point[3] == 10)
O.back.scripts.OnClick(O.back) assert(LootYourRealDB.point == nil, "back to the middle")
assert(O.sound.mark.shown == false and not O.tone.shown, "sound off: no choice of sound shown")
O.sound.scripts.OnClick(O.sound) assert(LootYourRealDB.sound == true and O.sound.mark.shown == true and O.tone.shown)
-- which sound: each click is the next one, played at once; the reminder then uses it
assert(O.tone.text.text == "Sound: Raid warning  >", tostring(O.tone.text.text))
local s1 = sounds
O.tone.scripts.OnClick(O.tone)
assert(LootYourRealDB.tone == "AUCTION" and sounds == s1 + 1 and lastSound == 5274 and O.tone.text.text == "Sound: Auction house opens  >")
SlashCmdList.LOOTYOURREAL("test") assert(lastSound == 5274, "the reminder plays the chosen sound")
SOUNDKIT = {LOOT_WINDOW_COIN_SOUND = 4242}
LootYourRealDB.tone = "COINS" SlashCmdList.LOOTYOURREAL("test") assert(lastSound == 4242, "the game's own number for it wins")
SOUNDKIT = nil
for i = 1, 10 do O.tone.scripts.OnClick(O.tone) end assert(LootYourRealDB.tone, "it goes round")
LootYourRealDB.tone = "GONE" SlashCmdList.LOOTYOURREAL("test") assert(lastSound == 8959, "an unknown choice is the raid warning")
LootYourRealDB.tone = nil tick(7)
-- the bounce: off until ticked; then the coin leaves its place, and comes back when unticked
assert(not LootYourRealDB.bounce and O.bounce.mark.shown == false and (A.lift or 0) == 0, "no bounce unless asked")
O.bounce.scripts.OnClick(O.bounce) assert(LootYourRealDB.bounce == true and O.bounce.mark.shown == true)
local top = 0 for i = 1, 20 do A.frame.scripts.OnUpdate(A.frame, 0.03) if A.lift > top then top = A.lift end assert(A.lift >= 0 and A.lift <= 22) end
assert(top > 10, "the coin hops: " .. top)
O.bounce.scripts.OnClick(O.bounce) A.frame.scripts.OnUpdate(A.frame, 0.03) assert(LootYourRealDB.bounce == false and A.lift == 0, "unticked: still again")
SlashCmdList.LOOTYOURREAL("bounce") assert(LootYourRealDB.bounce == true) SlashCmdList.LOOTYOURREAL("bounce") assert(LootYourRealDB.bounce == false)
SlashCmdList.LOOTYOURREAL("") tick(0.3)
assert(not O.shown and not A.frame.shown and not A.unlocked, "closing the options: the reminder goes, locked")
SlashCmdList.LOOTYOURREAL("options") assert(O.shown and O.size.value.text == "150%") O:Hide()
-- the automatic yes: only for a Corruptor's Scourgestone, only while it is on
local rolls = {[1] = "|Hitem:12843::|h[Corruptor's Scourgestone]|h", [2] = "|Hitem:12840::|h[Minion's Scourgestone]|h", [3] = "|Hitem:128430::|h[x]|h"}
local yes, closed = {}, {}
function GetLootRollItemLink(id) return rolls[id] end
function ConfirmLootRoll(id, kind) yes[#yes + 1] = id .. ":" .. kind end
function StaticPopup_Hide(which, id) closed[#closed + 1] = which .. ":" .. tostring(id) end
C_Timer = {After = function(_, fn) fn() end}
assert(LootYourRealDB.stone == true, "on unless turned off")
ev("CONFIRM_LOOT_ROLL", 1, 1) ev("CONFIRM_LOOT_ROLL", 1, 2)
for _, id in ipairs({2, 3, 9, SECRET}) do ev("CONFIRM_LOOT_ROLL", id, 1) end
assert(table.concat(yes, ",") == "1:1,1:2", "only the stone: " .. table.concat(yes, ","))
for _, c in ipairs(closed) do assert(c == "CONFIRM_LOOT_ROLL:1", c) end
O:Show() assert(O.stone.mark.shown == true) O.stone.scripts.OnClick(O.stone) assert(LootYourRealDB.stone == false and O.stone.mark.shown == false)
ev("CONFIRM_LOOT_ROLL", 1, 1) assert(#yes == 2, "off: the game asks")
SlashCmdList.LOOTYOURREAL("stone") assert(LootYourRealDB.stone == true and O.stone.mark.shown == true) O:Hide()
for _, l in ipairs(A.db.log) do io.write(l, "\n") end
io.write("LYR OK\n")
''')
