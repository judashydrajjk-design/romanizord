setDefaultTab("Romani")

-- ================== CONFIG DOS BOTOES MOBILE ==================
local TAMANHO      = 50   -- tamanho de cada botao
local ESPACO       = 12   -- espaco entre eles
local MARGEM_ESQ   = 320  -- posicao do F3 (slot 0)
local MARGEM_BAIXO = 50
local ID_ICONE     = 1949 -- imagem dos botoes de warp
local CORR_ITEM_ID = 3080

-- Slots: ENEMY(-1) | F3(0) | F4(1) | S1(2) | S2(3) | WALL(4) | ESC(5)
local function margemSlot(slot)
    return MARGEM_ESQ + (TAMANHO + ESPACO) * slot
end

local function criarBotao(id, texto, itemId, slot, fonte)
    local root = g_ui.getRootWidget()
    local antigo = root:recursiveGetChildById(id)
    if antigo then antigo:destroy() end

    local w = g_ui.loadUIFromString(string.format([[
UIItem
  id: %s
  size: %d %d
  anchors.left: parent.left
  anchors.bottom: parent.bottom
  margin-left: %d
  margin-bottom: %d
  virtual: true
  background-color: #00000088
  border-width: 2
  border-color: #ffffff66
  UILabel
    id: lbl
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    text: %s
    color: #ffffff
    font: %s
    phantom: true
]], id, TAMANHO, TAMANHO, margemSlot(slot), MARGEM_BAIXO, texto, fonte), root)

    w:setItemId(itemId)
    w:raise()
    return w
end

local function setVisualBotao(w, ativo)
    if not w then return end
    local lbl = w:recursiveGetChildById("lbl")
    if lbl then lbl:setColor(ativo and "#00ff00" or "#ffffff") end
    w:setBorderColor(ativo and "#00ff00" or "#ffffff66")
    w:setBorderWidth(ativo and 3 or 2)
end

-- ================== BOTAO WALL (CORREDOR) ==================
local corredorAtivo = false
local corredorWidget = criarBotao("romaniCorredor", "WALL", CORR_ITEM_ID, 4, "verdana-10px-bold")

corredorWidget.onMousePress = function(widget)
    corredorAtivo = true
    setVisualBotao(widget, true)
    return true
end

corredorWidget.onMouseRelease = function(widget)
    corredorAtivo = false
    setVisualBotao(widget, false)
    return true
end

-- Direcoes do Tibia: 0 Norte, 1 Leste, 2 Sul, 3 Oeste | 4 SO, 5 SE, 6 NO, 7 NE
local DIR_OFFSET = {
    [0] = { 0, -1 },
    [1] = { 1, 0 },
    [2] = { 0, 1 },
    [3] = { -1, 0 }
}
local DIR_DIAGONAL = { [4] = 3, [5] = 1, [6] = 3, [7] = 1 }

local function actualDirection()
    local dir = player:getDirection()
    return DIR_DIAGONAL[dir] or dir
end

local function isFree(tile)
    return tile and tile:isWalkable() and not tile:hasCreature()
end

macro(100, function()
    if not corredorAtivo then return end

    local p = pos()
    if not p then return end

    local offset = DIR_OFFSET[actualDirection()]
    if not offset then return end

    for dist = 1, 7 do
        local tile = g_map.getTile({
            x = p.x + offset[1] * dist,
            y = p.y + offset[2] * dist,
            z = p.z
        })
        if isFree(tile) then
            local thing = tile:getTopUseThing()
            if thing then
                useWith(CORR_ITEM_ID, thing)
            end
            break
        end
    end
end)

-- ================== BOTAO ENEMY (TARGET NO PLAYER COM MENOS HP) ==================
local ENEMY_ITEM_ID = 3155 -- icone do botao (troque pelo id que preferir)

-- aliado = voce, party, guild (emblema verde) ou friend do vBot (emblema azul e atacado)
local function isAliado(c)
    if c:isLocalPlayer() then return true end
    if c.isPartyMember and c:isPartyMember() then return true end

    local emblema = c.getEmblem and c:getEmblem() or 0
    if emblema == 1 then return true end

    if isFriend then
        local ok, friend = pcall(isFriend, c:getName())
        if ok and friend then return true end
    end

    return false
end

