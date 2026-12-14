-- Traditional Preservation (Fruits and Vegetables): packs every loose Dried Pasta carried into vanilla Pasta bags,
-- part bags topped up first, then a Paper Bag a further 6 portions (TraditionalPreservationFruitVegetablesPasta.lua,
-- M.packPasta).
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationFruitVegetables"

TPPackPasta = ISBaseTimedAction:derive("TPPackPasta")

local M = TraditionalPreservationFruitVegetables
local Action = require "TraditionalPreservationCore/Action"
local DURATION = 20   -- a portion

function TPPackPasta:isValid()
    local portions, bags, paperBags = M.pastaPackItems(self.character)
    return M.pastaPackPlan(#portions, bags, #paperBags).packed > 0
end

function TPPackPasta:start()
    self:setActionAnim("Loot")
end

function TPPackPasta:complete()
    M.packPasta(self.character)
    return true
end

function TPPackPasta:perform()
    ISBaseTimedAction.perform(self)
end

function TPPackPasta:getDuration()
    return Action.duration(self.character, DURATION * self.portions)
end

function TPPackPasta:new(character, portions)
    local o = ISBaseTimedAction.new(self, character)
    o.portions = portions
    o.maxTime = o:getDuration()
    return o
end
