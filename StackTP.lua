setDefaultTab("Romani")
-- ================== CONFIGURACAO ==================
local TECLA = "F1"            -- tecla que dispara o stack (veja a nota abaixo)
local RAIO_MONSTRO = 2           -- monstro precisa estar ate 2 sqm do teleport/escada
local DIST_JA_PERTO = 1          -- colado no tp/escada = nao stacka
local RESTAURAR_TARGET = true    -- volta ao alvo que voce tinha antes
local MAGIC_LEVEL_MIN = 150      -- requisito do Shunkanido
local LEVEL_MIN = 400
-- ==================================================
if type(storage.cooldownTime) ~= "table" then
    storage.cooldownTime = {}
end
local g_keyboard = modules.corelib.g_keyboard
local isStacking = false
local currentVocation = nil
local vocationSpellAdded = false
local exhaustedTime = 0
local stackLockUntil = 0
local lastStackTargetId = nil
local lastStackCastAt = 0
local teleportIds = {
    [1949]=true,[1666]=true,[6207]=true,[1948]=true,[435]=true,[5542]=true,
    [6264]=true,[1646]=true,[1648]=true,[1678]=true,[5291]=true,[1680]=true,
    [6905]=true,[6262]=true,[1664]=true,[1067]=true,[6896]=true,[6205]=true,
    [1947]=true,[1958]=true,[1956]=true,[6915]=true,[1951]=true,[1954]=true,
    [1113]=true,[469]=true,[5258]=true,
    -- ids extras da sua macro de escadas
    [595]=true,[1678]=true,[13296]=true,[5111]=true,[7771]=true,[8657]=true,
    [8265]=true,[8263]=true,[7727]=true,[7725]=true,[8367]=true,
}
-- cooldown em segundos | exhaust em milissegundos
local stackSpells = {
    { name = "Shunkanido", cooldown = 10, distance = 7 },
    { name = "Teleport",   exhaust = 1000, distance = 4 },
}
local function isOnCooldown(spellName)
    return (storage.cooldownTime[spellName] or 0) > now
end
local function setCooldownTime(spellName, seconds)
    storage.cooldownTime[spellName] = now + seconds * 1000
end
local function setStacking(value)
    isStacking = value
    if keepTarget then keepTarget.isStacking = value end
    if value and tyrBot then tyrBot.comboDelay = now + 300 end
end
-- so monstros vivos
local function isValidTarget(creature)
    return creature
        and creature:isMonster()
        and creature:getHealthPercent() > 0
end
local function restorePreviousTarget(previous)
    if not RESTAURAR_TARGET or not previous then return false end
    local ok, creature = pcall(g_map.getCreatureById, previous:getId())
    if not ok or not creature or creature:getHealthPercent() <= 0 then
        return false
    end
    g_game.attack(creature)
    return true
end
local function clearMonsterTarget(monster, previous)
    local attacking = g_game.getAttackingCreature()
    if not attacking then
        restorePreviousTarget(previous)
        setStacking(false)
        return
    end
    if monster and attacking:getId() == monster:getId() then
        if not restorePreviousTarget(previous) then
            g_game.cancelAttack()
        end
    elseif attacking:isMonster()
        and not (previous and attacking:getId() == previous:getId()) then
        g_game.cancelAttack()
    end
    setStacking(false)
end
local function getStackingSpell()
    if not player then return nil end
    for _, spellData in ipairs(stackSpells) do
        if not isOnCooldown(spellData.name) then
            if spellData.name == "Teleport"
                or spellData.name == "Blazing Zephyr"
                or spellData.name == "Time Skip Vital Point Attack"
                or (player:getMagicLevel() >= MAGIC_LEVEL_MIN
                    and player:getLevel() >= LEVEL_MIN) then
                return spellData
            end
        end
    end
    return nil
end
local function getClosestTeleportTile()
    if not player then return nil end
    local playerPosition = player:getPosition()
    local closestTile, closestDistance = nil, math.huge
    for _, tile in pairs(g_map.getTiles(playerPosition.z)) do
        local tilePosition = tile:getPosition()
        local distance = getDistanceBetween(tilePosition, playerPosition)
        if distance < closestDistance then
            for _, item in ipairs(tile:getItems()) do
                if teleportIds[item:getId()] then
                    closestDistance = distance
                    closestTile = tilePosition
                    break
                end
            end
        end
    end
    return closestTile