local function getInimigoMenorHp()
    local melhor, melhorHp, melhorDist
    local meuPos = player:getPosition()

    for _, c in ipairs(getSpectators()) do
        if c:isPlayer() and not isAliado(c) then
            local hp = c:getHealthPercent()
            if hp > 0 then
                local dist = getDistanceBetween(meuPos, c:getPosition())
                -- menor HP; empate: o mais perto
                if not melhor or hp < melhorHp or (hp == melhorHp and dist < melhorDist) then
                    melhor, melhorHp, melhorDist = c, hp, dist
                end
            end
        end
    end

    return melhor
end

local enemyWidget = criarBotao("romaniEnemy", "ENEMY", ENEMY_ITEM_ID, -1, "verdana-10px-bold")

enemyWidget.onMousePress = function(widget)
    setVisualBotao(widget, true)

    local alvo = getInimigoMenorHp()
    if alvo then
        if g_game.getAttackingCreature() ~= alvo then
            g_game.attack(alvo)
        end
    else
        print("[Enemy] nenhum player inimigo na tela")
    end

    return true
end

enemyWidget.onMouseRelease = function(widget)
    setVisualBotao(widget, false)
    return true
end

-- ================== BOTAO ESC (CANCELA TARGET ENQUANTO PRESSIONADO) ==================
local ESC_ITEM_ID = 3031 -- icone do botao (troque pelo id que preferir)
local escAtivo = false

local function temAlvo()
    if g_game.getAttackingCreature() then return true end
    return g_game.getFollowingCreature and g_game.getFollowingCreature() ~= nil
end

local escWidget = criarBotao("romaniEsc", "ESC", ESC_ITEM_ID, 5, "verdana-10px-bold")

escWidget.onMousePress = function(widget)
    escAtivo = true
    setVisualBotao(widget, true)
    g_game.cancelAttackAndFollow() -- age na hora, sem esperar o macro
    return true
end

escWidget.onMouseRelease = function(widget)
    escAtivo = false
    setVisualBotao(widget, false)
    return true
end

-- enquanto estiver segurando, nao deixa nenhum alvo (monstro ou player) ficar
macro(50, function()
    if escAtivo and temAlvo() then
        g_game.cancelAttackAndFollow()
    end
end)

-- ================== POSICOES DOS WARPS ==================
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
    { x = 769, y = 1799, z = 9, name = "CRUZ Press F4", key = "F4" }
}

-- Texto nos tiles (nao precisa rodar a 100ms)
macro(1000, function()
    for _, position in ipairs(positions) do
        local tile = g_map.getTile(position)
        if tile then
            tile:setText(position.name)
        end
    end
end)

-- ================== BOTOES MOBILE (WARP + SETS) ==================
local teclaAtiva = nil -- "F3" / "F4" enquanto estiver segurando
local trocarSet = true
local teclaDesequipar = "Pause"
local setAtual = 1
local setWidgets = {}

local function criarBotaoWarp(id, texto, tecla, slot)
    local w = criarBotao(id, texto, ID_ICONE, slot, "verdana-11px-rounded")

    w.onMousePress = function(widget)
        teclaAtiva = tecla
        setVisualBotao(widget, true)
        return true
    end

    w.onMouseRelease = function(widget)
        if teclaAtiva == tecla then
            teclaAtiva = nil
        end
        setVisualBotao(widget, false)
        return true
    end

    return w
end

local function atualizarCoresSets()
    for numero, w in pairs(setWidgets) do
        local lbl = w:recursiveGetChildById("lbl")
        local ativo = setAtual == numero
        if lbl then
            lbl:setColor(ativo and "#00ff00" or "#ff4444")
        end
        w:setBorderColor(ativo and "#00ff00" or "#ffffff66")
    end
end

local function criarBotaoSet(numero, texto, itemId, slot)
    local w = criarBotao("romaniSet" .. numero, texto, itemId, slot, "verdana-10px-bold")

    w.onMousePress = function()
        if trocarSet then
            setAtual = numero
            atualizarCoresSets()
        end
        return true
    end

    setWidgets[numero] = w
    return w
end

criarBotaoWarp("warpF3", "F3", "F3", 0)
criarBotaoWarp("warpF4", "F4", "F4", 1)
criarBotaoSet(1, "S1", 7924, 2)
criarBotaoSet(2, "S2", 7908, 3)
atualizarCoresSets()

-- ================== COOLDOWNS (local, nao usa storage) ==================
-- Obs: "now" reinicia a cada sessao do client; guardar no storage deixava
-- magias travadas em cooldown depois de relogar.
local cooldowns = {}

