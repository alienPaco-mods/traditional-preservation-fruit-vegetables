-- Checks egg pasta (TraditionalPreservationFruitVegetablesPasta.lua and the script): the recipes take 10 uses of flour
-- and 2 eggs, dried pasta comes off the frame as a vanilla Pasta holding a sixth of its food, and old Dried Pasta
-- carried turns into one. Run from the mod folder: luajit tests/test_pasta.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
H.installModData()
H.installEvents()
getText = function(key) return key end

dofile("42/media/lua/shared/TraditionalPreservationFruitVegetables.lua")
local M = TraditionalPreservationFruitVegetables
local BulkBags = require "TraditionalPreservationCore/BulkBags"

-- The food values a portion holds, as vanilla's script numbers (hunger in game units: -60 is -0.6).
local PASTA = { hunger = -0.6, thirst = 0.6, unhappy = 40, calories = 3360, carbohydrates = 656, proteins = 112, lipids = 16 }
local PORTION = {}
for key, value in pairs(PASTA) do PORTION[key] = value / 6 end

local FIELDS = { getHungChange = "hunger", getThirstChangeUnmodified = "thirst", getUnhappyChangeUnmodified = "unhappy",
    getCalories = "calories", getCarbohydrates = "carbohydrates", getProteins = "proteins", getLipids = "lipids" }
local SETTERS = { setHungChange = "hunger", setThirstChange = "thirst", setUnhappyChange = "unhappy",
    setCalories = "calories", setCarbohydrates = "carbohydrates", setProteins = "proteins", setLipids = "lipids" }

local function food(fullType, values, base)
    local self = { fullType = fullType, base = base }
    for key, value in pairs(values) do self[key] = value end
    for get, key in pairs(FIELDS) do self[get] = function(s) return s[key] or 0 end end
    for set, key in pairs(SETTERS) do self[set] = function(s, x) s[key] = x end end
    for _, value in ipairs(BulkBags.VALUES) do
        self[value[1]] = self[value[1]] or function() return 0 end
        self[value[2]] = self[value[2]] or function() end
    end
    function self:getFullType() return self.fullType end
    function self:getBaseHunger() return self.base end
    function self:getCurrentUses() return math.floor(math.abs(self.hunger) * 100 + 0.5) end
    function self:getContainer() return self.container end
    function self:getItemContainer() return nil end
    return self
end