end
local function getValidTargetNearTeleport()
    if not player then return nil end
    local teleportPosition = getClosestTeleportTile()
    if not teleportPosition then return nil end
    local playerPosition = player:getPosition()
    local playerDist = getDistanceBetween(playerPosition, teleportPosition)
    -- em cima ou do lado do tp/escada: nao stacka
    if playerDist <= DIST_JA_PERTO then return nil end
    local spell = getStackingSpell()
    if not spell then return nil end
    local best, bestToTp, bestToPlayer = nil, math.huge, math.huge
    for _, creature in ipairs(getSpectators(playerPosition.z)) do
        if isValidTarget(creature) then
            local cPos = creature:getPosition()
            local dTp = getDistanceBetween(cPos, teleportPosition)
            local dPlayer = getDistanceBetween(cPos, playerPosition)
            local melhor = dTp < bestToTp
                or (dTp == bestToTp and dPlayer <= bestToPlayer)
            if dTp <= RAIO_MONSTRO
                and dTp <= playerDist
                and dPlayer <= spell.distance
                and melhor then
                best, bestToTp, bestToPlayer = creature, dTp, dPlayer
            end
        end
    end
    return best
end
local function doStack()
    if not player or exhaustedTime >= now or stackLockUntil >= now then
        return false
    end
    local target = getValidTargetNearTeleport()
    if not target then
        setStacking(false)
        return false
    end
    setStacking(true)
    stackLockUntil = now + 180
    local current = g_game.getAttackingCreature()
    local previousTarget = nil
    if current and current:getId() ~= target:getId() then
        previousTarget = current
    end
    if not current or current:getId() ~= target:getId() then
        g_game.attack(target)
    end
    schedule(10, function()
        if not player or not target then
            setStacking(false)
            return
        end
        local distance = getDistanceBetween(player:getPosition(), target:getPosition())
        local spell = getStackingSpell()
        -- usa a magia de maior alcance disponivel; perto o bastante, usa Teleport
        if spell and distance > 4 then
            say(spell.name)
        else
            say("Teleport")
        end
        lastStackTargetId = target:getId()
        lastStackCastAt = now
        schedule(40, function()
            clearMonsterTarget(target, previousTarget)
        end)
    end)
    return true
end
local stackMacro = macro(50, "Stack Teleport", function()
    if g_keyboard.isKeyPressed(TECLA) then
        doStack()
        return
    end
    setStacking(false)
end)
macro(200, function()
    if not stackMacro.isOn() and isStacking then
        setStacking(false)
    end
end)
-- registra cooldown/exhaust quando voce fala a magia
onTalk(function(name, level, mode, text)
    if mode ~= 44 then return end
    if not player or name ~= player:getName() then return end
    text = text:trim():lower()
    for _, spellData in ipairs(stackSpells) do
        if spellData.name:trim():lower() == text then
            local cooldown = spellData.cooldown or 0
            local exhaust = spellData.exhaust or 1000
            if cooldown > 0 then
                setCooldownTime(spellData.name, cooldown)
            end
            exhaustedTime = now + exhaust - 250
            if not stackMacro.isOn() then break end
            schedule(50, function()
                local attacking = g_game.getAttackingCreature()
                if attacking and attacking:isMonster() then
                    local fezOScript = RESTAURAR_TARGET and (now - lastStackCastAt) < 1500
                    if not fezOScript or attacking:getId() == lastStackTargetId then
                        g_game.cancelAttack()
                    end
                end
                setStacking(false)
            end)
            break
        end
    end
end)
-- descobre a vocacao olhando para si mesmo ("You see yourself...")
onTextMessage(function(mode, text)
    if not text or not text:starts("You see yourself.") then return end
    local vocationWords, foundAre = {}, false
    for _, word in ipairs(text:split(" ")) do
        if foundAre then
            if word == "and" then break end
            if word:find("%.") then
                table.insert(vocationWords, word:sub(1, -2))
                break
            end
            table.insert(vocationWords, word)
        elseif word == "are" then
            foundAre = true
        end
    end
    if #vocationWords > 0 then
        currentVocation = table.concat(vocationWords, " ")
    end
end)
-- adiciona a magia da vocacao (prioridade maxima) assim que descobrir
macro(100, function(self)
    if currentVocation then
        if not vocationSpellAdded then
            if currentVocation == "Paikuhan" then
                table.insert(stackSpells, 1,
                    { name = "Blazing Zephyr", cooldown = 3, distance = 7 })
            elseif currentVocation == "Hitto" then
                table.insert(stackSpells, 1,
                    { name = "Time Skip Vital Point Attack", cooldown = 3, distance = 7 })
            end
            vocationSpellAdded = true
        end
        self:setOff()
        return
    end
    if player and player:getTile() then
        g_game.look(player)
    end
end)

