-- Traditional Preservation (Fruits and Vegetables) B42: egg pasta (NewChains_Design section 6). Make Pasta Dough and
-- Roll and Cut Pasta are craft recipes in the script, giving Fresh Pasta. Dried on the Drying Frame it comes down as a
-- vanilla Pasta holding a sixth of a full one's food (one portion, one Place Pasta), so it joins vanilla's dishes
-- unchanged, and TP Core's Add to puts portions together up to a full Pasta of 6. Dried Pasta, the loose portion of FV
-- 0.0.33-0.0.37, is kept for old saves only: carried, it turns into that Pasta.
local M = TraditionalPreservationFruitVegetables
local BulkBags = require "TraditionalPreservationCore/BulkBags"
local Action = require "TraditionalPreservationCore/Action"

M.PASTA_DOUGH = "TraditionalPreservationFruitVegetables.PastaDough"
M.FRESH_PASTA = "TraditionalPreservationFruitVegetables.FreshPasta"
M.DRIED_PASTA = "TraditionalPreservationFruitVegetables.DriedPasta"   -- old saves only
M.PASTA = "Base.Pasta"
M.PASTA_PORTION_USES = 10     -- one portion, one vanilla Place Pasta (item 10 tags[base:pasta])
M.PASTA_PORTIONS = 6          -- a full vanilla Pasta: 60 uses

-- A Pasta's portions.
function M.pastaPortions(pasta)
    return math.floor(pasta:getCurrentUses() / M.PASTA_PORTION_USES + 0.5)
end

-- A vanilla Pasta holding n sixths of a full one's food: every value vanilla scales with its uses, by the same share
-- (TP Core's BulkBags.VALUES), so its weight follows too.
function M.pastaOf(n)
    local pasta = instanceItem(M.PASTA)
    local share = n / M.PASTA_PORTIONS
    for _, value in ipairs(BulkBags.VALUES) do
        local get, set = value[1], value[2]
        pasta[set](pasta, pasta[get](pasta) * share)
    end
    return pasta
end

-- Old Dried Pasta carried by a character becomes a one-portion Pasta each. Returns how many.
function M.convertDriedPasta(character)
    local items = character:getInventory():getAllTypeRecurse(M.DRIED_PASTA)
    local found = {}
    for i = 0, items:size() - 1 do table.insert(found, items:get(i)) end
    for _, item in ipairs(found) do Action.replaceItem(item, M.pastaOf(1)) end
    return #found
end
