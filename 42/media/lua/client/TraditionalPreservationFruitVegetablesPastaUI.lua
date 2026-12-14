-- Traditional Preservation (Fruits and Vegetables): Pack Pasta on loose Dried Pasta's right-click menu
-- (TraditionalPreservationFruitVegetablesPasta.lua). One row takes every loose portion carried, and the selected ones
-- brought in first: part Pasta bags topped up, then a Paper Bag each further 6. Then the pasta's part of the Drying
-- Frame's menu and window.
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
    option.iconTexture = getTexture("media/textures/Item_EggPastaDried.png")
    if plan.packed == 0 then return UI.disable(option, getText("IGUI_" .. P .. "_PackPastaNoBag")) end
    if plan.left > 0 then UI.tooltip(option, say("IGUI_" .. P .. "_PackPastaLeft", plan.left)) end
end)

-- Drying on TP Core's Drying Frame: the pasta's part of its menu and window (Core's RackUI;
-- TraditionalPreservationFruitVegetablesPastaDrying.lua).
local CoreRackUI = require "TraditionalPreservationCore/RackUI"
local Rack = require "TraditionalPreservationCore/Rack"
local InfoWindow = require "TraditionalPreservationCore/InfoWindow"
local Weather = require "TraditionalPreservationCore/Weather"
local Holds = require "TraditionalPreservationCore/Holds"

local KEY = "IGUI_" .. P .. "_"
local DONE_COLOUR, ROTTEN_COLOUR = { 0.35, 0.7, 0.35 }, { 0.6, 0.3, 0.25 }
local GOOD_COLOUR, SLOW_COLOUR = { 0.35, 0.6, 0.3 }, { 0.75, 0.55, 0.2 }
local LOAD_COLOUR = { 0.59, 0.51, 0.39 }
local REFUSALS = { PastaRotten = KEY .. "PastaDryRotten", PastaFrameOnly = KEY .. "PastaDryFrameOnly" }

local function ledgerNow()
    return M.fillPastaLedger(M.getLedger())
end

-- Hours until dry at its speed now; nil when nothing dries it.
local function hoursLeft(piece, ledger)
    local speed = M.pastaRate(piece, ledger)
    if speed <= 0 then return nil end
    return math.max(M.PASTA_DRY_HOURS - piece.dried, 0) / speed
end

local function iconOfType(fullType)
    local script = getScriptManager():FindItem(fullType)
    return script and script:getNormalTexture()
end

