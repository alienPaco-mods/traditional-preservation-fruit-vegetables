-- Traditional Preservation (Fruits and Vegetables): beet syrup on the player's side
-- (TraditionalPreservationFruitVegetablesSyrup.lua). Put Beets in a Pot on a beet's right-click menu and on a pot's,
-- Put Beets in the Cauldron on the Stone Hearth's (TP Core's ItemFluidUI and CauldronUI, as tomatoes), each beet
-- taking its water from the clean water carried; Press Beet Mash on a pot of cooked mash and on the Stone Hearth's
-- menu; the cauldron's notes in Stone Hearth Info. Bottling is a recipe (Bottle Beet Syrup).
require "TimedActions/TPPressBeetMash"
require "TraditionalPreservationFruitVegetables"
local M = TraditionalPreservationFruitVegetables
local UI = require "TraditionalPreservationCore/UI"
local ItemFluidUI = require "TraditionalPreservationCore/ItemFluidUI"
local CauldronUI = require "TraditionalPreservationCore/CauldronUI"
local CauldronFluid = require "TraditionalPreservationCore/CauldronFluid"

local P = "TraditionalPreservationFruitVegetables"
local say = UI.say
local BEET_ICON = "Item_SugarBeets"
local PRESS_ICON = "media/textures/Item_BeetPulp.png"

local function beetRefusal(playerObj)
    if playerObj:getPerkLevel(Perks.Cooking) < M.SYRUP_SKILL then return getText("IGUI_" .. P .. "_BeetSkill") end
    if M.beetsWaterFor(playerObj) < 1 then return getText("IGUI_" .. P .. "_BeetNoWater") end
end

ItemFluidUI.addPieces({
    title = getText("ContextMenu_" .. P .. "_BeetsInPot"),
    icon = BEET_ICON,
    vesselTitle = function(count) return say("ContextMenu_" .. P .. "_BeetsIntoPot", tostring(count)) end,
    vesselIcon = BEET_ICON,
    items = M.SUGAR_BEETS,
    fluid = M.RAW_BEET_MASH,
    pieceMl = M.BEET_PIECE_ML,
    hoursLeft = M.beetHoursLeft,
    vessels = M.PASTE_POTS,
    label = function(pot, count) return say("ContextMenu_" .. P .. "_BeetPotRow", pot:getDisplayName(), tostring(count)) end,
    help = getText("IGUI_" .. P .. "_BeetPotHelp"),
    noRoom = getText("IGUI_" .. P .. "_BeetPotNoRoom"),
    noVessel = getText("IGUI_" .. P .. "_BeetNoPot"),
    refusal = beetRefusal,
    most = M.beetsWaterFor,
    after = M.takeBeetWater,
})

CauldronUI.addPieces({
    title = getText("ContextMenu_" .. P .. "_BeetsInCauldron"),
    icon = BEET_ICON,
    pieceMl = M.BEET_PIECE_ML,
    hoursLeft = M.beetHoursLeft,
    fluidRows = { { fluid = M.RAW_BEET_MASH, items = M.SUGAR_BEETS, label = function(count)
        return say("ContextMenu_" .. P .. "_BeetPieces", tostring(count))
    end } },
    help = getText("IGUI_" .. P .. "_BeetCauldronHelp"),
    noRoom = getText("IGUI_" .. P .. "_BeetCauldronNoRoom"),
    refusal = beetRefusal,
    most = M.beetsWaterFor,
    after = M.takeBeetWater,
})

-- Press Beet Mash: a row with its cloth, or greyed with why. ml the mash's.
local function pressOption(context, playerObj, ml, onPress)
    local option = context:addOption(getText("ContextMenu_" .. P .. "_PressBeetMash"), nil, onPress)
    option.iconTexture = getTexture(PRESS_ICON)
    local cloth = M.pressCloth(playerObj:getInventory())
    if not cloth then return UI.disable(option, getText("IGUI_" .. P .. "_PressNoCloth")) end
    UI.tooltip(option, say("IGUI_" .. P .. "_PressHelp", UI.itemName(cloth), string.format("%.1f", ml / 1000), tostring(M.pulpFor(ml))))
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local pot = UI.firstSelected(items, function(item) return M.potMashMl(item) > 0 end)
    if not pot then return end
    local playerObj = getSpecificPlayer(playerNum)
    pressOption(context, playerObj, M.potMashMl(pot), function()
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, pot)
        ISTimedActionQueue.add(TPPressBeetMash:new(playerObj, pot))
    end)
end)

CauldronUI.addMenu(function(menu, playerObj, fire, cauldron)
    if (cauldron.ml or 0) <= 0 or cauldron.fluid ~= M.BEET_MASH then return end
    pressOption(menu, playerObj, cauldron.ml, function()
        if not luautils.walkAdj(playerObj, fire:getSquare(), true) then return end
        ISTimedActionQueue.add(TPPressBeetMash:new(playerObj, fire, true))
    end)
end)

CauldronUI.addNotes(function(fireView, notes)
    local cauldron = fireView.part
    if (cauldron.ml or 0) <= 0 then return end
    local now = getGameTime():getWorldAgeHours()
    if cauldron.fluid == M.RAW_BEET_MASH then
        table.insert(notes, say("IGUI_" .. P .. "_MashCooking", UI.hoursText(CauldronFluid.hoursToTurn(cauldron) or 0),
            UI.hoursText(math.max((cauldron.offAt or now) - now, 0))))
    elseif cauldron.fluid == M.BEET_MASH then
        table.insert(notes, getText("IGUI_" .. P .. "_MashCooked"))
    elseif cauldron.fluid == M.BEET_JUICE then
        table.insert(notes, say("IGUI_" .. P .. "_JuiceCooking", UI.hoursText(CauldronFluid.hoursToTurn(cauldron) or 0)))
    elseif cauldron.fluid == M.BEET_SYRUP then
        table.insert(notes, getText("IGUI_" .. P .. "_SyrupCooked"))
    elseif cauldron.fluid == M.ROTTEN_BEET_MASH then
        table.insert(notes, getText("IGUI_" .. P .. "_MashRotten"))
    elseif cauldron.fluid == M.MOULDY_BEET_SYRUP then
        table.insert(notes, getText("IGUI_" .. P .. "_SyrupMouldy"))
    end
end)
