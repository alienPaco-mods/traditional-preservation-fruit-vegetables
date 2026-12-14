-- Traditional Preservation (Fruits and Vegetables): Pack Pasta on loose Dried Pasta's right-click menu
-- (TraditionalPreservationFruitVegetablesPasta.lua). One row takes every loose portion carried, and the selected ones
-- brought in first: part Pasta bags topped up, then a Paper Bag each further 6.
require "TimedActions/TPPackPasta"
require "TraditionalPreservationFruitVegetables"
local M = TraditionalPreservationFruitVegetables
local UI = require "TraditionalPreservationCore/UI"

local P = "TraditionalPreservationFruitVegetables"
local say = UI.say

local function onPack(playerObj, selected, portions)
    for _, item in ipairs(selected) do ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item) end
    ISTimedActionQueue.add(TPPackPasta:new(playerObj, portions))
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local playerObj = getSpecificPlayer(playerNum)
    local selected = {}
    for _, entry in ipairs(items) do
        for _, item in ipairs(entry.items or { entry }) do
            if item:getFullType() == M.DRIED_PASTA then
                local seen = false
                for _, other in ipairs(selected) do if other == item then seen = true end end
                if not seen then table.insert(selected, item) end
            end
        end
    end
    if #selected == 0 then return end
    local carried, bags, paperBags = M.pastaPackItems(playerObj)
    local loose = #carried
    local inventory = playerObj:getInventory()
    for _, item in ipairs(selected) do
        if not inventory:containsRecursive(item) then loose = loose + 1 end
    end
    local plan = M.pastaPackPlan(loose, bags, #paperBags)
    local option = context:addOption(say("ContextMenu_" .. P .. "_PackPasta", plan.packed > 0 and plan.packed or loose),
        playerObj, onPack, selected, plan.packed)
    option.iconTexture = getTexture("Item_SpagettiRaw")
    if plan.packed == 0 then return UI.disable(option, getText("IGUI_" .. P .. "_PackPastaNoBag")) end
    if plan.left > 0 then UI.tooltip(option, say("IGUI_" .. P .. "_PackPastaLeft", plan.left)) end
end)
