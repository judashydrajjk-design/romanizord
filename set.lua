
-- ================== BOTAO MOBILE WALL (ESQUERDA DO FLWATK) ==================
local CORR_TAMANHO      = 50
local CORR_ESPACO       = 12
local CORR_MARGEM_ESQ   = 320 - (CORR_TAMANHO + CORR_ESPACO) * 2 -- WALL(196) | FlwATK(258) | F3(320) | F4(382) | S1(444) | S2(506)
local CORR_MARGEM_BAIXO = 50
local CORR_ITEM_ID      = 3080

local corredorAtivo = false
local corredorWidget = nil

local function setCorredorVisual(ativo)
    if not corredorWidget then return end
    local lbl = corredorWidget:recursiveGetChildById("lbl")
    if lbl then
        lbl:setColor(ativo and "#00ff00" or "#ffffff")
    end
    corredorWidget:setBorderColor(ativo and "#00ff00" or "#ffffff66")
    corredorWidget:setBorderWidth(ativo and 3 or 2)
end

local function criarBotaoCorredor()
    local root = g_ui.getRootWidget()
    local antigo = root:recursiveGetChildById("romaniCorredor")
    if antigo then antigo:destroy() end

    local w = g_ui.loadUIFromString([[
UIItem
  id: romaniCorredor
  size: ]] .. CORR_TAMANHO .. " " .. CORR_TAMANHO .. [[

  anchors.left: parent.left
  anchors.bottom: parent.bottom
  margin-left: ]] .. CORR_MARGEM_ESQ .. [[

  margin-bottom: ]] .. CORR_MARGEM_BAIXO .. [[

  virtual: true
  background-color: #00000088
  border-width: 2
  border-color: #ffffff66
  UILabel
    id: lbl
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    text: WALL
    color: #ffffff
    font: verdana-10px-bold
    phantom: true
]], root)

    w:setItemId(CORR_ITEM_ID)
    w:raise()

    w.onMousePress = function()
        corredorAtivo = true
        setCorredorVisual(true)
        return true
    end

    w.onMouseRelease = function()
        corredorAtivo = false
        setCorredorVisual(false)
        return true
    end

    corredorWidget = w
    return w
end

criarBotaoCorredor()
-- ============================================================================

-- Função para pegar a direção atual
local function actualDirection()
    local dir = player:getDirection()
    if dir > 3 then
        if dir < 6 then
            return 3  -- Leste
        else
            return 1  -- Oeste
        end
    else
        return dir
    end
end

-- Função para pegar tile baseado em offset
local function getCorridorTile(p, dx, dy)
    return g_map.getTile({x = p.x + dx, y = p.y + dy, z = p.z})
end

-- Verifica se um tile é livre (sem criaturas + walkable)
local function isFree(tile)
    return tile and tile:isWalkable() and not tile:hasCreature()
end

-- Detecta largura do corredor (1, 2 ou 3 SQMs)
local function getCorridorTiles(p, dir, dist)
    if dir == 1 then -- Oeste
        return {getCorridorTile(p, dist, -1), getCorridorTile(p, dist, 0), getCorridorTile(p, dist, 1)}
    elseif dir == 3 then -- Leste
        return {getCorridorTile(p, -dist, -1), getCorridorTile(p, -dist, 0), getCorridorTile(p, -dist, 1)}
    elseif dir == 2 then -- Norte
        return {getCorridorTile(p, -1, dist), getCorridorTile(p, 0, dist), getCorridorTile(p, 1, dist)}
    elseif dir == 0 then -- Sul
        return {getCorridorTile(p, -1, -dist), getCorridorTile(p, 0, -dist), getCorridorTile(p, 1, -dist)}
    end
end

macro(100, function()
    if not corredorAtivo then return end

    local p = pos()
    if not p then return end

    local dir = actualDirection()

    for dist = 1, 7 do
        local tiles = getCorridorTiles(p, dir, dist)
        if tiles then
            local middle = tiles[2]
            if isFree(middle) then
                useWith(CORR_ITEM_ID, middle:getTopUseThing())
                break
            end
        end
    end
end)