local function inventory()
    local self = { items = {} }
    function self:AddItem(fullType)
        local item
        if type(fullType) == "table" then item = fullType
        elseif fullType == M.PASTA then item = food(fullType, PASTA, PASTA.hunger)
        elseif fullType == M.DRIED_PASTA then item = food(fullType, PORTION, PORTION.hunger)
        else item = food(fullType, {}, 0) end
        item.container = self
        item.getWorldItem = function() return nil end
        table.insert(self.items, item)
        return item
    end
    function self:Remove(item) for i, it in ipairs(self.items) do if it == item then table.remove(self.items, i) end end end
    function self:getAllTypeRecurse(fullType)
        local found = {}
        for _, item in ipairs(self.items) do if item.fullType == fullType then table.insert(found, item) end end
        return { size = function() return #found end, get = function(_, i) return found[i + 1] end }
    end
    function self:count(fullType) local n = 0 for _, it in ipairs(self.items) do if it.fullType == fullType then n = n + 1 end end return n end
    return self
end

instanceItem = function(fullType)
    if fullType == M.PASTA then return food(fullType, PASTA, PASTA.hunger) end
    return food(fullType, {}, 0)
end

local function character(inv) return { getInventory = function() return inv end } end

-- The script
local script = io.open("42/media/scripts/TraditionalPreservationFruitVegetables.txt"):read("*a")
local function block(name)
    return script:match("item " .. name .. "%s*(%b{})") or script:match("craftRecipe " .. name .. "%s*(%b{})") or ""
end
local function number(text, field) return tonumber(text:match(field .. "%s*=%s*([%-%d%.]+)")) end
local dried = block("DriedPasta")
check("old Dried Pasta (kept for saves) is a sixth of vanilla Pasta: hunger -10, 560 kcal, 109.33 / 18.67 / 2.67 g, thirst +10, 0.33",
    number(dried, "HungerChange") == -10 and number(dried, "Calories") == 560 and near(number(dried, "Carbohydrates"), 656 / 6, 0.01)
    and near(number(dried, "Proteins"), 112 / 6, 0.01) and near(number(dried, "Lipids"), 16 / 6, 0.01)
    and number(dried, "ThirstChange") == 10 and near(number(dried, "UnhappyChange"), 7, 0.01) and number(dried, "Weight") == 0.33)
check("old Dried Pasta never spoils and is vanilla pasta (base:pasta, so one Place Pasta takes it whole)",
    not dried:find("DaysFresh") and dried:find("Tags = base:pasta;base:driedfood", 1, true) ~= nil)
check("Fresh Pasta is base:pasta too, 1 / 2 days, the same food",
    block("FreshPasta"):find("Tags = base:pasta", 1, true) ~= nil and number(block("FreshPasta"), "DaysFresh") == 1
    and number(block("FreshPasta"), "DaysTotallyRotten") == 2 and number(block("FreshPasta"), "Calories") == 560)
local dough = block("MakePastaDough")
check("Make Pasta Dough: 10 uses of flour and 2 eggs, no water",
    dough:find("item 10 tags[base:flour]", 1, true) ~= nil and dough:find("item 2 tags[base:egg]", 1, true) ~= nil
    and not dough:find("fluid"))
check("Roll and Cut Pasta: a rolling pin and a sharp knife kept, the dough to Fresh Pasta",
    block("RollAndCutPasta"):find("Base.RollingPin] mode:keep", 1, true) ~= nil
    and block("RollAndCutPasta"):find("tags[base:sharpknife] mode:keep", 1, true) ~= nil
    and block("RollAndCutPasta"):find("item 1 TraditionalPreservationFruitVegetables.FreshPasta", 1, true) ~= nil)

-- A portion
local one = M.pastaOf(1)
check("a dried portion is a vanilla Pasta at a sixth: 10 uses, 560 kcal, every value by the same share",
    one.fullType == M.PASTA and M.pastaPortions(one) == 1 and near(one.calories, 560, 0.01)
    and near(one.carbohydrates, 656 / 6, 0.01) and near(one.thirst, 0.1, 1e-6) and near(one.unhappy, 40 / 6, 0.01))
local two = M.pastaOf(2)
check("it takes TP Core's Add to as vanilla's own: room for 5 more portions, a two-portion one for 4",
    BulkBags.takes(one) and BulkBags.room(one) == 50 and BulkBags.room(two) == 40 and BulkBags.canAdd(one, two))

-- Old Dried Pasta
local inv = inventory()
for _ = 1, 3 do inv:AddItem(M.DRIED_PASTA) end
inv:AddItem("Base.Apple")
check("carried old Dried Pasta turns into a one-portion Pasta each, nothing else touched",
    M.convertDriedPasta(character(inv)) == 3 and inv:count(M.DRIED_PASTA) == 0 and inv:count(M.PASTA) == 3
    and inv:count("Base.Apple") == 1 and M.pastaPortions(inv:getAllTypeRecurse(M.PASTA):get(0)) == 1)
check("nothing left to turn: none", M.convertDriedPasta(character(inv)) == 0)

-- Drying on the frame
local Rack = require "TraditionalPreservationCore/Rack"
local Weather = require "TraditionalPreservationCore/Weather"
local kind = Rack.kindFor({ getFullType = function() return M.FRESH_PASTA end })
check("the frame's pasta kind takes Fresh Pasta, not Dried", kind and kind.id == M.PASTA_DRY_KIND
    and Rack.kindFor({ getFullType = function() return M.DRIED_PASTA end }) ~= kind)
check("full speed 15-25 C outdoors, half at 10 C, none at 5 C",
    near(M.pastaDryRate(20, "Open", 0.3, false), 1) and near(M.pastaDryRate(10, "Covered", 0.3, false), 0.5)
    and M.pastaDryRate(5, "Open", 0.3, false) == 0)
check("still air dries nothing (a shut room, a basement); an open window at 0.65",
    M.pastaDryRate(20, "Sheltered") == 0 and M.pastaDryRate(20, "Basement") == 0 and near(M.pastaDryRate(20, "AiredRoom", 0.3), 0.65))
check("damp outside air slows it to nothing at 90 percent; rain stops it in the open, not under a roof",
    near(M.pastaDryRate(20, "Open", 0.75, false), 0.5) and M.pastaDryRate(20, "Open", 0.9, false) == 0
    and M.pastaDryRate(20, "Open", 0.3, true) == 0 and near(M.pastaDryRate(20, "Covered", 0.3, true), 1))
check("by a fire a shut room dries as an aired one, at the fire's heat", near(M.pastaFireRate(20, "Sheltered"), 0.65)
    and near(M.pastaFireRate(30, "AiredRoom"), 0.65) and near(M.pastaFireRate(25, "Open"), 1))
check("the spot sprites come after the clamp's: 3 looks, 8 spots, 2 facings in the sheet",
    M.pastaSpotSprite(0, 1, 0):match("_(%d+)$") == "26" and M.pastaSpotSprite(2, 8, 1):match("_(%d+)$") == "73")

local function freshItem(age, dried)
    local modData = { [M.PASTA_DRIED_KEY] = dried }
    return { getActualWeight = function() return 0.5 end, getDisplayName = function() return "Fresh Pasta" end,
        getAge = function() return age end, getModData = function() return modData end,
        getFullType = function() return M.FRESH_PASTA end, isRotten = function() return age >= 2 end }
end
local function ledgerAt() return M.fillPastaLedger({ lastHour = 0 }) end
-- Runs a piece hours at rate an hour at place, a look an hour.
local function run(piece, ledger, place, rate, hours, start)
    for h = 1, hours do
        ledger[M.PASTA_PROCESS .. place] = ledger[M.PASTA_PROCESS .. place] + rate
        ledger.lastHour = (start or 0) + h
        kind.update(piece, place, (start or 0) + h, nil, ledger, nil)
    end
end
local ledger = ledgerAt()
local piece = kind.piece(freshItem(0), "Open", 0, ledger)
run(piece, ledger, "Open", 1, 24)
check("a day at full speed: dry, its wet hours spent about 8 of 48 (the wetness squared)",
    kind.finished(piece) and near(piece.kept, 8, 0.05) and not M.pastaRotten(piece) and M.pastaOutputType(piece) == M.PASTA)
ledger = ledgerAt()
piece = kind.piece(freshItem(0), "Sheltered", 0, ledger)
run(piece, ledger, "Sheltered", 0, 48)
check("a shut room: no drying, and wet it rots in its 2 days", piece.dried == 0 and M.pastaRotten(piece) and kind.finished(piece))
ledger = ledgerAt()
piece = kind.piece(freshItem(0.5, 6), "Open", 0, ledger)
check("a half-day-old piece taken down at a quarter dry hangs again where it stopped", piece.kept == 12 and piece.dried == 6)
-- Away from the frame (it unloaded): one look after a long stretch replays the ledger's hourly history (Core's
-- Weather.replay), so it comes out as hour by hour looks do (user, 2026-12-15).
local held = ModData.getOrCreate(M.MOD_DATA_KEY)
local function away(rates, everyHour)
    held.ledger, held.history = ledgerAt(), nil
    local hung = kind.piece(freshItem(0), "Open", 0, held.ledger)
    for h, rate in ipairs(rates) do
        held.ledger[M.PASTA_PROCESS .. "Open"] = held.ledger[M.PASTA_PROCESS .. "Open"] + rate
        held.ledger.lastHour = h
        Weather.noteHistory(h)
        if (everyHour or h == #rates) and not kind.finished(hung) then kind.update(hung, "Open", h, nil, nil, nil) end
    end
    return hung
end
local function hours(first, rate1, second, rate2)
    local rates = {}
    for h = 1, first do rates[h] = rate1 end
    for h = first + 1, first + second do rates[h] = rate2 end
    return rates
end
local stalled, stalledHourly = away(hours(72, 0, 24, 1)), away(hours(72, 0, 24, 1), true)
check("away 4 days, 3 stalled then 1 drying, one look: rotten, as hour by hour", M.pastaRotten(stalled)
    and M.pastaRotten(stalledHourly) and M.pastaOutputType(stalled) == M.FRESH_PASTA)
local dried, driedHourly = away(hours(24, 1, 72, 0)), away(hours(24, 1, 72, 0), true)
check("away 4 days, 1 drying then 3 hanging dry, one look: dry, as hour by hour", kind.finished(dried)
    and not M.pastaRotten(dried) and M.pastaOutputType(dried) == M.PASTA and near(dried.kept, driedHourly.kept, 0.01))
local mixed = {}
for h = 1, 60 do mixed[h] = (h % 3 == 0) and 0 or 0.7 end
local once, hourly = away(mixed), away(mixed, true)
check("the same weather, one look or a look an hour: the same drying and keeping", near(once.dried, hourly.dried, 0.01)
    and near(once.kept, hourly.kept, 0.01) and M.pastaRotten(once) == M.pastaRotten(hourly))
-- By a banked fire in a shut room (Embers, 24 C here: 0.65 an hour) whose fuel ran out at hour 30, then still air.
local function byFire(everyHour)
    held.ledger, held.history = ledgerAt(), nil
    held.ledger.temperature = 5
    local hung = kind.piece(freshItem(0), "Sheltered", 0, held.ledger)
    local fire = { place = "Embers", untilHour = 30 }
    kind.update(hung, "Sheltered", 0, nil, nil, fire)
    for h = 1, 96 do
        held.ledger.lastHour = h
        Weather.noteHistory(h)
        if (everyHour or h == 96) and not kind.finished(hung) then kind.update(hung, "Sheltered", h, nil, nil, everyHour and h < 30 and fire or nil) end
    end
    return hung
end
local fireOnce, fireHourly = byFire(), byFire(true)
check("by a fire that went out while away: one look as hour by hour (dried 19.5 by the fire, then wet in still air)",
    near(fireOnce.dried, 19.5, 0.01) and near(fireOnce.dried, fireHourly.dried, 0.01) and near(fireOnce.kept, fireHourly.kept, 0.3)
    and fireOnce.kept < 20)
held.history = nil
check("no history (a stretch older than it): one stretch as before", (function()
    held.ledger = ledgerAt()
    local hung = kind.piece(freshItem(0), "Open", 0, held.ledger)
    held.ledger[M.PASTA_PROCESS .. "Open"] = 24
    kind.update(hung, "Open", 96, nil, nil, nil)
    return near(hung.dried, 24) and near(hung.kept, 96 / 3, 0.01)
end)())

local looks = { { dried = 24, kept = 8 }, { dried = 10, kept = 6 } }
check("a spot shows wet while any is wet, dry when all are, rotten if any rotted",
    kind.spot(looks) == 0 and kind.spot({ looks[1] }) == 1 and kind.spot({ looks[1], { dried = 2, kept = 48 } }) == 2)

H.done()
