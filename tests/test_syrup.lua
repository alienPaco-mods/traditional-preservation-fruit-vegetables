-- Checks beet syrup (TraditionalPreservationFruitVegetablesSyrup.lua): the beet's food set on its script, a beet's
-- water from the containers carried, raw mash turning to mash and juice cooking down to a fifth in the cauldron,
-- pressing (juice in place, the pulp out) in a pot and the cauldron, scorching in a pot, the bottle's test, and the
-- syrup's ageing as a fluid, carried into the bottle.
-- Run from the mod folder: luajit tests/test_syrup.lua
local H = dofile((os.getenv("TPCORE") or "../TraditionalPreservationCore") .. "/tests/harness.lua")
local check, near = H.check, H.near
H.useModPaths()
H.installClock(0)
H.installModData()
H.installEvents()

local params = {}
local function script(fullType)
    return { DoParam = function(_, p) params[fullType] = params[fullType] or {}; table.insert(params[fullType], p) end,
        getActualWeight = function() return 0.5 end }
end
getScriptManager = function() return { FindItem = function(_, fullType) return script(fullType) end } end
ScriptManager = { instance = { getItem = function(_, fullType) return script(fullType) end } }
getItemNameFromFullType = function(fullType) return fullType end
getText = function(key) return key end
ItemTag = { SALT = "base:salt" }
Fluid = { Get = function(name) return { name = name, getFluidTypeString = function() return name end } end }

dofile("42/media/lua/shared/TraditionalPreservationFruitVegetables.lua")
local M = TraditionalPreservationFruitVegetables
local ItemFluid = require "TraditionalPreservationCore/ItemFluid"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"

-- A fluid container holding one fluid.
local function fluidBox(name, litres, capacity)
    local box = { name = name, litres = litres or 0, capacity = capacity or 3 }
    function box:isEmpty() return self.litres <= 1e-9 end
    function box:getAmount() return self.litres end
    function box:getCapacity() return self.capacity end
    function box:getPrimaryFluid() return self.name and Fluid.Get(self.name) end
    function box:getPrimaryFluidAmount() return self.litres end
    function box:removeFluid(l) self.litres = math.max(self.litres - l, 0) end
    function box:Empty() self.litres, self.name = 0, nil end
    function box:addFluid(name, l) self.name, self.litres = name, self.litres + l end
    return box
end
local function vessel(fullType, name, litres, capacity)
    local item = { fullType = fullType, box = fluidBox(name, litres, capacity), modData = {} }
    function item:getFullType() return self.fullType end
    function item:getFluidContainer() return self.box end
    function item:getModData() return self.modData end
    return item
end
local function character(items)
    local added = {}
    local inv = { items = items, added = added }
    function inv:getAllEvalRecurse(test)
        local found = {}
        for _, item in ipairs(self.items) do if test(item) then table.insert(found, item) end end
        return H.list(found)
    end
    function inv:AddItem(fullType) table.insert(added, fullType) end
    function inv:getFirstTypeRecurse(fullType)
        for _, item in ipairs(self.items) do if item.fullType == fullType then return item end end
    end
    return { getInventory = function() return inv end }, inv
end

-- The beet's food
M.applyBeetFood()
local set = table.concat(params[M.SUGAR_BEET] or {}, ";")
check("the beet's food on its script: 150 kcal, 36 g carbohydrate, 3 g protein", set:find("Calories = 150")
    and set:find("Carbohydrates = 36") and set:find("Proteins = 3"))

-- Water
local bottle1, bottle2 = vessel("Base.WaterBottle", "Water", 1, 1), vessel("Base.WaterBottle", "Water", 0.5, 1)
local milk = vessel("Base.Pot", "CowMilk", 2, 3)
local player = character({ bottle1, bottle2, milk })
check("1.5 L of clean water carried (milk not counted): 10 beets", M.beetsWaterFor(player) == 10)
M.takeBeetWater(player, 7)
check("7 beets take 1.05 L, the first bottle first", near(bottle1.box.litres, 0) and near(bottle2.box.litres, 0.45)
    and near(milk.box.litres, 2))

