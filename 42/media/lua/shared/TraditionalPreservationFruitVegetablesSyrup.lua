-- Traditional Preservation (Fruits and Vegetables): beet syrup, the Rhineland's Rübenkraut (NewChains_Design section 5,
-- Route A; decided with the user 2026-12-16, mock art/beet_syrup_mock.png). Sugar beets are a white root: chopped
-- into a pot or saucepan (TP Core's ItemFluid) or the Stone Hearth's cauldron (CauldronFluid) with their water, a beet
-- and BEET_WATER_ML of clean water as BEET_PIECE_ML of Beet Mash (Raw); kept steaming MASH_COOK_HOURS it is Beet Mash.
-- Press Beet Mash through a carried cloth: the same volume of Beet Juice stays in the vessel, and Beet Pulp comes out
-- (PULP_PER_ML, trough feed: a Vegetables food). Kept steaming SYRUP_COOK_HOURS the juice cooks down to Beet Syrup, a
-- fifth of it (SYRUP_SHRINK), and in a pot SYRUP_SCORCH_HOURS more scorches it (tomato paste's scorched vessels and
-- Scrape Out); the cauldron never scorches. Raw mash goes off when its oldest beet would have. Bottle Beet Syrup
-- (a recipe) fills an empty bottle with BOTTLE_L of it: a Bottle of Beet Syrup, sugar in recipes (base:sugar, used by
-- uses), a sweetener in dishes; used up any way it leaves an empty Crafted Bottle (its script's ReplaceOnUse, as
-- vanilla's Mayonnaise leaves its jar). Syrup not bottled ages on TP Core's FluidAgeing at the bottle's flat pace,
-- wherever it is poured, and the bottle starts at the syrup's age, so a vessel never keeps it longer than a bottle. The Sugar Beet's food is corrected to a modern beet's (about 18% sugar), so the syrup's food is honest.
-- Required by TraditionalPreservationFruitVegetables.lua.
TraditionalPreservationFruitVegetables = TraditionalPreservationFruitVegetables or {}
local M = TraditionalPreservationFruitVegetables
local ItemFluid = require "TraditionalPreservationCore/ItemFluid"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"
local Container = require "TraditionalPreservationCore/Container"
local FluidAgeing = require "TraditionalPreservationCore/FluidAgeing"

M.SUGAR_BEET = "Base.SugarBeet"
M.SUGAR_BEETS = { [M.SUGAR_BEET] = true }
-- A beet's food (vanilla: 24 kcal, 3 g carbohydrate): a modern sugar beet of 0.2 kg, about 18% sugar. Hunger and
-- weight stay vanilla's. Beets in a save from before keep the food they were made with.
M.BEET_FOOD = { Calories = 150, Carbohydrates = 36, Proteins = 3 }
-- Fluids: never rename them once the mod is out, saves hold the names.
M.RAW_BEET_MASH = "BeetMashRaw"
M.BEET_MASH = "BeetMash"
M.BEET_JUICE = "BeetJuice"
M.BEET_SYRUP = "BeetSyrup"
M.ROTTEN_BEET_MASH = "RottenBeetMash"
M.MOULDY_BEET_SYRUP = "MouldyBeetSyrup"
M.BEET_PIECE_ML = 150           -- a chopped beet and its water: 10 beets in a pot are 1.5 L
M.BEET_WATER_ML = 150           -- the clean water a beet goes in with
M.MASH_COOK_HOURS = 2
M.SYRUP_COOK_HOURS = 3
M.SYRUP_SCORCH_HOURS = 2
M.SYRUP_SHRINK = 0.2            -- 1.5 L of juice to 0.3 L of syrup
M.PULP_PER_ML = 2 / 1500        -- 2 Beet Pulp a pot batch (1.5 L), 80 from a full cauldron
M.BOTTLE_L = 0.3                -- a bottle: one pot batch, 10 beets (Maple Syrup's size)
M.SYRUP_SKILL = 1               -- Cooking, to put beets in and to press
M.PRESS_XP = 2                  -- Cooking, a pressing
M.BEET_PULP = "TraditionalPreservationFruitVegetables.BeetPulp"
M.SYRUP_BOTTLE = "TraditionalPreservationFruitVegetables.BottleOfBeetSyrup"
-- The cloths mash is pressed through (kept, as Dairy's cheese cloths are not: the pulp is lifted out of it).
M.PRESS_CLOTHS = { "Base.Cheesecloth", "Base.DishCloth", "Base.RippedSheets", "Base.Sheet" }

ItemFluid.turnsHot(M.RAW_BEET_MASH, M.BEET_MASH, M.MASH_COOK_HOURS)
ItemFluid.goesOff(M.RAW_BEET_MASH, M.ROTTEN_BEET_MASH)
ItemFluid.staysIn(M.RAW_BEET_MASH)
ItemFluid.staysIn(M.BEET_MASH)
ItemFluid.turnsHot(M.BEET_JUICE, M.BEET_SYRUP, M.SYRUP_COOK_HOURS, nil, M.SYRUP_SHRINK)
ItemFluid.burns(M.BEET_SYRUP, M.SYRUP_SCORCH_HOURS, M.SCORCHED_PASTE)
CauldronFluid.turnsHot(M.RAW_BEET_MASH, M.BEET_MASH, M.MASH_COOK_HOURS)
CauldronFluid.goesOff(M.RAW_BEET_MASH, M.ROTTEN_BEET_MASH)
CauldronFluid.staysIn(M.RAW_BEET_MASH)
CauldronFluid.staysIn(M.BEET_MASH)
CauldronFluid.staysIn(M.ROTTEN_BEET_MASH)
CauldronFluid.turnsHot(M.BEET_JUICE, M.BEET_SYRUP, M.SYRUP_COOK_HOURS, nil, M.SYRUP_SHRINK)
ItemFluid.staysIn(M.MOULDY_BEET_SYRUP)
CauldronFluid.staysIn(M.MOULDY_BEET_SYRUP)

-- Syrup not yet bottled ages as tomato paste does, on TP Core's FluidAgeing (user, 2026-12-23: as a fluid it kept for
-- ever, and bottled late it made a new bottle): its age goes with it when it is poured or ladled, and Bottle Beet
-- Syrup gives the bottle that age. The bottle's time (DaysTotallyRotten, 450 days) at a flat pace, as vanilla ages the
-- bottle by the clock; Food Spoilage in, frozen not at all. Then it is Beet Syrup (Mouldy), only emptied.
M.SYRUP_PROCESS = "beetSyrup"
M.SYRUP_SPOIL_HOURS = 450 * 24
function M.syrupRate()
    return 1
end
M.PROCESSES[M.SYRUP_PROCESS] = M.syrupRate
M.SYRUP_FLUID_KIND = FluidAgeing.register({
    process = M.SYRUP_PROCESS,
    rate = M.syrupRate,
    turnHours = M.SYRUP_SPOIL_HOURS,
    spoilHours = M.SYRUP_SPOIL_HOURS,
    fresh = { [M.BEET_SYRUP] = M.MOULDY_BEET_SYRUP },
    spoiled = { [M.BEET_SYRUP] = M.MOULDY_BEET_SYRUP },
    getLedger = function() return M.getLedger() end,
    speed = FluidAgeing.foodRotSpeed,
})

-- The beet's food, set on its script before any beet is made.
function M.applyBeetFood()
    local beet = getScriptManager():FindItem(M.SUGAR_BEET)
    if not beet then return end
    for param, value in pairs(M.BEET_FOOD) do beet:DoParam(param .. " = " .. value) end
end
Events.OnInitGlobalModData.Add(M.applyBeetFood)

-- Hours until a beet is rotten (the raw mash goes off when its oldest beet would have).
function M.beetHoursLeft(item)
    return math.max(item:getOffAgeMax() - item:getAge(), 0) * 24
end

-- Water

-- The carried containers holding only clean water, with ml in each.
local function waterItems(character)
    local found = {}
    local items = character:getInventory():getAllEvalRecurse(function(item)
        local fluid = item.getFluidContainer and item:getFluidContainer()
        return fluid ~= nil and not fluid:isEmpty() and Container.fluidIn(fluid) == "Water"
    end)
    for i = 0, items:size() - 1 do table.insert(found, items:get(i)) end
    return found
end

function M.waterCarriedMl(character)
    local ml = 0
    for _, item in ipairs(waterItems(character)) do ml = ml + item:getFluidContainer():getAmount() * 1000 end
    return ml
end

-- How many beets the water carried takes in now.
function M.beetsWaterFor(character)
    return math.floor(M.waterCarriedMl(character) / M.BEET_WATER_ML + 1e-6)
end

-- Takes the water count beets go in with, from the carried containers in turn.
function M.takeBeetWater(character, count)
    local owed = count * M.BEET_WATER_ML / 1000
    for _, item in ipairs(waterItems(character)) do
        if owed <= 1e-6 then return end
        local fluid = item:getFluidContainer()
        local taken = math.min(fluid:getAmount(), owed)
        fluid:removeFluid(taken)
        owed = owed - taken
    end
end

-- Pressing

-- The first carried cloth the mash can be pressed through, or nil.
function M.pressCloth(inventory)
    for _, fullType in ipairs(M.PRESS_CLOTHS) do
        local cloth = inventory:getFirstTypeRecurse(fullType)
        if cloth then return cloth end
    end
    return nil
end

function M.pulpFor(ml)
    return math.floor(ml * M.PULP_PER_ML + 0.5)
end

-- The cooked mash in a carried vessel, ml (0 for anything else, or raw mash).
function M.potMashMl(item)
    local fluid, litres = ItemFluid.oneFluid(item.getFluidContainer and item:getFluidContainer())
    return fluid == M.BEET_MASH and litres * 1000 or 0
end

-- Presses a carried vessel's cooked mash: juice in its place (its steaming starts afresh), the pulp into inventory.
-- Returns the pulp given.
function M.pressPot(item, inventory)
    local ml = M.potMashMl(item)
    if ml <= 0 then return 0 end
    local container = item:getFluidContainer()
    container:Empty()
    container:addFluid(M.BEET_JUICE, ml / 1000)
    item:getModData()[ItemFluid.KEY] = nil
    local pulp = M.pulpFor(ml)
    for _ = 1, pulp do inventory:AddItem(M.BEET_PULP) end
    return pulp
end

-- Presses the cauldron's cooked mash the same way: juice at the mash's heat, the pulp into inventory.
function M.pressCauldron(cauldron, inventory, now, kettle)
    if (cauldron.ml or 0) <= 0 or cauldron.fluid ~= M.BEET_MASH or cauldron.parts then return 0 end
    local ml, _, tempC = CauldronFluid.take(cauldron)
    CauldronFluid.pourInto(cauldron, M.BEET_JUICE, ml, tempC or 20, now, kettle)
    local pulp = M.pulpFor(ml)
    for _ = 1, pulp do inventory:AddItem(M.BEET_PULP) end
    return pulp
end

-- Bottle Beet Syrup's test: a bottle empty, a vessel holding only syrup, anything else the recipe takes.
function M.syrupBottleReady(item)
    local fluid = item.getFluidContainer and item:getFluidContainer()
    if fluid == nil or fluid:isEmpty() then return true end
    return Container.fluidIn(fluid) == M.BEET_SYRUP
end

-- The days of age of the syrup a vessel holds (or held: the recipe has taken the syrup by OnCreate, and an emptied
-- vessel keeps its record until the next look), brought up to now; nil with none.
function M.syrupAgeDays(item, now)
    local saved = item:getModData()[FluidAgeing.KEY]
    if not saved or saved.process ~= M.SYRUP_PROCESS then return nil end
    local fluidAge = FluidAgeing.advance(FluidAgeing.copy(saved), M.SYRUP_FLUID_KIND, M.getLedger(), now, saved.place)
    return fluidAge.age / 24
end

-- Bottle Beet Syrup's OnCreate: the bottle starts at the age of the syrup it was filled from.
function M.onBottleBeetSyrup(craftRecipeData)
    local now = getGameTime():getWorldAgeHours()
    local days
    local kept = craftRecipeData:getAllKeepInputItems()
    for i = 0, kept:size() - 1 do
        days = days or M.syrupAgeDays(kept:get(i), now)
    end
    if not days then return end
    local created = craftRecipeData:getAllCreatedItems()
    for i = 0, created:size() - 1 do
        local bottle = created:get(i)
        if bottle:getFullType() == M.SYRUP_BOTTLE then bottle:setAge(days) end
    end
end