setDefaultTab("Romani")
local positions = {
    { x = 756, y = 1784, z = 10, name = "SAIR Press F3",        key = "F3" },
    { x = 880, y = 1802, z = 10, name = "PORTAL CIMA Press F3", key = "F3" },
    { x = 870, y = 1795, z = 10, name = "LAB Press F4",         key = "F4" },
    { x = 870, y = 1794, z = 10, name = "INICIO Press F3",      key = "F3" },
    { x = 756, y = 1784, z = 10, name = "CRUZ Press F4",        key = "F4" },
    { x = 754, y = 1782, z = 9,  name = "INICIO Press F3",      key = "F3" },

    { x = 828, y = 1798, z = 9, name = "NORTH Press F3", key = "F3" },
    { x = 827, y = 1798, z = 9, name = "SOUTH Press F4", key = "F4" },
    { x = 828, y = 1831, z = 9, name = "NORTH Press F3", key = "F3" },
    { x = 827, y = 1831, z = 9, name = "SOUTH Press F4", key = "F4" },

    { x = 806, y = 1813, z = 9, name = "DIREITA Press F3",  key = "F3" },
    { x = 806, y = 1814, z = 9, name = "ESQUERDA Press F4", key = "F4" },
    { x = 848, y = 1813, z = 9, name = "DIREITA Press F3",  key = "F3" },
    { x = 848, y = 1814, z = 9, name = "ESQUERDA Press F4", key = "F4" },

    { x = 843, y = 1844, z = 9, name = "CRUZ Press F4",   key = "F4" },
    { x = 843, y = 1845, z = 9, name = "INICIO Press F3", key = "F3" },
    { x = 843, y = 1846, z = 9, name = "CRUZ Press F4",   key = "F4" },

    { x = 883, y = 1798, z = 9, name = "SAIR Press F3", key = "F3" },
    { x = 884, y = 1798, z = 9, name = "CRUZ Press F4", key = "F4" },
    { x = 769, y = 1800, z = 9, name = "SAIR Press F3", key = "F3" },
    { x = 769, y = 1799, z = 9, name = "CRUZ Press F4", key = "F4" },
}

if type(storage.cooldownTime) ~= "table" then
    storage.cooldownTime = {}
end

-- ================== BOTOES MOBILE (WARP + SETS) ==================
local ID_ICONE     = 1949   -- imagem padrao dos botoes do warp
local TAMANHO      = 50     -- tamanho de cada botao
local ESPACO       = 12     -- espaco entre eles
local MARGEM_ESQ   = 320    -- distancia da borda esquerda da tela
local MARGEM_BAIXO = 50     -- distancia da borda de baixo

local teclaAtiva = nil      -- "F3" / "F4" enquanto estiver segurando
local trocarSet = true
local teclaDesequipar = "Pause"
local setAtual = 1
local setWidgets = {}

local function criarBotaoWarp(id, texto, tecla, margemEsq)
    local root = g_ui.getRootWidget()
    local antigo = root:recursiveGetChildById(id)
    if antigo then antigo:destroy() end

    local w = g_ui.loadUIFromString([[
UIItem
  id: ]] .. id .. [[

  size: ]] .. TAMANHO .. " " .. TAMANHO .. [[

  anchors.left: parent.left
  anchors.bottom: parent.bottom
  margin-left: ]] .. margemEsq .. [[

  margin-bottom: ]] .. MARGEM_BAIXO .. [[

  virtual: true
  background-color: #00000088
  border-width: 2
  border-color: #ffffff66
  UILabel
    id: lbl
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    text: ]] .. texto .. [[

    color: #ffffff
    font: verdana-11px-rounded
    phantom: true
]], root)

    w:setItemId(ID_ICONE)
    w:raise()

    w.onMousePress = function(widget)
        teclaAtiva = tecla
        widget:setBorderColor("#00ff00")
        widget:setBorderWidth(3)
        widget:recursiveGetChildById("lbl"):setColor("#00ff00")
        return true
    end

    w.onMouseRelease = function(widget)
        if teclaAtiva == tecla then
            teclaAtiva = nil
        end
        widget:setBorderColor("#ffffff66")
        widget:setBorderWidth(2)
        widget:recursiveGetChildById("lbl"):setColor("#ffffff")
        return true
    end

    return w
end

local function atualizarCoresSets()
    for numero, w in ipairs(setWidgets) do
        if w then
            local lbl = w:recursiveGetChildById("lbl")
            if lbl then
                lbl:setColor(setAtual == numero and "#00ff00" or "#ff4444")
            end
            w:setBorderColor(setAtual == numero and "#00ff00" or "#ffffff66")
        end
    end
end

