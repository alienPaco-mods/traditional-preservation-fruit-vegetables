-- Traditional Preservation (Fruits and Vegetables) B42: egg pasta (NewChains_Design section 6). Make Pasta Dough and
-- Roll and Cut Pasta are craft recipes in the script, giving Fresh Pasta; Dried Pasta is loose portions that never
-- spoil. Pack Pasta puts the carried loose portions into vanilla Pasta bags: first topping up part bags (the fullest
-- first), then a Paper Bag each further 6. A bag of n portions is a vanilla Pasta holding n sixths of its food (a
-- loose portion holds the same, its mood rounded to a whole 7), so the bag joins vanilla's Place Pasta and TP Core's
-- Add to unchanged.
local M = TraditionalPreservationFruitVegetables
local BulkBags = require "TraditionalPreservationCore/BulkBags"
local Action = require "TraditionalPreservationCore/Action"

M.PASTA_DOUGH = "TraditionalPreservationFruitVegetables.PastaDough"
M.FRESH_PASTA = "TraditionalPreservationFruitVegetables.FreshPasta"
M.DRIED_PASTA = "TraditionalPreservationFruitVegetables.DriedPasta"
M.PASTA_BAG = "Base.Pasta"
M.PAPER_BAG = "Base.PaperBag"
-- Every empty Paper Bag packs, the branded ones too (as Salt & Lime's Create Bag of Salt takes them).
M.PAPER_BAGS = { M.PAPER_BAG, "Base.Paperbag_Jays", "Base.Paperbag_Spiffos" }
M.PASTA_PORTION_USES = 10     -- one portion, one vanilla Place Pasta (item 10 tags[base:pasta])
M.PASTA_BAG_PORTIONS = 6      -- a vanilla Pasta bag: 60 uses

-- A bag's portions, and how many more it takes.
function M.bagPortions(bag)
    return math.floor(bag:getCurrentUses() / M.PASTA_PORTION_USES + 0.5)
end

function M.bagRoom(bag)
    return math.floor(BulkBags.room(bag) / M.PASTA_PORTION_USES)
end

-- What Pack Pasta does with loose portions: { fills = { { bag, n } } topping up part bags, fullest first, then
-- newBags = { n, ... } one Paper Bag each; packed, the portions it takes; left, those with nowhere to go }.
function M.pastaPackPlan(loose, bags, paperBags)
    local partBags = {}
    for _, bag in ipairs(bags) do
        if M.bagRoom(bag) > 0 then table.insert(partBags, bag) end
    end
    table.sort(partBags, function(a, b) return M.bagRoom(a) < M.bagRoom(b) end)
    local plan, left = { fills = {}, newBags = {}, packed = 0 }, loose
    for _, bag in ipairs(partBags) do
        if left <= 0 then break end
        local n = math.min(left, M.bagRoom(bag))
        table.insert(plan.fills, { bag, n })
        left = left - n
    end
    for _ = 1, paperBags do
        if left <= 0 then break end
        local n = math.min(left, M.PASTA_BAG_PORTIONS)
        table.insert(plan.newBags, n)
        left = left - n
    end
    plan.packed, plan.left = loose - left, left
    return plan
end

-- Tops a part bag up by n portions: each value grows by the bag's own share a use (as vanilla's bag scales them), so
-- a topped-up bag is a vanilla bag of that many sixths; the loose portions are taken.
local function topUp(bag, n)
    local grow = (bag:getCurrentUses() + n * M.PASTA_PORTION_USES) / bag:getCurrentUses()
    for _, value in ipairs(BulkBags.VALUES) do
        local get, set = value[1], value[2]
        bag[set](bag, bag[get](bag) * grow)
    end
end

-- A new bag holding n sixths of a full one's food.
local function newBag(inventory, n)
    local bag = inventory:AddItem(M.PASTA_BAG)
    local share = n / M.PASTA_BAG_PORTIONS
    for _, value in ipairs(BulkBags.VALUES) do
        local get, set = value[1], value[2]
        bag[set](bag, bag[get](bag) * share)
    end
    return bag
end

-- The loose portions, the vanilla Pasta bags and the Paper Bags in a character's inventory (bags inside it too).
function M.pastaPackItems(character)
    local inventory = character:getInventory()
    local function list(fullType)
        local found, items = {}, inventory:getAllTypeRecurse(fullType)
        for i = 0, items:size() - 1 do table.insert(found, items:get(i)) end
        return found
    end
    local paperBags = {}
    for _, fullType in ipairs(M.PAPER_BAGS) do
        for _, bag in ipairs(list(fullType)) do
            if bag:getItemContainer() == nil or bag:getItemContainer():isEmpty() then table.insert(paperBags, bag) end
        end
    end
    return list(M.DRIED_PASTA), list(M.PASTA_BAG), paperBags
end

-- Packs every loose portion carried by the plan. New bags go in the main inventory, an empty Paper Bag used for each.
-- Returns the plan.
function M.packPasta(character)
    local portions, bags, paperBags = M.pastaPackItems(character)
    local plan = M.pastaPackPlan(#portions, bags, #paperBags)
    local at = 1
    for _, fill in ipairs(plan.fills) do
        topUp(fill[1], fill[2])
        for _ = 1, fill[2] do
            Action.removeItem(portions[at])
            at = at + 1
        end
    end
    for i, n in ipairs(plan.newBags) do
        Action.removeItem(paperBags[i])
        local bag = newBag(character:getInventory(), n)
        for _ = 1, n do
            Action.removeItem(portions[at])
            at = at + 1
        end
    end
    return plan
end