setDefaultTab("Romani")
local Click = {
  1948, 435, 7771, 5542, 8657, 6264, 1646,
  1648, 1678, 5291, 1680, 6905, 6262, 1664,
  13296, 1067, 13861, 11931, 12097, 1949, 1666
}

local g_keyboard = modules.corelib.g_keyboard
local CheckedStairs = {}
local lastPosition = {x = 0, y = 0, z = 0}
local stair = nil

local function cpos(position)
  if not position or not position.x or not position.y or not position.z then
    return false
  end

  return position.x .. "," .. position.y .. "," .. position.z
end

local function distanceBetween(first, second)
  if not first or not second then
    return false
  end

  if type(first) == "userdata" then
    first = first:getPosition()
  end

  if type(second) == "userdata" then
    second = second:getPosition()
  end

  return math.abs(second.x - first.x) + math.abs(second.y - first.y)
end

local function isStair(tile)
  if not tile then
    return false
  end

  local tilePosition = tile:getPosition()
  local tileKey = cpos(tilePosition)

  if type(CheckedStairs[tileKey]) == "boolean" then
    return CheckedStairs[tileKey]
  end

  local topUseThing = tile:getTopUseThing()

  if not topUseThing then
    CheckedStairs[tileKey] = false
    return false
  end

  tile.Click = false

  for _, item in pairs(tile:getItems()) do
    if table.find(Click, item:getId()) then
      tile.Click = true
      break
    end
  end

  local minimapColor = g_map.getMinimapColor(tilePosition)
  local invalidColor = minimapColor < 210 or minimapColor > 213

  if (invalidColor or tile:isPathable()) and not tile.Click then
    CheckedStairs[tileKey] = false
    return false
  end

  CheckedStairs[tileKey] = true
  return true
end

local function checkStairs()
  local position = player:getPosition()
  local candidates = {}

  for _, tile in pairs(g_map.getTiles(posz())) do
    local tilePosition = tile:getPosition()
    local distance = distanceBetween(tilePosition, position)

    if distance and distance <= 9 and isStair(tile) then
      table.insert(candidates, {
        tile = tile,
        distance = distance
      })
    end
  end

  table.sort(candidates, function(first, second)
    return first.distance < second.distance
  end)

  for _, candidate in ipairs(candidates) do
    local tile = candidate.tile

    if findPath(tile:getPosition(), position, 100, {
      ignoreNonPathable = true
    }) then
      return tile
    end
  end

  return false
end

macro(50, "Auto-Escadas", function()
  if isInPz() then
    return
  end

  local currentPosition = pos()

  if cpos(lastPosition) == cpos(currentPosition) then
    if g_keyboard.isKeyPressed("F1") and stair then
      local topUseThing = stair:getTopUseThing()

      if topUseThing then
        topUseThing:setMarked("#00FF00")

        if stair:isWalkable()
          and not stair:isPathable()
          and stair:getPosition().z == posz()
          and autoWalk(stair:getPosition(), 1) then
          stair = false
          return
        end

        g_game.use(topUseThing)
        delay(100)
      end
    elseif stair and stair:getTopUseThing() then
      stair:getTopUseThing():setMarked("#FF0000")
    end

    return
  end

  if stair and stair:getTopUseThing() then
    stair:getTopUseThing():setMarked("")
  end

  stair = checkStairs()
  lastPosition = currentPosition
end)

