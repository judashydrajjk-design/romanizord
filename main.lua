-- =========================================================
-- [MACRO] FOLLOW ATTACK (SHUNKA + TELEPORT)
-- =========================================================
do
    local afCharacterName = g_game.getCharacterName()
    local afIcon
    local afNextFollow = 0
    local afNextSpellAttempt = 0
    local afTeleportDelay = 3000

    storage.cooldowns = storage.cooldowns or {}
    storage.cooldowns[afCharacterName] = storage.cooldowns[afCharacterName] or {}
    local afCooldowns = storage.cooldowns[afCharacterName]
    afCooldowns.teleport = afCooldowns.teleport or 0
    afCooldowns.shunkanido = afCooldowns.shunkanido or 0

    local afFollowMacro = macro(50, function(self)
        local enabled = self:isOn()
        if afIcon then
            afIcon:setColor(enabled and "#00FF00" or "#FF0000")
        end
        if not enabled then
            g_game.setChaseMode(0)
            return
        end
        g_game.setChaseMode(1)
        local target = g_game.getAttackingCreature()
        if not target or not target:isPlayer() then return end
        local playerPos = player:getPosition()
        local targetPos = target:getPosition()
        if not playerPos or not targetPos then return end
        local distance = getDistanceBetween(playerPos, targetPos)
        if distance > 1 and afNextFollow < now then
            g_game.follow(target)
            g_game.attack(target)
            afNextFollow = now + 300
        end
    end)

    afIcon = addIcon(
        "Attack Follow",
        { item = 7471, text = "FOLLOW-ATK" },
        afFollowMacro
    )
    afIcon:breakAnchors()
    afIcon:move(210, 300)

    macro(100, function()
        if not afFollowMacro:isOn() then return end
        if now < afNextSpellAttempt then return end
        local target = g_game.getAttackingCreature()
        if not target or not target:isPlayer() then return end
        local playerPos = player:getPosition()
        local targetPos = target:getPosition()
        if not playerPos or not targetPos then return end
        local distance = getDistanceBetween(playerPos, targetPos)
        local spell
        if distance > 2 and distance < 5 then
            if afCooldowns.teleport <= now then
                spell = "Teleport"
            end
        elseif distance >= 5 and distance <= 8 then
            if afCooldowns.shunkanido <= os.time() then
                spell = "Shunkanido"
            end
        elseif distance > 1 and target:canShoot(15) then
            local path = findPath(playerPos, targetPos, 15)
            if not path then
                if distance < 5 and afCooldowns.teleport <= now then
                    spell = "Teleport"
                elseif distance >= 5 and afCooldowns.shunkanido <= os.time() then
                    spell = "Shunkanido"
                end
            end
        end
        if not spell then return end
        if tyrBot then
            tyrBot.comboDelay = now + 300
        end
        say(spell)
        afNextSpellAttempt = now + 500
    end)

    onTalk(function(name, level, mode, text)
        if mode ~= 44 or name ~= afCharacterName then return end
        text = text:trim():lower()
        if text == "teleport" then
            afCooldowns.teleport = now + afTeleportDelay
        elseif text == "shunkanido" then
            afCooldowns.shunkanido = os.time() + 10
        end
    end)
end
-- =========================================================