-- One list row for a hanging portion (TP Core's PieceList row), under its own tab: its share dried and the time left,
-- as the rack's rows. Wet and not drying it is spoiling.
local function pastaRow(piece, ledger)
    local share, rotten = M.pastaProgress(piece)
    local row = { name = getItemNameFromFullType(M.pastaOutputType(piece)), tab = getText(KEY .. "PastaDryTab"),
        tabOrder = 60, share = share, colour = GOOD_COLOUR, icon = iconOfType(M.pastaOutputType(piece)) }
    local left = hoursLeft(piece, ledger)
    if rotten then
        row.text, row.colour, row.spoiling = getText(KEY .. "PastaDryRottenRow"), ROTTEN_COLOUR, true
    elseif piece.dried >= M.PASTA_DRY_HOURS then
        row.text, row.colour = getText(KEY .. "PastaDryDone"), DONE_COLOUR
    elseif left then
        row.text = UI.say(KEY .. "PastaDryIn", UI.percent(share), UI.shortDuration(left))
    else
        row.text, row.colour, row.stopped, row.spoiling = UI.say(KEY .. "PastaDryStopped", UI.percent(share)), SLOW_COLOUR, true, true
        row.warning = getText(KEY .. "PastaDryWarnWet")
    end
    return row
end

-- The band, the worst first: empty, rotten or stalled while wet, all dry, else drying.
local function band(rows)
    local count, spoiling, done = #rows, 0, 0
    for _, row in ipairs(rows) do
        if row.spoiling then spoiling = spoiling + 1 end
        if row.colour == DONE_COLOUR then done = done + 1 end
    end
    if count == 0 then return { KEY .. "PastaBandEmpty", getText(KEY .. "PastaBandEmptyText"), InfoWindow.BAND_IDLE } end
    if spoiling > 0 then
        return { KEY .. "PastaBandSpoiling", UI.say(KEY .. "PastaBandSpoilingText", tostring(spoiling), tostring(count)), InfoWindow.BAND_AT_RISK }
    end
    if done == count then return { KEY .. "PastaBandDone", getText(KEY .. "PastaBandDoneText"), InfoWindow.BAND_WORKING } end
    return { KEY .. "PastaBandDrying", UI.say(KEY .. "PastaBandDryingText", tostring(done), tostring(count)), InfoWindow.BAND_WORKING }
end

-- The load as cells, the whole rack's.
local function holding(rack, hanger)
    local limits = Rack.LIMITS[hanger.name]
    local count, weight = Rack.count(rack), Rack.weight(rack)
    return { kind = "cells", name = getText(KEY .. "PastaLoad"),
        amount = UI.say(KEY .. "PastaLoadWeight", string.format("%.1f", weight), tostring(limits.total)),
        state = UI.say(KEY .. "PastaLoadPieces", tostring(count), tostring(limits.pieces)),
        share = math.max(count / limits.pieces, weight / limits.total), colour = LOAD_COLOUR }
end

-- Why Take Done is greyed: nothing hangs, or when the first will be dry (or that none dries now).
local function waitText(rack)
    if #(rack.pieces or {}) == 0 then return getText(KEY .. "PastaBandEmptyText") end
    local ledger, soonest = ledgerNow(), nil
    for _, piece in ipairs(rack.pieces) do
        local left = hoursLeft(piece, ledger)
        if left and (not soonest or left < soonest) then soonest = left end
    end
    return soonest and UI.say(KEY .. "PastaNoneDry", UI.durationText(soonest)) or getText(KEY .. "PastaNoneDryStopped")
end

local function view(station, rack, place)
    local ledger = ledgerNow()
    local hanger = Rack.hangerOf(station)
    local rows = {}
    for _, piece in ipairs(rack.pieces or {}) do
        local row = pastaRow(piece, ledger)
        row.pieceId = piece.id
        table.insert(rows, row)
    end
    local ledgerPlace = M.pastaLedgerPlace(place)
    local stationRows = {}
    if M.PASTA_OUTSIDE_AIR[ledgerPlace] then
        table.insert(stationRows, { KEY .. "PastaHumidity", UI.percent(ledger.pastaHumidity or 0) })
    end
    local notes = { getText(KEY .. "PastaNoteDrag"), getText(KEY .. "PastaNoteAir") }
    return { band = band(rows), place = place, temperature = Weather.placeTemperature(ledger, ledgerPlace),
        stationRows = stationRows, holding = holding(rack, hanger), pieces = rows, notes = notes,
        doneIds = Rack.pieceIds(rack, true), allIds = Rack.pieceIds(rack), waitText = waitText(rack),
        doneIcon = CoreRackUI.firstDoneIcon(rack) }
end

local function refusalText(word)
    return getText(REFUSALS[word] or (KEY .. word))
end

-- The pieces of items that fit the rack's room, and the first refusal among the rest.
local function fitting(rack, hanger, items)
    local limits = Rack.LIMITS[hanger.name]
    local count, weight = Rack.count(rack), Rack.weight(rack)
    local take, takeWeight, refused = {}, weight, nil
    for _, item in ipairs(items) do
        local why = M.pastaRefusal(item, hanger)
        if why then
            refused = refused or refusalText(why)
        elseif count + #take >= limits.pieces or takeWeight + item:getActualWeight() > limits.total then
            refused = refused or getText(KEY .. "PastaRackFull")
        else
            table.insert(take, item)
            takeWeight = takeWeight + item:getActualWeight()
        end
    end
    return take, refused, count, weight, takeWeight, limits
end

-- The Hang Pasta submenu: one row, every Fresh Pasta carried that fits.
local function hangGroups(rack, hanger, place, playerObj)
    local items = UI.findItems(playerObj, function(item) return item:getFullType() == M.FRESH_PASTA end)
    if #items == 0 then return {} end
    local take, refused = fitting(rack, hanger, items)
    local row = { label = getItemNameFromFullType(M.FRESH_PASTA), icon = items[1]:getTexture(),
        pieces = #take > 0 and take or items, room = #take, refusal = #take == 0 and refused or nil,
        noRoom = getText(KEY .. "PastaRackFull"), help = getText(KEY .. "PastaHangHelp") }
    return { { group = M.PASTA_DRY_KIND, label = getText("ContextMenu_" .. P .. "_RackHang_pasta"), rows = { row },
        refusal = row.refusal } }
end

-- A drag onto the frame's cells: the Fresh Pasta it would hang, by the menu's rules.
local function dropJudge(rack, hanger, place, items)
    local take, refused, count, weight, takeWeight, limits = fitting(rack, hanger, items)
    if #take == 0 then return { take = take, lines = { refused or getText(KEY .. "PastaRackFull") }, refused = refused, cells = 0 } end
    local function share(c, w) return math.max(c / limits.pieces, w / limits.total) end
    return { take = take, lines = { UI.say(KEY .. "PastaDropHang", tostring(#take), tostring(#items)) },
        refused = #take < #items and refused or nil,
        cells = Holds.filledCells({ share = share(count + #take, takeWeight) }) - Holds.filledCells({ share = share(count, weight) }) }
end

CoreRackUI.kind(M.PASTA_DRY_KIND, { view = view, hangGroups = hangGroups, dropJudge = dropJudge, waitText = waitText })