local function setCooldownTime(spellName, cooldownSeconds)
    cooldowns[spellName] = now + (cooldownSeconds * 1000)
end

local function isOnCooldown(spellName)
    local cooldownEnd = cooldowns[spellName]
    if not cooldownEnd then
        return false
    end
    if cooldownEnd <= now then
        cooldowns[spellName] = nil
        return false
    end
    return true
end

-- ================== STACK / WARP ==================
local nextWalk = 0
local exhaustedTime = 0
local isStacking = false
local currentVocation
local minDistance = 1

local stackSpells = {
    { name = "Shunkanido", cooldown = 10, distance = 8 },
    { name = "Teleport", cooldown = 2, exhaust = 2000, distance = 4 }
}

local vocationSpells = {
    ["paikuhan"] = { name = "Blazing Zephyr", cooldown = 2, distance = 8 },
    ["hitto"] = { name = "Time Skip Vital Point Attack", cooldown = 7, distance = 8 }
}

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

    local keep = rawget(_G, "keepTarget")
    if keep then
        keep.isStacking = value
    end

    local tyr = rawget(_G, "tyrBot")
    if value and tyr then
        tyr.comboDelay = now + 300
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

    if player:getMagicLevel() < 150 or player:getLevel() < 400 then
        return nil
    end

    for _, spell in ipairs(stackSpells) do
        if spell.name ~= "Teleport"
            and not isOnCooldown(spell.name)
            and targetDistance <= (spell.distance or 4) then
            return spell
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
    local playerDistance = getDistanceBetween(playerPosition, targetPosition)
    local maxStackDistance = stackingSpell.distance or 4

    if playerDistance > maxStackDistance then
        setStacking(false)
        return false
    end

    -- escolhe o monstro mais proximo do alvo (e mais perto que o player)
    local selected
    for _, creature in ipairs(getSpectators(playerPosition.z)) do
        if creature:isMonster() and creature:canShoot(maxStackDistance) then
            local creaturePosition = creature:getPosition()
            local distanceFromPlayer = getDistanceBetween(playerPosition, creaturePosition)
            local distanceFromTarget = getDistanceBetween(creaturePosition, targetPosition)

            if distanceFromPlayer >= minDistance and distanceFromTarget < playerDistance then
                if not selected or distanceFromTarget < selected.distance then
                    selected = { creature = creature, distance = distanceFromTarget }
                end
            end
        end
    end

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
    if not playerPosition then
        return nil
    end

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

