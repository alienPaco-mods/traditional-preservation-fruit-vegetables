-- Traditional Preservation (Fruits and Vegetables): Fresh Pasta dried on TP Core's Drying Frame (Rack.kind "pasta";
-- NewChains_Design section 6, user 2026-12-14). Only Fresh Pasta hangs, only on the frame. It dries by the frame's
-- place on this mod's ledger: PASTA_DRY_HOURS at full speed (15-25 C), half at 10 C, nothing at 5 C or below; in
-- moving air only: the open and under a roof full, a room with a window open at the series' indoor rate, a shut room
-- or a basement not at all (still air); damp outside air slows it to nothing at PASTA_DAMP_STOP, and in the open
-- nothing dries while it rains. By a fire (TP Core's Fireside) at the fire's heat, the fire drawing the air (a shut room
-- dries as an aired one) and the air dry. While wet it keeps its Fresh Pasta days, its hours counting by how wet it
-- still is, squared (Yeast's cakes, Fish & Meat's glue): at full speed it spends about 8 of its 48 hours to rotten.
-- Taken down dry it is a one-portion vanilla Pasta (M.pastaOf); before that it comes off as Fresh Pasta, its drying kept on it to go on when hung
-- again. The weather it needs past a temperature (humidity, rain) is this mod's own reading (M.recordPastaWeather).
local M = TraditionalPreservationFruitVegetables
local Weather = require "TraditionalPreservationCore/Weather"
local Fireside = require "TraditionalPreservationCore/Fireside"
local Rack = require "TraditionalPreservationCore/Rack"
local Tiles = require "TraditionalPreservationFruitVegetables/Tiles"

M.PASTA_DRY_KIND = "pasta"
M.PASTA_DRY_HOURS = 24
M.PASTA_DRY_CURVE = { { 5, 0 }, { 10, 0.5 }, { 15, 1 } }
-- By place: still air dries nothing (a shut room, a basement); an open window at the series' indoor rate.
M.PASTA_PLACE_SPEED = { Open = 1, Covered = 1, AiredRoom = 0.65, Sheltered = 0, Basement = 0 }
M.PASTA_OUTSIDE_AIR = { Open = true, Covered = true, AiredRoom = true }
-- Damp outside air: full below PASTA_DAMP_FROM humidity, nothing from PASTA_DAMP_STOP, straight between.
M.PASTA_DAMP_FROM, M.PASTA_DAMP_STOP = 0.6, 0.9
-- Fresh Pasta's hours to stale and to rotten (its DaysFresh 1, DaysTotallyRotten 2).
M.PASTA_STALE_HOURS, M.PASTA_ROTTEN_HOURS = 24, 48
-- Save key on Fresh Pasta taken down early: the hours it dried.
M.PASTA_DRIED_KEY = "tpfvPastaDried"
M.PASTA_PROCESS = "pastaDry"

function M.pastaDryRate(celsius, place, humidity, raining)
    if place == "Open" and raining then return 0 end
    local rate = Weather.curve(M.PASTA_DRY_CURVE, celsius) * (M.PASTA_PLACE_SPEED[place] or 0)
    if M.PASTA_OUTSIDE_AIR[place] and humidity and humidity > M.PASTA_DAMP_FROM then
        rate = rate * math.max(1 - (humidity - M.PASTA_DAMP_FROM) / (M.PASTA_DAMP_STOP - M.PASTA_DAMP_FROM), 0)
    end
    return rate
end

-- By a fire: its heat, the air it draws (at least an aired room's speed) and dry.
function M.pastaFireRate(celsius, placeWithoutFire)
    local speed = math.max(M.PASTA_PLACE_SPEED[placeWithoutFire] or 0, M.PASTA_PLACE_SPEED.AiredRoom)
    return Weather.curve(M.PASTA_DRY_CURVE, celsius) * speed
end

-- A ledger from before this total has none: it starts at nothing.
function M.fillPastaLedger(ledger)
    for _, place in ipairs(Weather.PLACES) do
        local key = M.PASTA_PROCESS .. place
        ledger[key] = ledger[key] or 0
    end
    return ledger
end

-- One reading (each place's temperature already moved on by M.advance): the hours since the last at each place's
-- rate now, added to its total.
function M.recordPastaWeather(ledger, now, humidity, raining)
    M.fillPastaLedger(ledger)
    local hours = now - (ledger.pastaHour or now)
    ledger.pastaHour = now
    ledger.pastaHumidity = humidity
    for _, place in ipairs(Weather.PLACES) do
        local rate = M.pastaDryRate(Weather.placeTemperature(ledger, place), place, humidity, raining)
        ledger[M.PASTA_PROCESS .. place .. "Rate"] = rate
        if hours > 0 then ledger[M.PASTA_PROCESS .. place] = ledger[M.PASTA_PROCESS .. place] + rate * hours end
    end
end

-- Where a frame stands, as the ledger keeps it: one of Weather's places, else a shut room's.
function M.pastaLedgerPlace(place)
    for _, known in ipairs(Weather.PLACES) do
        if known == place then return place end
    end
    return "Sheltered"
end

-- Why Fresh Pasta can't hang here, or nil: rotten ("PastaRotten"), off the frame ("PastaFrameOnly").
function M.pastaRefusal(item, hanger)
    if item:isRotten() then return "PastaRotten" end
    if hanger and hanger.name ~= "frame" then return "PastaFrameOnly" end
    return nil
end

local function newPiece(item, place, now, ledger)
    ledger = M.fillPastaLedger(ledger or M.getLedger())
    return { fullType = M.FRESH_PASTA, weight = item:getActualWeight(), name = item:getDisplayName(),
        kept = item:getAge() * 24, dried = item:getModData()[M.PASTA_DRIED_KEY] or 0, place = place, seen = now,
        marks = { [M.PASTA_PROCESS] = Weather.mark({}, ledger, M.PASTA_PROCESS) } }
end

-- Its wetness: 1 just hung, 0 dry.
function M.pastaWet(dried)
    return 1 - math.min(dried / M.PASTA_DRY_HOURS, 1)
end

-- A hanging piece's drying rate now: by the fire noted at its last look while its fuel lasts, else its place's.
function M.pastaRate(piece, ledger, now)
    now = now or getGameTime():getWorldAgeHours()
    if piece.firePlace and (piece.fireUntil == nil or piece.fireUntil > now) then
        return M.pastaFireRate(Fireside.fireC(piece.firePlace, ledger) or 0, piece.placeWithoutFire)
    end
    return ledger[M.PASTA_PROCESS .. M.pastaLedgerPlace(piece.place) .. "Rate"] or 0
end

-- One stretch of a hanging piece up to now; returns whether it dried at all. Its kept hours grow by the stretch times
-- the mean of its wetness squared over it (from the wetness at its start to its end); a dry piece keeps no more.
local function stepPiece(piece, place, now, ledger, fireside)
    ledger = M.fillPastaLedger(ledger or M.getLedger())
    place = M.pastaLedgerPlace(place)
    piece.place = place
    local gain
    if piece.firePlace then
        gain = Fireside.catchUp(piece, piece.marks[M.PASTA_PROCESS], ledger, M.PASTA_PROCESS, piece.firePlace,
            function(celsius) return M.pastaFireRate(celsius, piece.placeWithoutFire) end)
    else
        gain = Weather.catchUp(piece.marks[M.PASTA_PROCESS], ledger, M.PASTA_PROCESS, place)
    end
    piece.firePlace = fireside and fireside.place or nil
    piece.fireUntil = fireside and fireside.untilHour or nil
    piece.placeWithoutFire = fireside and place or nil
    local seen = piece.seen or now
    piece.seen = now
    if piece.kept < M.PASTA_ROTTEN_HOURS then
        local was, after = M.pastaWet(piece.dried), M.pastaWet(piece.dried + gain)
        piece.kept = piece.kept + math.max(now - seen, 0) * (was * was + was * after + after * after) / 3
    end
    piece.dried = piece.dried + gain
    return gain > 0
end

-- Brings a hanging piece up to now (Core's Rack.update). A long stretch (the frame unloaded) is replayed hour by hour
-- from the ledger's history (Core's Weather.replay; user, 2026-12-15), so one that stalled and then dried rots as it
-- would have, and one that dried and then hung on stays dry. By a fire each hour keeps the fire noted at the last
-- look until its fuel ran out, then the place's own hours (Fireside.catchUp by the hour). Stops at done or rotten.
local function updatePiece(piece, place, now, _, ledger, fireside)
    if ledger or not piece.seen then return stepPiece(piece, place, now, ledger, fireside) end
    local noted = piece.firePlace and { place = piece.firePlace, untilHour = piece.fireUntil } or nil
    local moved = false
    Weather.replay(M.MOD_DATA_KEY, piece.seen, now, function(hour)
        if hour == now then
            moved = stepPiece(piece, place, now, nil, fireside) or moved
            return
        end
        moved = stepPiece(piece, noted and noted.place and piece.placeWithoutFire or place, hour, nil, noted) or moved
        return piece.dried < M.PASTA_DRY_HOURS and not M.pastaRotten(piece)
    end)
    return moved
end
Weather.keepHistory(M.MOD_DATA_KEY, { M.PASTA_PROCESS })

function M.pastaRotten(piece)
    return piece.kept >= M.PASTA_ROTTEN_HOURS and piece.dried < M.PASTA_DRY_HOURS
end

local function finished(piece)
    return piece.dried >= M.PASTA_DRY_HOURS or M.pastaRotten(piece)
end

function M.pastaProgress(piece)
    return math.min(piece.dried / M.PASTA_DRY_HOURS, 1), M.pastaRotten(piece)
end

-- What it comes down as: a one-portion vanilla Pasta once dry (rotten first stays rotten), else Fresh Pasta at its kept hours, its
-- drying kept on it.
function M.pastaOutput(piece)
    if piece.dried >= M.PASTA_DRY_HOURS and not M.pastaRotten(piece) then return M.pastaOf(1) end
    local item = instanceItem(M.FRESH_PASTA)
    item:setAge(math.min(piece.kept, M.PASTA_ROTTEN_HOURS) / 24)
    item:getModData()[M.PASTA_DRIED_KEY] = piece.dried
    return item
end

function M.pastaOutputType(piece)
    if piece.dried >= M.PASTA_DRY_HOURS and not M.pastaRotten(piece) then return M.PASTA end
    return M.FRESH_PASTA
end

-- A spot's look: rotten if any rotted, else wet while any is not yet dry, else dry.
local function spotLook(pieces)
    local look = 1
    for _, piece in ipairs(pieces) do
        if M.pastaRotten(piece) then return 2 end
        if piece.dried < M.PASTA_DRY_HOURS then look = 0 end
    end
    return look
end

-- A spot's sprite (Tiles.PASTA_SPOTS on: by look, then spot, then facing).
function M.pastaSpotSprite(look, slot, faceIndex)
    return Tiles.PREFIX .. (Tiles.PASTA_SPOTS + (look * Tiles.FRAME_SPOTS + slot - 1) * Tiles.FACE_COUNT + faceIndex)
end

Rack.kind({
    id = M.PASTA_DRY_KIND,
    owner = "FruitVegetables",
    takes = function(item) return item:getFullType() == M.FRESH_PASTA end,
    refusal = M.pastaRefusal,
    piece = newPiece,
    update = updatePiece,
    finished = finished,
    progress = M.pastaProgress,
    output = M.pastaOutput,
    outputType = M.pastaOutputType,
    group = function() return 0 end,
    spot = spotLook,
    sprite = function(_, look, slot, faceIndex) return M.pastaSpotSprite(look, slot, faceIndex) end,
})