local function criarBotaoSet(numero, texto, itemId, margemEsq)
    local id = "romaniSet" .. numero
    local root = g_ui.getRootWidget()
    local antigo = root:recursiveGetChildById(id)
    if antigo then antigo:destroy() end

    local w = g_ui.loadUIFromString([[
UIItem
  id: ]] .. id .. [[

  size: ]] .. TAMANHO .. " " .. TAMANHO .. [[

  anchors.left: parent.left
  anchors.bottom: parent.bottom
  margin-left: ]] .. margemEsq .. [[

  margin-bottom: ]] .. MARGEM_BAIXO .. [[

  virtual: true
  background-color: #00000088
  border-width: 2
  border-color: #ffffff66
  UILabel
    id: lbl
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    text: ]] .. texto .. [[

    color: #ffffff
    font: verdana-10px-bold
    phantom: true
]], root)

    w:setItemId(itemId)
    w:raise()

    w.onMousePress = function(widget)
        if trocarSet then
            setAtual = numero
            atualizarCoresSets()
        end
        return true
    end

    setWidgets[numero] = w
    return w
end

local margemWarpF3 = MARGEM_ESQ
local margemWarpF4 = margemWarpF3 + TAMANHO + ESPACO
local margemSet1   = margemWarpF4 + TAMANHO + ESPACO
local margemSet2   = margemSet1   + TAMANHO + ESPACO

criarBotaoWarp("warpF3", "F3", "F3", margemWarpF3)
criarBotaoWarp("warpF4", "F4", "F4", margemWarpF4)
criarBotaoSet(1, "S1", 7924, margemSet1)
criarBotaoSet(2, "S2", 7908, margemSet2)
atualizarCoresSets()
-- =================================================================

local function setCooldownTime(spellName, cooldownSeconds)
    storage.cooldownTime[spellName] = now + (cooldownSeconds * 1000)
end

local function isOnCooldown(spellName)
    local cooldownEnd = storage.cooldownTime[spellName]

    if not cooldownEnd then
        return false
    end

    if cooldownEnd <= now then
        storage.cooldownTime[spellName] = nil
        return false
    end

    return true
end

local nextWalk = 0
local exhaustedTime = 0
local isStacking = false
local currentVocation
local vocationSpellAdded = false
local minDistance = 1

local stackSpells = {
    {
        name = "Shunkanido",
        cooldown = 10,
        distance = 8
    },
    {
        name = "Teleport",
        cooldown = 2,
        exhaust = 2000,
        distance = 4
    }
}

local vocationSpells = {
    ["paikuhan"] = {
        name = "Blazing Zephyr",
        cooldown = 2,
        distance = 8
    },
    ["hitto"] = {
        name = "Time Skip Vital Point Attack",
        cooldown = 7,
        distance = 8
    }
}

macro(100, function()
    for _, position in ipairs(positions) do
        local tile = g_map.getTile(position)
        if tile then
            tile:setText(position.name)
        end
    end
end)

local function tryUseTargetTile(target)
    local tile = g_map.getTile(target)
    if not tile then
        return false
    end

    local thing = tile:getTopUseThing()
    if not thing then
        return false
    end

    use(thing)
    return true
end

local function setStacking(value)
    isStacking = value

    if keepTarget then
        keepTarget.isStacking = value
    end

    if value and tyrBot then
        tyrBot.comboDelay = now + 300
    end
end

local function getStackingSpell(targetPosition)
    local playerPosition = player:getPosition()
    local targetDistance = getDistanceBetween(playerPosition, targetPosition)

    if targetDistance <= 4 and not isOnCooldown("Teleport") then
        for _, spell in ipairs(stackSpells) do
            if spell.name == "Teleport" then
                return spell
            end
        end
    end

    for _, spell in ipairs(stackSpells) do
        if spell.name ~= "Teleport" and
            not isOnCooldown(spell.name) and
            targetDistance <= (spell.distance or 4) then
            if player:getMagicLevel() >= 150 and player:getLevel() >= 400 then
                return spell
            end
        end
    end

    return nil
end

local function doStack(targetPosition)
    if exhaustedTime >= now then
        return false
    end

    local stackingSpell = getStackingSpell(targetPosition)
    if not stackingSpell then
        setStacking(false)
        return false
    end

    local playerPosition = player:getPosition()
    local spectators = getSpectators(playerPosition.z)
    local creatures = {}
    local playerDistance = getDistanceBetween(playerPosition, targetPosition)
    local maxStackDistance = stackingSpell.distance or 4

    if playerDistance > maxStackDistance then
        setStacking(false)
        return false
    end

    for _, creature in ipairs(spectators) do
        if creature:isMonster() and creature:canShoot(maxStackDistance) then
            local creaturePosition = creature:getPosition()
            local distanceFromPlayer = getDistanceBetween(playerPosition, creaturePosition)
            local distanceFromTarget = getDistanceBetween(creaturePosition, targetPosition)

            if distanceFromPlayer >= minDistance and distanceFromTarget < playerDistance then
                local currentData = creatures[1]
                if not currentData or distanceFromTarget < currentData.distance then
                    creatures[1] = {
                        creature = creature,
                        distance = distanceFromTarget,
                        position = creaturePosition
                    }
                end
            end
        end
    end

    local selected = creatures[1]
    if not selected then
        return false
    end

    setStacking(true)

    if g_game.getAttackingCreature() ~= selected.creature then
        g_game.attack(selected.creature)
    end

    schedule(10, function()
        say(stackingSpell.name)
    end)

    return true