macro(50, "Warp", function()
    local target = getClosestPosition()
    if not target then
        return
    end

    local playerPosition = player:getPosition()
    local distance = getDistanceBetween(target, playerPosition)

    -- so calcula o segundo path se o primeiro falhar (economiza CPU)
    local pathReal = findPath(playerPosition, target, 30, {
        ignoreCreatures = false,
        allowOnlyVisibleTiles = false
    })

    if not pathReal then
        local pathIgnoringCreatures = findPath(playerPosition, target, 30, {
            ignoreCreatures = true,
            allowOnlyVisibleTiles = false
        })
        if pathIgnoringCreatures and doStack(target) then
            return
        end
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

-- ================== DETECTAR VOCACAO ==================
local function registrarMagiaVocacao()
    local spell = vocationSpells[currentVocation]
    if not spell then
        return
    end

    for _, s in ipairs(stackSpells) do
        if s.name == spell.name then
            return -- ja registrada
        end
    end

    table.insert(stackSpells, 1, spell)
end

onTextMessage(function(mode, text)
    if not text:find("You see yourself", 1, true) then
        return
    end

    local vocation = text:match("You are%s+([^%.]+)%.")
    if not vocation then
        return
    end

    vocation = (vocation:lower():gsub("^an?%s+", "")):trim()
    currentVocation = vocation
    registrarMagiaVocacao()

    print("Vocation detected: " .. currentVocation)
end)

-- tenta dar "look" em si mesmo ate detectar a vocacao (1x por segundo)
macro(1000, function()
    if currentVocation then
        return
    end

    local tile = player:getTile()
    if tile and tile:getTopThing() == player then
        g_game.look(player)
    end
end)

-- ================== SETS ==================
local sets = {
    { -- SET 1
        7657, -- 1  AMULETO
        7929, -- 2  MAO ESQ.
        7915, -- 3  MAO DIR.
        7924, -- 4  HELMET
        7925, 7913, -- 5  ARMOR
        7947, 7916, -- 6  LEGS
        7926, -- 7  BOOTS
        3062, -- 8  SLOT ABAIXO DA MAO DIREITA
        6300, -- 9  ID DO RING EQUIPADO
        6299, -- 10 ID DO RING NA MOCHILA
        7911  -- 11 OUTRA ARMA
    },
    { -- SET 2
        7657, -- 1  AMULETO
        7929, -- 2  MAO ESQ.
        7915, -- 3  MAO DIR.
        7924, -- 4  HELMET
        7908, -- 5  ARMOR
        7909, -- 6  LEGS
        7926, -- 7  BOOTS
        3062, -- 8  SLOT ABAIXO DA MAO DIREITA
        6300, -- 9  ID DO RING EQUIPADO
        6299, -- 10 ID DO RING NA MOCHILA
        7911  -- 11 OUTRA ARMA
    }
}

-- fallback caso o bot nao defina as constantes de slot
local SlotHead   = SlotHead   or 1
local SlotNeck   = SlotNeck   or 2
local SlotBack   = SlotBack   or 3
local SlotBody   = SlotBody   or 4
local SlotRight  = SlotRight  or 5
local SlotLeft   = SlotLeft   or 6
local SlotLeg    = SlotLeg    or 7
local SlotFeet   = SlotFeet   or 8
local SlotFinger = SlotFinger or 9
local SlotAmmo   = SlotAmmo   or 10

local MOVIMENTO_KEYS = { "Up", "Down", "Left", "Right", "Q", "W", "E", "A", "S", "D", "Z", "C" }

local function algumaTeclaDeMovimento()
    local kb = modules.corelib.g_keyboard
    for _, k in ipairs(MOVIMENTO_KEYS) do
        if kb.isKeyPressed(k) then
            return true
        end
    end
    return false
end

local otherWeapon

local avisados = {}

-- retorna true se enviou um movimento
local function moverParaSlot(idItem, getter, slot, quantidade, idComparar)
    if not idItem or idItem == 0 then return false end

    local equipado = getter()
    local idEsperado = idComparar or idItem

    if equipado and equipado:getId() == idEsperado then
        return false
    end

    local item = findItem(idItem)
    if not item then
        if not avisados[idItem] then
            avisados[idItem] = true
            print("[Sets] item " .. idItem .. " nao encontrado nos containers abertos")
        end
        return false
    end

    avisados[idItem] = nil
    g_game.move(item, { x = 65535, y = slot, z = 0 }, quantidade or 1)
    return true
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

-- um movimento por tick (evita o servidor ignorar por exhaust)
local function equiparSet(config)
    local passos = {
        { config[1], getNeck,  SlotNeck },
        { config[3], getRight, SlotRight },
        { config[4], getHead,  SlotHead },
        { config[5], getBody,  SlotBody },
        { config[6], getLeg,   SlotLeg },
        { config[7], getFeet,  SlotFeet },
        { config[8], getAmmo,  SlotAmmo }
    }

    for _, p in ipairs(passos) do
        if moverParaSlot(p[1], p[2], p[3]) then
            return
        end
    end

    if moverParaSlot(config[10], getFinger, SlotFinger, 1, config[9]) then
        return
    end

    -- a arma da mao esquerda so e trocada aqui se o OTHER WEAPON estiver desligado
    if not otherWeapon or otherWeapon.isOff() then
        moverParaSlot(config[2], getLeft, SlotLeft)
    end
end

local ultimoSetVisual = nil

macro(150, "Romanizord Sets", function()
    if trocarSet and modules.corelib.g_keyboard.isKeyPressed(teclaDesequipar) then
        setAtual = 0
    elseif setAtual == 2 and algumaTeclaDeMovimento() then
        setAtual = 1
    end

    if isParalyzed() then
        setAtual = 2
    end

    if ultimoSetVisual ~= setAtual then
        ultimoSetVisual = setAtual
        atualizarCoresSets()
    end

    if setAtual == 0 then
        desequiparTudo()
        return
    end

    local config = sets[setAtual]
    if config then
        equiparSet(config)
    end
end)

otherWeapon = macro(50, "OTHER WEAPON", function()
    if not g_game.isAttacking() then return end

    local alvo = g_game.getAttackingCreature()
    if not alvo then return end

    local config = sets[setAtual]
    if not config then return end

    -- perto: arma 2 | longe (>= 2 sqm): arma 11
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