-- The cauldron: raw mash turns, pressed to juice, cooked down to a fifth
local KETTLE = CauldronFluid.CAULDRON
local cauldron = {}
CauldronFluid.putPieces(cauldron, M.RAW_BEET_MASH, M.BEET_PIECE_ML, { 99, 99, 99, 99, 99, 99, 99, 99, 99, 99 }, 0, nil, KETTLE)
check("10 beets in the cauldron: 1.5 L of raw mash", near(cauldron.ml, 1500) and cauldron.fluid == M.RAW_BEET_MASH)
cauldron.tempC = 95
CauldronFluid.advance(cauldron, 2.1, 15, { fireUntil = 1e9 }, KETTLE)
check("steaming 2 h: beet mash", cauldron.fluid == M.BEET_MASH)
check("mash stays in the cauldron (no filling from it)", not CauldronFluid.poursOut(cauldron))
local _, inv = character({})
check("pressed: 1.5 L of juice, 2 Beet Pulp", M.pressCauldron(cauldron, inv, 2.1, KETTLE) == 2 and cauldron.fluid == M.BEET_JUICE
    and near(cauldron.ml, 1500) and #inv.added == 2 and inv.added[1] == M.BEET_PULP)
CauldronFluid.advance(cauldron, 5.2, 15, { fireUntil = 1e9 }, KETTLE)
check("steaming 3 h more: 0.3 L of syrup (a fifth), one bottle", cauldron.fluid == M.BEET_SYRUP and near(cauldron.ml, 300)
    and near(cauldron.ml / 1000, M.BOTTLE_L))
check("a full cauldron's pulp: 80", M.pulpFor(60000) == 80)

-- A pot
local pot = vessel("Base.Pot", M.BEET_MASH, 1.5, 3)
pot.modData[ItemFluid.KEY] = { steamedHours = 1.9 }
local _, potInv = character({})
check("a pot of mash pressed: juice in place, its steaming afresh, 2 pulp", M.pressPot(pot, potInv) == 2
    and pot.box.name == M.BEET_JUICE and near(pot.box.litres, 1.5) and pot.modData[ItemFluid.KEY] == nil and #potInv.added == 2)
check("raw mash isn't pressed", M.potMashMl(vessel("Base.Pot", M.RAW_BEET_MASH, 1.5, 3)) == 0)
local fluid, burnt = ItemFluid.advance({ steamedHours = 2.1 }, M.BEET_SYRUP, 10, true, "Base.Pot")
check("syrup steamed 2 h more in a pot scorches it (tomato paste's vessels)", burnt
    and ItemFluid.burntItem(M.BEET_SYRUP, "Base.Pot") == M.SCORCHED_PASTE["Base.Pot"])
check("raw mash goes off as its oldest beet would", select(1, ItemFluid.advance({ offAt = 5 }, M.RAW_BEET_MASH, 6, false, "Base.Pot"))
    == M.ROTTEN_BEET_MASH)

-- Bottling
-- Syrup not bottled ages (user, 2026-12-23: as a fluid it kept for ever): the bottle's 450 days at a flat pace, then
-- mouldy; the bottle starts at the syrup's age.
do
    local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"
    local kind = M.SYRUP_FLUID_KIND
    check("syrup ages as a fluid: 450 days, the same at any heat, mouldy after",
        FluidAgeing.fluidKindOf(M.BEET_SYRUP) == kind and kind.spoilHours == 450 * 24
        and M.syrupRate(-5) == 1 and M.syrupRate(30) == 1
        and FluidAgeing.stage({ age = 449 * 24 }, kind) == "Fresh" and FluidAgeing.stage({ age = 450 * 24 }, kind) == "Spoiled"
        and kind.spoiledOf[M.BEET_SYRUP] == M.MOULDY_BEET_SYRUP)
    local now = getGameTime():getWorldAgeHours()
    local pot = vessel("Base.Pot", M.BEET_SYRUP, 0, 3)
    local fluidAge = FluidAgeing.newFluidAge(kind, M.getLedger(), now, "Kitchen")
    fluidAge.age = 120 * 24
    pot.modData[FluidAgeing.KEY] = fluidAge
    local bottle = { age = 0 }
    function bottle:getFullType() return M.SYRUP_BOTTLE end
    function bottle:setAge(days) self.age = days end
    local fresh = { age = 0 }
    function fresh:getFullType() return M.SYRUP_BOTTLE end
    function fresh:setAge(days) self.age = days end
    M.onBottleBeetSyrup({ getAllKeepInputItems = function() return H.list({ pot }) end,
        getAllCreatedItems = function() return H.list({ bottle }) end })
    M.onBottleBeetSyrup({ getAllKeepInputItems = function() return H.list({ vessel("Base.Pot", M.BEET_SYRUP, 0.3, 3) }) end,
        getAllCreatedItems = function() return H.list({ fresh }) end })
    check("a bottle from syrup 120 days old starts 120 days old; syrup with no record, new", near(bottle.age, 120)
        and fresh.age == 0)
end

-- The recipe's bottle slot: empty bottles only (a bottle of syrup passes the vessel's test, and was taken as the
-- bottle and destroyed: user, 2026-12-22), empty beer bottles among them.
do
    local script = io.open("42/media/scripts/TraditionalPreservationFruitVegetables.txt"):read("*a")
    local recipe = script:match("craftRecipe BottleBeetSyrup%s*(%b{})")
    local bottleLine = recipe and recipe:match("\n%s*(item 1 %[Base%.BeerImported[^\n]*)")
    check("the bottle slot takes empty bottles only", bottleLine ~= nil and bottleLine:find("IsEmpty", 1, true) ~= nil)
    check("and empty beer bottles", bottleLine ~= nil and bottleLine:find("Base.BeerEmpty", 1, true) ~= nil
        and bottleLine:find("Base.BeerBottle", 1, true) ~= nil)
end
check("the bottle's test: empty, or syrup; not milk", M.syrupBottleReady(vessel("Base.BottleCrafted", nil, 0, 1))
    and M.syrupBottleReady(vessel("Base.Pot", M.BEET_SYRUP, 0.3, 3)) and not M.syrupBottleReady(milk))

H.done()