end

local function getClosestPosition()
    if not teclaAtiva then
        return nil
    end

    local playerPosition = player:getPosition()
    local closestPosition
    local closestDistance = math.huge

    for _, position in ipairs(positions) do
        if position.z == playerPosition.z and position.key == teclaAtiva then
            local distance = getDistanceBetween(playerPosition, position)
            if distance < closestDistance then
                closestDistance = distance
                closestPosition = position
            end
        end
    end

    return closestPosition
end

-- ================== BRILHO NO TELEPORT ==================
local BRILHO_COR_1 = "#ff0000aa"
local BRILHO_COR_2 = "#ffff00aa"
local brilhoTile = nil
local brilhoAlterna = false

local function limparBrilho()
    if brilhoTile then
        brilhoTile:setFill("alpha")
        brilhoTile = nil
    end
end

macro(150, function()
    local alvo = getClosestPosition()
    local tile = alvo and g_map.getTile(alvo) or nil

    if tile ~= brilhoTile then
        limparBrilho()
    end

    if tile then
        brilhoAlterna = not brilhoAlterna
        tile:setFill(brilhoAlterna and BRILHO_COR_1 or BRILHO_COR_2)
        brilhoTile = tile
    end
end)
-- ========================================================

macro(50, "Warp", function()
    local target = getClosestPosition()
    if not target then
        return
    end

    local playerPosition = player:getPosition()
    local distance = getDistanceBetween(target, playerPosition)
    local pathReal = findPath(playerPosition, target, 30, {
        ignoreCreatures = false,
        allowOnlyVisibleTiles = false
    })
    local pathIgnoringCreatures = findPath(playerPosition, target, 30, {
        ignoreCreatures = true,
        allowOnlyVisibleTiles = false
    })
    local creaturesBlocking = not pathReal and pathIgnoringCreatures ~= nil

    if creaturesBlocking and doStack(target) then
        return
    end

    setStacking(false)

    if distance >= 1 then
        tryUseTargetTile(target)

        if distance == 1 and nextWalk < now and autoWalk(target, 1) then
            nextWalk = now + 300
        end
    end
end)

onTalk(function(name, level, mode, text, channelId, position)
    if mode ~= 44 or name ~= player:getName() then
        return
    end

    local normalizedText = text:trim():lower()

    for _, spell in ipairs(stackSpells) do
        if spell.name:trim():lower() == normalizedText then
            local cooldownTime = spell.cooldown or 0
            local exhaustTime = (spell.exhaust or 1000) - 250

            if cooldownTime > 0 then
                setCooldownTime(spell.name, cooldownTime)
            end

            exhaustedTime = now + math.max(exhaustTime, 0)

            schedule(100, function()
                if not isStacking then
                    return
                end

                setStacking(false)

                if g_game.getAttackingCreature() then
                    g_game.cancelAttack()
                end
            end)

            break
        end
    end
end)

onTextMessage(function(mode, text)
    if not text:find("You see yourself", 1, true) then
        return
    end

    local vocation = text:match("You are%s+(.+)%.")
    if not vocation then
        return
    end

    vocation = vocation:lower():gsub("^an?%s+", ""):trim()
    currentVocation = vocation
    vocationSpellAdded = false

    print("Vocation detected: " .. currentVocation)
end)

macro(100, function(self)
    if not currentVocation then
        local tile = player:getTile()
        if tile and tile:getTopThing() == player then
            g_game.look(player)
        end
        return
    end

    if not vocationSpellAdded then
        local vocationSpell = vocationSpells[currentVocation]
        if vocationSpell then
            table.insert(stackSpells, 1, vocationSpell)
        end
        vocationSpellAdded = true
    end

    self:setOff()
end)

