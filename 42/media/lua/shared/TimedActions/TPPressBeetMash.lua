-- Traditional Preservation (Fruits and Vegetables): Press Beet Mash (TraditionalPreservationFruitVegetablesSyrup)
-- through a carried cloth: the cooked mash in a carried pot or saucepan (pot) or the Stone Hearth's cauldron (fire)
-- becomes Beet Juice where it is, and the Beet Pulp comes out. The cloth is kept.
require "TimedActions/ISBaseTimedAction"
require "TraditionalPreservationFruitVegetables"

TPPressBeetMash = ISBaseTimedAction:derive("TPPressBeetMash")

local M = TraditionalPreservationFruitVegetables
local Fire = require "TraditionalPreservationCore/Fire"
local Action = require "TraditionalPreservationCore/Action"
local TICKS = 200

function TPPressBeetMash:isValid()
    local inventory = self.character:getInventory()
    if not M.pressCloth(inventory) then return false end
    if self.pot then return inventory:containsRecursive(self.pot) and M.potMashMl(self.pot) > 0 end
    local cauldron = self.fire:getSquare() and Fire.kettleOf(self.fire)
    return cauldron ~= nil and cauldron.fluid == M.BEET_MASH
end

function TPPressBeetMash:waitToStart()
    if self.fire then self.character:faceThisObject(self.fire) end
    return self.character:shouldBeTurning()
end

function TPPressBeetMash:start()
    self:setActionAnim("Loot")
end

function TPPressBeetMash:complete()
    local inventory = self.character:getInventory()
    local pulp
    if self.pot then
        pulp = M.pressPot(self.pot, inventory)
    else
        local cauldron, kettle = Fire.kettleNow(self.fire)
        pulp = cauldron and M.pressCauldron(cauldron, inventory, getGameTime():getWorldAgeHours(), kettle) or 0
        Fire.redraw(self.fire)
    end
    if pulp > 0 then Action.addXp(self.character, { "Cooking", M.PRESS_XP }) end
    return true
end

function TPPressBeetMash:perform()
    ISBaseTimedAction.perform(self)
end

function TPPressBeetMash:getDuration()
    return Action.duration(self.character, TICKS)
end

-- target: a carried pot or saucepan, or a fire with the cauldron (fromFire true).
function TPPressBeetMash:new(character, target, fromFire)
    local o = ISBaseTimedAction.new(self, character)
    if fromFire then o.fire = target else o.pot = target end
    o.maxTime = o:getDuration()
    return o
end
