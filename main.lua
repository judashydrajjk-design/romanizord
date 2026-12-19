-- =========================================================
-- [MACRO] AUTO !FRAGS / !PVP OFF
-- =========================================================
do
    local stopPvp
    local lastAlarm

    onTextMessage(function(mode, text)
        if text:lower():find('was not justified') then
            stopPvp = nil
        end
        if not text:match("atualmente tem %d+ frags no dia") then return end
        local numbersOnMessage = {}
        for _, token in ipairs(text:split(" ")) do
            local asNumber = tonumber(token)
            if asNumber ~= nil then
                table.insert(numbersOnMessage, asNumber)
            end
        end
        stopPvp = false
        local maximumFrags = {6, 14, 30}
        for index, currentFrag in ipairs(numbersOnMessage) do
            if currentFrag >= maximumFrags[index] then
                stopPvp = true
                break
            end
        end
        say(tr("!pvp %s", stopPvp and "off" or "on"))
    end)

    macro(1000, function()
        if stopPvp == nil then
            say("!frags")
            return
        end
        if stopPvp == true then
            if (lastAlarm or 0) < os.time() then
                playSound("/sounds/alarm.ogg")
                lastAlarm = os.time() + 15
            end
            say("!pvp off")
        end
    end)
end

-- =========================================================
-- [MACRO] AUTO SAY (ABA CAVE)
-- =========================================================
do
    setDefaultTab('Cave')
    macro(1, "Auto Say", function()
        say(storage.Spells)
    end)
    addTextEdit("Spells", storage.Spells or "POWER DOWN", function(widget, text)
        storage.Spells = text
    end)
end


-- =========================================================
-- [MACRO] ANTI-RED (ABA CAVE)
-- =========================================================
do
    setDefaultTab('Cave')
    local function Combo()
        if not g_game.isAttacking() then return false end
        say(storage.magiaantired)
    end
    local timeArea
    local MonstersCount

    macro(1, 'Anti-Red', function()
        MonstersCount = 0
        for _, x in ipairs(getSpectators(true)) do
            local checkPosz = math.abs(x:getPosition().z - player:getPosition().z)
            if checkPosz <= 3 then
                if (x:isPlayer() and x ~= player and x:getEmblem() ~= 1 and x:getShield() < 3) or player:getSkull() >= 3 then
                    timeArea = now + 30
                elseif checkPosz == 0 and x:isMonster() and getDistanceBetween(x:getPosition(), player:getPosition()) <= 2 then
                    MonstersCount = MonstersCount + 1
                end
            end
        end
        if MonstersCount > 1 and (not timeArea or timeArea < now) then
            say(storage.antiredarea)
        else
            Combo()
        end
    end)
    addTextEdit("ManatrainText", storage.magiaantired or "magia target", function(widget, text)
        storage.magiaantired = text
    end)
    addTextEdit("ManatrainTextArea", storage.antiredarea or "magia area", function(widget, text)
        storage.antiredarea = text
    end)
end


-- =========================================================
-- [MACRO] PLAYER DETECTED
-- =========================================================
setDefaultTab('Main')
do
    local lastPlayerDetected = 0
    macro(100, "Player Detected", function()
        for _, creature in pairs(getSpectators(pos)) do
            if creature:isPlayer() and creature:getId() ~= player:getId() and creature:getEmblem() ~= 1 then
                playSound("/sounds/Player_Detected.ogg")
                g_window.setTitle(player:getName() .. ' - PLAYER DETECTED!')
                lastPlayerDetected = now + 10000
                delay(1500)
                break
            end
        end
    end)
    macro(100, function()
        if lastPlayerDetected < now then
            g_window.setTitle(player:getName())
        end
    end)
end



