-- Checks egg pasta (TraditionalPreservationFruitVegetablesPasta.lua and the script): a portion's food is a sixth of
-- vanilla Pasta, the recipes take 10 uses of flour and 2 eggs, and Pack Pasta tops up part bags first, opens a Paper
-- Bag each further 6, and moves the food exactly. Run from the mod folder: luajit tests/test_pasta.lua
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

-- The food values Pack Pasta moves, as vanilla's script numbers (hunger in game units: -60 is -0.6).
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
        if fullType == M.PASTA_BAG then item = food(fullType, PASTA, PASTA.hunger)
        elseif fullType == M.DRIED_PASTA then item = food(fullType, PORTION, PORTION.hunger)
        else item = food(fullType, {}, 0) end
        item.container = self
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

local function bagAt(inv, portions)
    local bag = inv:AddItem(M.PASTA_BAG)
    for _, value in ipairs(BulkBags.VALUES) do bag[value[2]](bag, bag[value[1]](bag) * portions / 6) end
    return bag
end

local function character(inv) return { getInventory = function() return inv end } end

-- The script
local script = io.open("42/media/scripts/TraditionalPreservationFruitVegetables.txt"):read("*a")
local function block(name)
    return script:match("item " .. name .. "%s*(%b{})") or script:match("craftRecipe " .. name .. "%s*(%b{})") or ""
end
local function number(text, field) return tonumber(text:match(field .. "%s*=%s*([%-%d%.]+)")) end
local dried = block("DriedPasta")
check("Dried Pasta is a sixth of vanilla Pasta: hunger -10, 560 kcal, 109.33 / 18.67 / 2.67 g, thirst +10, 0.33",
    number(dried, "HungerChange") == -10 and number(dried, "Calories") == 560 and near(number(dried, "Carbohydrates"), 656 / 6, 0.01)
    and near(number(dried, "Proteins"), 112 / 6, 0.01) and near(number(dried, "Lipids"), 16 / 6, 0.01)
    and number(dried, "ThirstChange") == 10 and near(number(dried, "UnhappyChange"), 7, 0.01) and number(dried, "Weight") == 0.33)
check("Dried Pasta never spoils and is vanilla pasta (base:pasta, so one Place Pasta takes it whole)",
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

-- The plan
local inv = inventory()
local part4, part1 = bagAt(inv, 4), bagAt(inv, 1)
local plan = M.pastaPackPlan(9, { part4, part1, inv:AddItem(M.PASTA_BAG) }, 1)
check("9 portions: the fullest part bag first (2 into the 4), then 5 into the 1, then 2 in a Paper Bag; a full bag skipped",
    #plan.fills == 2 and plan.fills[1][1] == part4 and plan.fills[1][2] == 2 and plan.fills[2][1] == part1
    and plan.fills[2][2] == 5 and #plan.newBags == 1 and plan.newBags[1] == 2 and plan.packed == 9 and plan.left == 0)
plan = M.pastaPackPlan(14, {}, 2)
check("14 portions, 2 Paper Bags: 6 and 6, 2 left over", plan.newBags[1] == 6 and plan.newBags[2] == 6 and plan.left == 2 and plan.packed == 12)
check("no bag and no room: nothing packed", M.pastaPackPlan(3, {}, 0).packed == 0)

-- Packing
inv = inventory()
local part = bagAt(inv, 3)
for _ = 1, 7 do inv:AddItem(M.DRIED_PASTA) end
inv:AddItem(M.PAPER_BAG)
plan = M.packPasta(character(inv))
local bags = inv:getAllTypeRecurse(M.PASTA_BAG)
local newBag = bags:get(0) == part and bags:get(1) or bags:get(0)
check("7 loose and a 3-portion bag: the bag topped to 6, 4 in a new bag, the Paper Bag used, none loose",
    plan.packed == 7 and M.bagPortions(part) == 6 and M.bagPortions(newBag) == 4 and inv:count(M.PAPER_BAG) == 0
    and inv:count(M.DRIED_PASTA) == 0 and bags:size() == 2)
check("the food moves exactly: a topped-up bag is a full vanilla bag, the new one four sixths",
    near(part.calories, 3360, 0.01) and near(part.carbohydrates, 656, 0.01) and near(part.thirst, 0.6, 1e-6)
    and near(newBag.calories, 2240, 0.01) and near(newBag.proteins, 112 * 4 / 6, 0.01) and near(newBag.unhappy, 40 * 4 / 6, 0.01))
check("a packed bag takes TP Core's Add to as a vanilla one (BulkBags room in uses)",
    BulkBags.room(newBag) == 20 and BulkBags.room(part) == 0)

inv = inventory()
for _ = 1, 8 do inv:AddItem(M.DRIED_PASTA) end
inv:AddItem("Base.Paperbag_Jays")
inv:AddItem("Base.Paperbag_Spiffos")
plan = M.packPasta(character(inv))
check("the branded Paper Bags pack too (Jay's, Spiffo's: Salt & Lime's bag types): 6 and 2",
    plan.packed == 8 and #plan.newBags == 2 and inv:count("Base.Paperbag_Jays") == 0
    and inv:count("Base.Paperbag_Spiffos") == 0 and inv:count(M.DRIED_PASTA) == 0)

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
    kind.finished(piece) and near(piece.kept, 8, 0.05) and not M.pastaRotten(piece) and M.pastaOutputType(piece) == M.DRIED_PASTA)
ledger = ledgerAt()
piece = kind.piece(freshItem(0), "Sheltered", 0, ledger)
run(piece, ledger, "Sheltered", 0, 48)
check("a shut room: no drying, and wet it rots in its 2 days", piece.dried == 0 and M.pastaRotten(piece) and kind.finished(piece))
ledger = ledgerAt()
piece = kind.piece(freshItem(0.5, 6), "Open", 0, ledger)
check("a half-day-old piece taken down at a quarter dry hangs again where it stopped", piece.kept == 12 and piece.dried == 6)
local looks = { { dried = 24, kept = 8 }, { dried = 10, kept = 6 } }
check("a spot shows wet while any is wet, dry when all are, rotten if any rotted",
    kind.spot(looks) == 0 and kind.spot({ looks[1] }) == 1 and kind.spot({ looks[1], { dried = 2, kept = 48 } }) == 2)

H.done()