-- ================== SETS (CORRIGIDO) ==================
local sets = {
    { -- SET 1
        7657, -- AMULETO
        7929, -- MAO ESQ.
        7915, -- MAO DIR.
        7924, -- HELMET
        7925, -- ARMOR
        7947, -- LEGS
        7926, -- BOOTS
        3062, -- SLOT ABAIXO DA MAO DIREITA
        6300, -- ID DO RING EQUIPADO
        6299, -- ID DO RING NA MOCHILA
        7911  -- OUTRA ARMA
    },
    { -- SET 2
        7657, -- AMULETO
        7929, -- MAO ESQ.
        7915, -- MAO DIR.
        7924, -- HELMET
        7908, -- ARMOR
        7909, -- LEGS
        7926, -- BOOTS
        3062, -- SLOT ABAIXO DA MAO DIREITA
        6300, -- ID DO RING EQUIPADO
        6299, -- ID DO RING NA MOCHILA
        7911  -- OUTRA ARMA
    }
}

local otherWeapon

local function moverParaSlot(idItem, getter, slot, quantidade, idComparar)
    if not idItem or idItem == 0 then return end

    local equipado = getter()
    local idEsperado = idComparar or idItem

    if equipado and equipado:getId() == idEsperado then
        return
    end

    local item = findItem(idItem)
    if item then
        g_game.move(item, { x = 65535, y = slot, z = 0 }, quantidade or 1)
    end
end

local function desequiparTudo()
    local ammo = getAmmo()
    local left = getLeft()
    local right = getRight()

    local itens = {
        { getNeck(), 1 },
        { ammo, ammo and ammo:getCount() or 1 },
        { getFinger(), 1 },
        { left, left and left:getCount() or 1 },
        { right, right and right:getCount() or 1 },
        { getHead(), 1 },
        { getBody(), 1 },
        { getLeg(), 1 },
        { getFeet(), 1 }
    }

    for _, dados in ipairs(itens) do
        if dados[1] then
            g_game.move(dados[1], { x = 65535, y = SlotBack, z = 0 }, dados[2])
        end
    end
end

local function equiparSet(config)
    moverParaSlot(config[1], getNeck, SlotNeck)
    moverParaSlot(config[3], getRight, SlotRight)
    moverParaSlot(config[4], getHead, SlotHead)
    moverParaSlot(config[5], getBody, SlotBody)
    moverParaSlot(config[6], getLeg, SlotLeg)
    moverParaSlot(config[7], getFeet, SlotFeet)
    moverParaSlot(config[8], getAmmo, SlotAmmo)
    moverParaSlot(config[10], getFinger, SlotFinger, 1, config[9])

    if not otherWeapon or otherWeapon.isOff() then
        moverParaSlot(config[2], getLeft, SlotLeft)
    end
end

macro(100, "Romanizord Sets", function()
    if trocarSet and modules.corelib.g_keyboard.isKeyPressed(teclaDesequipar) then
        setAtual = 0
    elseif setAtual == 2 and (
        modules.corelib.g_keyboard.isKeyPressed("Up")
        or modules.corelib.g_keyboard.isKeyPressed("Down")
        or modules.corelib.g_keyboard.isKeyPressed("Left")
        or modules.corelib.g_keyboard.isKeyPressed("Right")
        or modules.corelib.g_keyboard.isKeyPressed("Q")
        or modules.corelib.g_keyboard.isKeyPressed("W")
        or modules.corelib.g_keyboard.isKeyPressed("E")
        or modules.corelib.g_keyboard.isKeyPressed("A")
        or modules.corelib.g_keyboard.isKeyPressed("S")
        or modules.corelib.g_keyboard.isKeyPressed("D")
        or modules.corelib.g_keyboard.isKeyPressed("Z")
        or modules.corelib.g_keyboard.isKeyPressed("C")
    ) then
        setAtual = 1
    end

    if isParalyzed() then
        setAtual = 2
    end

    atualizarCoresSets()

    if setAtual == 0 then
        desequiparTudo()
        return
    end

    local config = sets[setAtual]
    if config then
        equiparSet(config)
    end
end)

otherWeapon = macro(5, "OTHER WEAPON", function()
    if not g_game.isAttacking() then return end

    local alvo = g_game.getAttackingCreature()
    if not alvo then return end

    local config = sets[setAtual]
    if not config then return end

    local indiceArma = 2
    if distanceFromPlayer(alvo:getPosition()) >= 2 then
        indiceArma = 11
    end

    local idArma = config[indiceArma]
    if not idArma or idArma == 0 then return end

    local armaAtual = getLeft()
    if armaAtual and armaAtual:getId() == idArma then return end

    local arma = findItem(idArma)
    if arma then
        g_game.move(arma, { x = 65535, y = SlotLeft, z = 0 }, 1)
    end
end)
