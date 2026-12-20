
doDownloadImage = function(imageUrl, widget, type)
    local function callback(filePath, error)
        if error then
            warn(error)
            return
        elseif (type == "icon") then
            widget:setIcon(filePath)
        elseif (type == "image") then
            widget:setImageSource(filePath)
        end
    end
    modules._G.HTTP.downloadImage(imageUrl, callback)
end

local rootWidget = g_ui.getRootWidget()
local urlImage = 'https://raw.githubusercontent.com/patrickromanii98/imgotc/main/CERTO%20ROMANIZORD.png'

if rootWidget then
    local botWindow = rootWidget:recursiveGetChildById("botWindow")
    if botWindow then
        doDownloadImage(urlImage, botWindow, 'image')
    end
end




local base = "https://raw.githubusercontent.com/judashydrajjk-design/romanizord/main/"

local function carregar(arquivo)
  modules.corelib.HTTP.get(base .. arquivo, function(script, err)
    if err then
      print("Erro ao carregar " .. arquivo .. ": " .. tostring(err))
      return
    end
    local fn, erro = loadstring(script)
    if not fn then
      print("Erro no script " .. arquivo .. ": " .. tostring(erro))
      return
    end
    fn()
  end)
end

carregar("Travel.lua")
carregar("StackTP.lua")
carregar("warp.lua")
carregar("stack.lua")




-- =====================================================================
-- 1. AUTO REGENERATION (Isolado)
-- =====================================================================
do
  local lastRegen = nil
  local headers = {"Majin", "Namekian", "Big", ""}

  onTalk(function(name, _, mode, text)
    if name ~= player:getName() or mode ~= 44 then return end
    local msg = text:trim():lower()
    if msg:find("regeneration") then lastRegen = msg end
  end)

  macro(200, function()
    if player:getLevel() < 10 then return end
    if hppercent() < 100 or lastRegen == nil then
      for _, h in ipairs(headers) do
        local spell = h .. " Regeneration"
        say(spell)
        if lastRegen == spell:trim():lower() then return end
      end
    end
  end)
end

-- =====================================================================
-- 2. ANTI-FRAG / AUTO PVP (Isolado)
-- =====================================================================
do
  local stopPvp, lastAlarm = nil, 0
  local maxFrags = {6, 14, 30}

  onTextMessage(function(_, text)
    local low = text:lower()
    if low:find('was not justified') then stopPvp = nil end
    if not text:match("atualmente tem %d+ frags no dia") then return end

    local nums = {}
    for _, tok in ipairs(text:split(" ")) do
      local n = tonumber(tok)
      if n then table.insert(nums, n) end
    end

    stopPvp = false
    for i, cur in ipairs(nums) do
      if maxFrags[i] and cur >= maxFrags[i] then stopPvp = true; break end
    end
    say(tr("!pvp %s", stopPvp and "off" or "on"))
  end)

  macro(1000, function()
    if stopPvp == nil then return say("!frags") end
    if stopPvp then
      if lastAlarm < os.time() then
        playSound("/sounds/alarm.ogg")
        lastAlarm = os.time() + 15
      end
      say("!pvp off")
    end
  end)
end

-- =====================================================================
-- 5. CAVE - AUTO SAY (Isolado)
-- =====================================================================
do
  setDefaultTab('Cave')
  macro(200, "Auto Say", function()
    if storage.Spells and storage.Spells:len() > 0 then say(storage.Spells) end
  end)
  addTextEdit("Spells", storage.Spells or "POWER DOWN", function(_, text) storage.Spells = text end)
end

-- =====================================================================
-- 6. CAVE - ANTI-RED (Isolado)
-- =====================================================================
do
  setDefaultTab('Cave')
  local timeArea = 0

  macro(100, "Anti-Red", function()
    local monsters = 0
    for _, x in ipairs(getSpectators(true)) do
      local dz = math.abs(x:getPosition().z - player:getPosition().z)
      if dz <= 3 then
        if (x:isPlayer() and x ~= player and x:getEmblem() ~= 1 and x:getShield() < 3) or player:getSkull() >= 3 then
          timeArea = now + 30
        elseif dz == 0 and x:isMonster() and getDistanceBetween(x:getPosition(), player:getPosition()) <= 2 then
          monsters = monsters + 1
        end
      end
    end
    if monsters > 1 and timeArea < now and storage.antiredarea then
      say(storage.antiredarea)
    elseif g_game.isAttacking() and storage.magiaantired then
      say(storage.magiaantired)
    end
  end)

  addTextEdit("ManatrainText", storage.magiaantired or "magia target", function(_, text) storage.magiaantired = text end)
  addTextEdit("ManatrainText", storage.antiredarea or "magia area", function(_, text) storage.antiredarea = text end)
end

-- =====================================================================
-- 7. ROMANI - AUTO BUFF (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local specials = { "Justice Aura", "Body manipulation", "Ultimate fusion energy", "kinzoku no kawa", "hakaishin aura" }
  local defaultBuff, cooldown, lastTime, idx = "Ultimate Power Up", 60000, 0, 1

  macro(1000, "Auto Buff", function()
    if (now - lastTime) < cooldown then return end
    if idx <= #specials then
      say(specials[idx]); idx = idx + 1
    else
      say(defaultBuff); idx = 1; lastTime = now
    end
  end)
end

-- =====================================================================
-- 8. ROMANI - PLAYER DETECTED (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local lastDetected = 0

  macro(100, "Player Detected", function()
    for _, c in pairs(getSpectators(posz())) do
      if c:isPlayer() and c:getId() ~= player:getId() and c:getEmblem() ~= 1 then
        playSound("/sounds/Player_Detected.ogg")
        g_window.setTitle(player:getName() .. ' - PLAYER DETECTED!')
        lastDetected = now + 10000
        delay(1500)
        break
      end
    end
  end)

  macro(200, function()
    if lastDetected < now then g_window.setTitle(player:getName()) end
  end)
end

-- =====================================================================
-- 9. ROMANI - ATTACK-TARGET (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local targetId, lastCast, lastRecast = nil, 0, 0
  local msgs = { 'you can only use it on creatures.', 'pode usar isso em criaturas.' }

  local function sendAttack(target)
    if not target or not g_game.getLocalPlayer() or not g_game.canPerformGameAction() then return end
    if target:getId() == g_game.getLocalPlayer():getId() then return end
    if g_game.getFollowingCreature() and g_game.getFollowingCreature():getId() == target:getId() then
      g_game.cancelFollow()
    end
    local proto = g_game.getProtocolGame()
    if g_game.getAttackingCreature() and g_game.getAttackingCreature():getId() == target:getId() then
      g_game.cancelAttack()
      if proto then local m = OutputMessage.create(); m:addU8(0xBE); m:addU32(target:getId()); proto:send(m) end
    else
      g_game.attack(target)
      if proto then local m = OutputMessage.create(); m:addU8(0xF4); m:addU32(target:getId()); proto:send(m) end
    end
  end

  macro(50, function()
    local t = g_game.getAttackingCreature()
    if t then targetId = t:getId() end
  end)

  macro(200, "Attack-Target", function()
    if isInPz() or not targetId or g_game.isAttacking() or lastCast >= now then return end
    for _, c in pairs(getSpectators()) do
      if c:isPlayer() and c:getId() == targetId then
        sendAttack(c); lastCast = now + 20
      end
    end
  end)

  onKeyDown(function(key)
    if key == 'Escape' then
      local t = g_game.getAttackingCreature()
      if not t or t:getId() == targetId then g_game.cancelAttackAndFollow(); targetId = nil end
    end
  end)

  onTextMessage(function(_, text)
    if lastRecast >= now or not g_game.isAttacking() or not targetId then return end
    local low = text:lower()
    for _, m in ipairs(msgs) do
      if low:find(m) then g_game.cancelAttack(); lastRecast = now + 20; break end
    end
  end)
end

-- =====================================================================
-- 10. ROMANI - AUTO PARTY JOIN (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  macro(100, "Auto Party Join", function()
    local s = player:getShield()
    if s == 3 or s == 5 or s == 7 or s == 9 then return end
    for _, p in ipairs(getSpectators(posz())) do
      if p:isPlayer() and (p:getShield() == 1 or (p:getEmblem() == 1 and p:isPartyLeader())) then
        g_game.partyJoin(p:getId()); return
      end
    end
  end)
end

-- =====================================================================
-- 11. ROMANI - AUTO HEAL 3587 (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local kb = modules.corelib.g_keyboard
  macro(50, "Auto Heal 3587", function()
    if kb.areKeysPressed('F3') then return end
    if hppercent() <= 68 or (hasManaShield() and player:getMana() <= 20) then
      usewith(3587, player); delay(100)
    end
  end)
end

-- =====================================================================
-- 12. ROMANI - PEDRA REVIVER (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  macro(200, "Pedra Reviver", function()
    if hppercent() <= 30 then usewith(3062, player) end
  end)
end



-- =====================================================================
-- 14. ROMANI - SKULL HUNTERS (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local function huntSkull(skullId, maxHp)
    local atk = g_game.getAttackingCreature()
    for _, pla in ipairs(getSpectators(posz())) do
      if pla:isPlayer() and pla ~= player and pla:getEmblem() ~= 1 and pla:getSkull() == skullId and pla:getShield() <= 2 and pla:getHealthPercent() < maxHp then
        if not atk or atk:isMonster() or (atk:isPlayer() and pla:getHealthPercent() < atk:getHealthPercent() * 0.6) then
          g_game.attack(pla)
        end
      end
    end
    delay(100)
  end

  macro(200, "Yellow Skull%", function() huntSkull(1, 90) end)
  macro(200, "White Skull PK%", function() huntSkull(3, 85) end)
  macro(200, "White Skull All", function() huntSkull(3, 100) end)
end



-- =====================================================================
-- 16. ROMANI - COMBO MAKER (Isolado)
-- =====================================================================
do
  setDefaultTab('Romani')
  local opened = { guild = false, party = false }
  local m = macro(1000, "Combo Maker", function()
    if not opened.guild then
      local tab = modules.game_console.getTab("Guild Channel")
      if not tab then g_game.joinChannel(0) elseif not tab:isVisible() then tab:show() end
      opened.guild = true
    end
    if not opened.party then
      local tab = modules.game_console.getTab("Party Channel")
      if not tab then g_game.joinChannel(1) elseif not tab:isVisible() then tab:show() end
      opened.party = true
    end
  end)

  onTalk(function(_, _, _, text)
    if not m.isOn() then return end
    local id = tonumber(text:match("%.?(%d+)"))
    if not id then return end
    local target = getCreatureById(id)
    if target and target:getPosition().z == posz() then
      if not (g_game.getAttackingCreature() and g_game.getAttackingCreature():getId() == id) then g_game.attack(target) end
    end
  end)
end





-- ============================================================
-- CONFIGURACAO
-- ============================================================
setDefaultTab("Romani")
local MULTIPLE_COUNT   = 3      -- quantidade de usos do "Multiple"
local PLAYER_HP_BONUS  = 7      -- % somado ao limite de vida por player na tela
local INTERVALO_COMBO  = 300    -- ms minimos entre tentativas da mesma magia de combo
local INTERVALO_FUGA   = 500    -- ms minimos entre tentativas da mesma magia de fuga
local INTERVALO_KEY    = 150    -- ms minimos entre tentativas da mesma hotkey
local TEMPO_MAX_FIND   = 90000  -- ms maximos que o botao "!" (find CD) fica tentando
local MAX_LOOK_TRIES   = 6      -- tentativas de descobrir a vocacao antes de usar perfil "default"
local IZANAGI_POS      = { x = 1214, y = 686, z = 6 }

-- ============================================================
-- VARIAVEIS COMPARTILHADAS (declaradas antes das funcoes)
-- ============================================================
local comboIcon, comboInterface
local fugaIcon, fugaInterface
local keyIcon, keyInterface

local comboWidgets = {}   -- [entry] = widget
local fugaWidgets  = {}   -- [entry] = widget

local storageProfiles = { comboSpells = {}, fugaSpells = {}, keySpells = {} }

local MAIN_DIRECTORY = "/bot/" .. modules.game_bot.contentsPanel.config:getCurrentOption().text .. "/storage/"
local STORAGE_DIRECTORY = nil

if not g_resources.directoryExists(MAIN_DIRECTORY) then
    g_resources.makeDir(MAIN_DIRECTORY)
end

storage['iconScripts'] = storage['iconScripts'] or {
    comboMacro = false,
    fugaMacro = false,
    keyMacro = false
}
local isOn = storage['iconScripts']

-- ============================================================
-- ARQUIVO DE PERFIL
-- ============================================================
local function readProfile(filePath, callback)
    if g_resources.fileExists(filePath) then
        local status, result = pcall(function()
            return json.decode(g_resources.readFileContents(filePath))
        end)
        if not status then
            return warn("Error: " .. tostring(result))
        end
        callback(result)
    end
end

local function saveProfile()
    if not STORAGE_DIRECTORY then
        return
    end
    local status, result = pcall(function()
        return json.encode(storageProfiles, 2)
    end)
    if not status then
        return warn("Error: " .. tostring(result))
    end
    g_resources.writeFileContents(STORAGE_DIRECTORY, result)
end

-- ============================================================
-- ESTADO DE EXECUCAO (NAO vai para o JSON)
-- cooldowns, vidas, contadores etc. ficam aqui, por entrada
-- ============================================================
local runtime = setmetatable({}, { __mode = "k" })

local function rt(entry)
    local r = runtime[entry]
    if not r then
        r = { lifes = 0, count = MULTIPLE_COUNT, alreadyChecked = false, canReset = false }
        runtime[entry] = r
    end
    return r
end

-- Campos antigos que eram salvos no JSON e agora sao so de execucao
local RUNTIME_FIELDS = { "cooldownSpells", "activeCooldown", "totalCooldown", "lifes",
                         "count", "alreadyChecked", "canReset", "index" }

local function sanitizeEntries(tbl)
    for _, entry in ipairs(tbl) do
        for _, field in ipairs(RUNTIME_FIELDS) do
            entry[field] = nil
        end
    end
end

-- ============================================================
-- UTILITARIOS
-- ============================================================
local lastTry = setmetatable({}, { __mode = "k" })

-- Evita spam de say: so deixa tentar de novo depois de "intervalo" ms
local function podeTentar(chave, intervalo)
    if (lastTry[chave] or 0) > now then
        return false
    end
    lastTry[chave] = now + intervalo
    return true
end

local function firstLetterUpper(str)
    return (str:gsub("(%a)([%w_']*)", function(first, rest)
        return first:upper() .. rest:lower()
    end))
end

local function removeEntry(tbl, entry)
    for i = #tbl, 1, -1 do
        if tbl[i] == entry then
            table.remove(tbl, i)
        end
    end
end

local function formatRemainingTime(time)
    return string.format("%.0f", (time - now) / 1000) .. "s"
end

local function formatOsTime(time)
    return string.format("%.0f", time - os.time()) .. "s"
end

-- So mexe no widget quando o texto/cor realmente mudam
local function setWidgetText(widget, text, color)
    if widget.lastText ~= text then
        widget.lastText = text
        widget:setText(text)
    end
    if widget.lastColor ~= color then
        widget.lastColor = color
        widget:setColor(color)
    end
end

-- Garante que a posicao salva esta dentro da tela
local function safePos(pos, defX, defY)
    local root = g_ui.getRootWidget()
    local w, h = root:getWidth(), root:getHeight()
    if type(pos) ~= "table" or type(pos.x) ~= "number" or type(pos.y) ~= "number"
        or pos.x < 0 or pos.y < 0 or pos.x > w - 20 or pos.y > h - 20 then
        return { x = defX, y = defY }
    end
    return pos
end

local function attachSpellWidgetCallbacks(widget, entry)
    widget.onDragEnter = function(self, mousePos)
        if not modules.corelib.g_keyboard.isCtrlPressed() then
            return false
        end
        self:breakAnchors()
        self.movingReference = {
            x = mousePos.x - self:getX(),
            y = mousePos.y - self:getY()
        }
        return true
    end

    widget.onDragMove = function(self, mousePos, moved)
        if not self.movingReference then
            return false
        end
        local parentRect = self:getParent():getRect()
        local newX = math.min(math.max(parentRect.x, mousePos.x - self.movingReference.x),
            parentRect.x + parentRect.width - self:getWidth())
        local newY = math.min(math.max(parentRect.y - self:getParent():getMarginTop(),
            mousePos.y - self.movingReference.y), parentRect.y + parentRect.height - self:getHeight())
        self:move(newX, newY)
        entry.widgetPos = { x = newX, y = newY }
        return true
    end

    -- salva so quando soltar, nao a cada movimento
    widget.onDragLeave = function(self, pos)
        saveProfile()
        return true
    end
end

-- ============================================================
-- PLAYERS NA TELA (calculado a cada 200ms, nao a cada 10ms)
-- ============================================================
local playersNaTela = 0

macro(200, function()
    local count = 0
    local myName = player:getName()
    local specs = getSpectators(false)
    if specs then
        for _, spec in ipairs(specs) do
            if spec:isPlayer() and spec:getName() ~= myName and spec:getEmblem() ~= 1 then
                count = count + 1
            end
        end
    end
    playersNaTela = count
end)

local function calculatePercentage(var)
    return math.min(var + (playersNaTela * PLAYER_HP_BONUS), 100)
end

-- ============================================================
-- LOGICA DE FUGA
-- ============================================================
local function canCastFuga()
    local time = os.time()
    for _, value in ipairs(storageProfiles.fugaSpells) do
        local r = rt(value)
        if r.activeCooldown and r.activeCooldown >= time then
            if not value.enableLifes or r.lifes > 0 then
                return true
            end
        end
    end
    return false
end

local function stopToCast()
    if not fugaIcon.title:isOn() then
        return false
    end
    local time = os.time()
    local hp = hppercent()
    for _, value in ipairs(storageProfiles.fugaSpells) do
        if value.enabled then
            local r = rt(value)
            if r.activeCooldown and r.activeCooldown >= time then
                return false
            end
            if hp <= calculatePercentage(value.selfHealth) + 3 then
                if not r.totalCooldown or r.totalCooldown <= time then
                    return true
                end
            end
        end
    end
    return false
end

local function isAnySelectedKeyPressed()
    local kb = modules.corelib.g_keyboard

    for _, value in ipairs(storageProfiles.keySpells) do
        if value.enabled and value.keyPress and value.keyPress ~= "" and kb.areKeysPressed(value.keyPress) then
            return true
        end
    end

    if kb.isCtrlPressed() then return true end
    if kb.isShiftPressed() then return true end
    if kb.isAltPressed() then return true end

    if kb.isKeyPressed("Space") or kb.isKeyPressed("`") then
        return true
    end

    return false
end

-- ============================================================
-- UI: MODELOS
-- ============================================================
local spellEntry = [[
UIWidget
  background-color: alpha
  text-offset: 18 0
  focusable: true
  height: 16

  CheckBox
    id: enabled
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: 15
    height: 15
    margin-top: 2
    margin-left: 3

  $focus:
    background-color: #00000055

  CheckBox
    id: showTimespell
    anchors.left: enabled.left
    anchors.verticalCenter: parent.verticalCenter
    width: 15
    height: 15
    margin-top: 2
    margin-left: 15

  $focus:
    background-color: #00000055

  Label
    id: textToSet
    anchors.left: showTimespell.left
    anchors.verticalCenter: parent.verticalCenter
    margin-left: 20

  Button
    id: remove
    !text: tr('x')
    anchors.right: parent.right
    margin-right: 15
    width: 15
    height: 15
    tooltip: Remove Spell
]]

local widgetConfig = [[
UIWidget
  background-color: black
  opacity: 0.8
  padding: 0 5
  focusable: true
  phantom: false
  draggable: true
  text-auto-resize: true
]]

-- ============================================================
-- UI: COMBO
-- ============================================================
comboIcon = setupUI([[
Panel
  height: 20
  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    text: Combo

  Button
    id: settings
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Setup
]])

comboInterface = setupUI([[
MainWindow
  text: Combo Panel
  size: 540 312

  Panel
    image-source: /images/ui/panel_flat
    anchors.top: parent.top
    anchors.right: sep2.left
    anchors.left: parent.left
    anchors.bottom: separator.top
    margin: 5 5 5 5
    image-border: 6
    padding: 3
    size: 310 225

  Panel
    image-source: /images/ui/panel_flat
    anchors.top: parent.top
    anchors.left: sep2.left
    anchors.right: parent.right
    anchors.bottom: separator.top
    margin: 5 5 5 5
    image-border: 6
    padding: 3
    size: 310 225


  TextList
    id: spellList
    anchors.left: parent.left
    anchors.top: parent.top
    padding: 1
    size: 247 205
    margin-top: 11
    margin-left: 11

  VerticalScrollBar
    id: spellListScrollBar
    anchors.top: spellList.top
    anchors.bottom: spellList.bottom
    anchors.right: spellList.right
    step: 14
    pixels-scroll: true

  Button
    id: moveUp
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    margin-bottom: 40
    margin-left: 60
    text: Move Up
    size: 60 17
    font: cipsoftFont

  Button
    id: moveDown
    anchors.bottom: parent.bottom
    anchors.left: moveUp.left
    margin-bottom: 40
    margin-left: 65
    text: Move Down
    size: 60 17
    font: cipsoftFont

  VerticalSeparator
    id: sep2
    anchors.top: parent.top
    anchors.bottom: closeButton.top
    anchors.horizontalCenter: parent.horizontalCenter
    margin-left: 15
    margin-bottom: 5

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 5

  Label
    id: castSpellLabel
    anchors.left: castSpell.right
    anchors.top: parent.top
    text: Nome da Magia
    margin-top: 19
    margin-left: 15

  TextEdit
    id: castSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-top: 15
    margin-left: 34
    width: 100

  Label
    id: orangeSpellLabel
    anchors.left: orangeSpell.right
    anchors.top: parent.top
    text: Magia Laranja
    margin-top: 49
    margin-left: 15

  TextEdit
    id: orangeSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-top: 45
    margin-left: 34
    width: 100

  CheckBox
    id: sameSpell
    anchors.left: orangeSpellLabel.right
    anchors.top: parent.top
    margin-top: 49
    margin-left: 8
    tooltip: Same Spell

  Label
    id: onScreenLabel
    anchors.left: orangeSpell.right
    anchors.top: parent.top
    text: Na Tela
    margin-top: 79
    margin-left: 15

  TextEdit
    id: onScreen
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-left: 34
    margin-top: 75
    width: 100

  Label
    id: cooldownLabel
    anchors.left: cooldown.right
    anchors.top: parent.top
    margin-top: 105
    margin-left: 5
    text: Cooldown

  HorizontalScrollBar
    id: cooldown
    anchors.left: spellList.right
    margin-left: 20
    anchors.top: parent.top
    margin-top: 105
    width: 125
    minimum: 0
    maximum: 60000
    step: 50

  Button
    id: findCD
    anchors.left: cooldownLabel.right
    anchors.top: parent.top
    margin-top: 105
    margin-left: 8
    tooltip: Find CD
    text: !
    size: 15 15

  Label
    id: distanceLabel
    anchors.left: cooldown.right
    anchors.top: parent.top
    margin-top: 135
    margin-left: 5
    text: Distance

  HorizontalScrollBar
    id: distance
    anchors.left: spellList.right
    margin-left: 20
    anchors.top: parent.top
    margin-top: 135
    width: 125
    minimum: 0
    maximum: 10
    step: 1

  Button
    id: insertSpell
    text: Add Spell
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 60 21
    margin-bottom: 40
    margin-right: 20


  Button
    id: closeButton
    !text: tr('Close')
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-right: 5

]], g_ui.getRootWidget())
comboInterface.spellList:setVerticalScrollBar(comboInterface.spellListScrollBar)
comboInterface:hide()

-- ============================================================
-- UI: ESPECIAIS (FUGA)
-- ============================================================
fugaIcon = setupUI([[
Panel
  height: 20
  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    text: Especiais

  Button
    id: settings
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Setup

]])

fugaInterface = setupUI([[
MainWindow
  text: Especiais Panel
  size: 550 322

  Panel
    image-source: /images/ui/panel_flat
    anchors.top: parent.top
    anchors.right: sep2.left
    anchors.left: parent.left
    anchors.bottom: separator.top
    margin: 5 5 5 5
    image-border: 6
    padding: 3
    size: 320 235

  Panel
    image-source: /images/ui/panel_flat
    anchors.top: parent.top
    anchors.left: sep2.left
    anchors.right: parent.right
    anchors.bottom: separator.top
    margin: 5 5 5 5
    image-border: 6
    padding: 3
    size: 320 235


  TextList
    id: spellList
    anchors.left: parent.left
    anchors.top: parent.top
    padding: 1
    size: 240 215
    margin-top: 11
    margin-left: 11

  VerticalScrollBar
    id: spellListScrollBar
    anchors.top: spellList.top
    anchors.bottom: spellList.bottom
    anchors.right: spellList.right
    step: 14
    pixels-scroll: true

  Button
    id: moveUp
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    margin-bottom: 40
    margin-left: 50
    text: Move Up
    size: 60 17
    font: cipsoftFont

  Button
    id: moveDown
    anchors.bottom: parent.bottom
    anchors.left: moveUp.left
    margin-bottom: 40
    margin-left: 65
    text: Move Down
    size: 60 17
    font: cipsoftFont

  VerticalSeparator
    id: sep2
    anchors.top: parent.top
    anchors.bottom: closeButton.top
    anchors.horizontalCenter: parent.horizontalCenter
    margin-left: 3
    margin-bottom: 5

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 5

  Label
    id: castSpellLabel
    anchors.left: castSpell.right
    anchors.top: parent.top
    text: Nome da Magia
    margin-top: 19
    margin-left: 15

  TextEdit
    id: castSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-left: 34
    margin-top: 15
    width: 100

  Label
    id: orangeSpellLabel
    anchors.left: orangeSpell.right
    anchors.top: parent.top
    text: Magia Laranja
    margin-top: 49
    margin-left: 15

  TextEdit
    id: orangeSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-top: 45
    margin-left: 34
    width: 100

  CheckBox
    id: sameSpell
    anchors.left: orangeSpellLabel.right
    anchors.top: parent.top
    margin-top: 49
    margin-left: 8
    tooltip: Same Spell

  Label
    id: onScreenLabel
    anchors.left: orangeSpell.right
    anchors.top: parent.top
    text: Na Tela
    margin-top: 79
    margin-left: 15

  TextEdit
    id: onScreen
    anchors.left: spellList.right
    anchors.top: parent.top
    margin-left: 34
    margin-top: 75
    width: 100

  Label
    id: hppercentLabel
    anchors.left: hppercent.right
    anchors.top: parent.top
    margin-top: 105
    margin-left: 5
    text: Porcentagem Vida

  HorizontalScrollBar
    id: hppercent
    anchors.left: spellList.right
    margin-left: 20
    anchors.top: parent.top
    margin-top: 105
    width: 125
    minimum: 0
    maximum: 100
    step: 1

  Label
    id: cooldownTotalLabel
    anchors.left: hppercent.right
    anchors.top: parent.top
    margin-top: 135
    margin-left: 5
    text: Tempo Cooldown

  HorizontalScrollBar
    id: cooldownTotal
    anchors.left: spellList.right
    margin-left: 20
    anchors.top: parent.top
    margin-top: 135
    width: 125
    minimum: 0
    maximum: 180
    step: 1

  Label
    id: cooldownActiveLabel
    anchors.left: hppercent.right
    anchors.top: parent.top
    margin-top: 165
    margin-left: 5
    text: Tempo ativo

  HorizontalScrollBar
    id: cooldownActive
    anchors.left: spellList.right
    margin-left: 20
    anchors.top: parent.top
    margin-top: 165
    width: 125
    minimum: 0
    maximum: 180
    step: 1

  CheckBox
    id: reviveOption
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    !text: tr('Revive')
    tooltip: Revive Especiais
    width: 60
    margin-bottom: 65
    margin-left: 40

  CheckBox
    id: lifesOption
    anchors.bottom: parent.bottom
    anchors.left: reviveOption.right
    tooltip: Lifes Especiais
    width: 60
    !text: tr('Lifes')
    margin-bottom: 65
    margin-left: 10

  CheckBox
    id: multipleOption
    anchors.bottom: parent.bottom
    anchors.left: lifesOption.right
    !text: tr('Multiple')
    tooltip: Multiple Scape
    margin-bottom: 65
    width: 80
    margin-left: 5

  SpinBox
    id: lifesValue
    anchors.bottom: parent.bottom
    anchors.left: lifesOption.right
    margin-bottom: 60
    margin-left: 5
    size: 27 20
    minimum: 0
    maximum: 10
    step: 1
    editable: true
    focusable: true

  Button
    id: insertSpell
    text: Add Spell
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 60 21
    margin-bottom: 40
    margin-right: 20


  Button
    id: closeButton
    !text: tr('Close')
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-right: 5

]], g_ui.getRootWidget())
fugaInterface.spellList:setVerticalScrollBar(fugaInterface.spellListScrollBar)
fugaInterface:hide()

-- ============================================================
-- UI: HOTKEYS
-- ============================================================
keyIcon = setupUI([[
Panel
  height: 17
  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    text: Hotkeys

  Button
    id: settings
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Setup
]])

keyInterface = setupUI([[
MainWindow
  text: Hotkeys Panel
  size: 300 400

  Panel
    image-source: /images/ui/panel_flat
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: separator.top
    margin: 5 5 5 5
    image-border: 6
    padding: 3
    size: 320 235

  TextList
    id: spellList
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    padding: 1
    size: 240 215
    margin-top: 11

  Label
    id: castSpellLabel
    anchors.right: parent.right
    anchors.bottom: castSpell.top
    text: Spell Name
    margin-bottom: 5
    margin-right: 75

  TextEdit
    id: castSpell
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    margin-bottom: 60
    margin-right: 14
    width: 125

  Label
    id: keyLabel
    anchors.left: parent.left
    anchors.bottom: castSpell.top
    text: Key
    margin-bottom: 5
    margin-left: 15

  TextEdit
    id: key
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    margin-bottom: 60
    margin-left: 14
    width: 70
    editable: false

  VerticalScrollBar
    id: spellListScrollBar
    anchors.top: spellList.top
    anchors.bottom: spellList.bottom
    anchors.right: spellList.right
    step: 14
    pixels-scroll: true

  Button
    id: insertKey
    text: Insert Key
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 60 25
    margin-right: 5
    margin-bottom: 5

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 5

  Button
    id: closeButton
    !text: tr('Close')
    font: cipsoftFont
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    size: 45 25
    margin-left: 4
    margin-bottom: 5

]], g_ui.getRootWidget())
keyInterface.spellList:setVerticalScrollBar(keyInterface.spellListScrollBar)
keyInterface:hide()

-- ============================================================
-- BOTOES LIGAR/DESLIGAR E ABRIR/FECHAR JANELAS
-- ============================================================
local function setupIcon(icon, interface, flag)
    icon.title:setOn(isOn[flag])
    icon.title.onClick = function(widget)
        isOn[flag] = not isOn[flag]
        widget:setOn(isOn[flag])
    end

    icon.settings.onClick = function(widget)
        if not interface:isVisible() then
            interface:show()
            interface:raise()
            interface:focus()
        else
            interface:hide()
            saveProfile()
        end
    end

    interface.closeButton.onClick = function(widget)
        interface:hide()
        saveProfile()
    end
end

setupIcon(comboIcon, comboInterface, "comboMacro")
setupIcon(fugaIcon, fugaInterface, "fugaMacro")
setupIcon(keyIcon, keyInterface, "keyMacro")

-- ============================================================
-- MOVER ENTRADAS NA LISTA (Move Up / Move Down)
-- ============================================================
local function moveEntry(list, tbl, refresh, delta)
    local action = list.spellList:getFocusedChild()
    if not action then
        return
    end
    local index = list.spellList:getChildIndex(action)
    local newIndex = index + delta
    if newIndex < 1 or newIndex > #tbl then
        return
    end

    tbl[index], tbl[newIndex] = tbl[newIndex], tbl[index]
    refresh(list, tbl)

    local child = list.spellList:getChildByIndex(newIndex)
    if child then
        pcall(function() list.spellList:focusChild(child, MouseFocusReason) end)
        pcall(function() list.spellList:ensureChildVisible(child) end)
    end
    saveProfile()
end

-- ============================================================
-- COMBO: CONTROLES DA JANELA
-- ============================================================
comboInterface.cooldown:setText('0ms')
comboInterface.cooldown.onValueChange = function(widget, value)
    if value >= 1000 then
        widget:setText(value / 1000 .. 's')
    else
        widget:setText(value .. 'ms')
    end
end

comboInterface.distance:setText('0')
comboInterface.distance.onValueChange = function(widget, value)
    widget:setText(value)
end

comboInterface.sameSpell:setChecked(true)
comboInterface.orangeSpell:setEnabled(false)
comboInterface.sameSpell.onCheckChange = function(widget, checked)
    if checked then
        comboInterface.orangeSpell:setEnabled(false)
    else
        comboInterface.orangeSpell:setEnabled(true)
        comboInterface.orangeSpell:setText(comboInterface.castSpell:getText())
    end
end

-- ============================================================
-- COMBO: LISTA
-- ============================================================
local function refreshComboList(list, tbl)
    if not tbl then
        return
    end
    for _, child in pairs(list.spellList:getChildren()) do
        child:destroy()
    end
    for _, w in pairs(comboWidgets) do
        w:destroy()
    end
    comboWidgets = {}

    for position, entry in ipairs(tbl) do
        local label = setupUI(spellEntry, list.spellList)
        local widget = setupUI(widgetConfig, g_ui.getRootWidget())
        widget:setText(firstLetterUpper(entry.spellCast))
        attachSpellWidgetCallbacks(widget, entry)

        entry.widgetPos = safePos(entry.widgetPos, 0, 50 + 20 * (position - 1))
        widget:setPosition(entry.widgetPos)
        comboWidgets[entry] = widget

        local function destroyEntryWidgets()
            widget:destroy()
            label:destroy()
            comboWidgets[entry] = nil
        end

        label.onDoubleClick = function()
            list.castSpell:setText(entry.spellCast)
            if entry.orangeSpell and entry.orangeSpell ~= entry.spellCast then
                list.sameSpell:setChecked(false)
                list.orangeSpell:setEnabled(true)
                list.orangeSpell:setText(entry.orangeSpell)
            else
                list.sameSpell:setChecked(true)
                list.orangeSpell:setEnabled(false)
                list.orangeSpell:clearText()
            end
            list.onScreen:setText(entry.onScreen)
            list.cooldown:setValue(entry.cooldown)
            list.distance:setValue(entry.distance)
            removeEntry(tbl, entry)
            destroyEntryWidgets()
            saveProfile()
        end

        label.enabled:setChecked(entry.enabled)
        label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
        label.enabled.onClick = function()
            entry.enabled = not entry.enabled
            label.enabled:setChecked(entry.enabled)
            label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
            saveProfile()
        end

        label.showTimespell:setChecked(entry.enableTimeSpell)
        label.showTimespell:setTooltip(not entry.enableTimeSpell and 'Enable Time Spell' or 'Disable Time Spell')
        label.showTimespell.onClick = function()
            entry.enableTimeSpell = not entry.enableTimeSpell
            label.showTimespell:setChecked(entry.enableTimeSpell)
            label.showTimespell:setTooltip(not entry.enableTimeSpell and 'Enable Time Spell' or 'Disable Time Spell')
            if entry.enableTimeSpell then widget:show() else widget:hide() end
            saveProfile()
        end
        if entry.enableTimeSpell then widget:show() else widget:hide() end

        label.remove.onClick = function()
            removeEntry(tbl, entry)
            destroyEntryWidgets()
            saveProfile()
        end

        label.textToSet:setText(firstLetterUpper(entry.spellCast))
        label:setTooltip('Orange Message: ' .. entry.orangeSpell .. ' | Na Tela: ' .. entry.onScreen ..
                             ' | Cooldown: ' .. entry.cooldown / 1000 .. 's | Distance: ' .. entry.distance)
    end
end

comboInterface.insertSpell.onClick = function(widget)
    local spellName = comboInterface.castSpell:getText():trim():lower()
    local onScreen = comboInterface.onScreen:getText()
    local cooldown = comboInterface.cooldown:getValue()
    local distance = comboInterface.distance:getValue()

    if spellName:len() == 0 then
        return warn('Invalid Spell Name.')
    end

    local orangeMsg
    if comboInterface.sameSpell:isChecked() then
        orangeMsg = spellName
    else
        orangeMsg = comboInterface.orangeSpell:getText():trim():lower()
        if orangeMsg:len() == 0 then
            return warn('Invalid Magia Laranja.')
        end
    end

    if onScreen:len() == 0 then
        return warn('Invalid Text Na Tela')
    end
    if cooldown == 0 then
        return warn('Invalid Cooldown.')
    end
    if distance == 0 then
        return warn('Invalid Distance')
    end

    table.insert(storageProfiles.comboSpells, {
        spellCast = spellName,
        onScreen = onScreen,
        orangeSpell = orangeMsg,
        cooldown = cooldown,
        distance = distance,
        enableTimeSpell = true,
        enabled = true
    })
    refreshComboList(comboInterface, storageProfiles.comboSpells)
    saveProfile()

    comboInterface.castSpell:clearText()
    comboInterface.orangeSpell:clearText()
    comboInterface.onScreen:clearText()
    comboInterface.sameSpell:setChecked(true)
    comboInterface.orangeSpell:setEnabled(false)
    comboInterface.cooldown:setValue(0)
    comboInterface.distance:setValue(0)
end

comboInterface.moveUp.onClick = function()
    moveEntry(comboInterface, storageProfiles.comboSpells, refreshComboList, -1)
end

comboInterface.moveDown.onClick = function()
    moveEntry(comboInterface, storageProfiles.comboSpells, refreshComboList, 1)
end

refreshComboList(comboInterface, storageProfiles.comboSpells)

-- ============================================================
-- COMBO: DESCOBRIR COOLDOWN (botao "!")
-- ============================================================
local detectOrangeSpell, testSpell = false, false
local spellTime = { 0, '' }
local findDeadline = 0

comboInterface.findCD.onClick = function(widget)
    if comboInterface.castSpell:getText():trim():len() == 0 then
        return warn('Preencha o Nome da Magia antes de usar o "!".')
    end
    detectOrangeSpell, testSpell = true, true
    spellTime = { 0, '' }
    findDeadline = now + TEMPO_MAX_FIND
end

macro(100, function()
    if not testSpell then
        return
    end
    if now > findDeadline then
        testSpell, detectOrangeSpell = false, false
        return warn('Find CD cancelado: a magia nao confirmou a tempo.')
    end
    say(comboInterface.castSpell:getText())
end)

onTalk(function(name, level, mode, text, channelId, pos)
    if not detectOrangeSpell then
        return
    end
    if player:getName() ~= name then
        return
    end

    local orange = comboInterface.orangeSpell:getText():trim():lower()
    local verifying = orange:len() > 0 and orange or comboInterface.castSpell:getText():lower():trim()

    if text:lower():trim() == verifying then
        if spellTime[2] == verifying then
            comboInterface.cooldown:setValue(now - spellTime[1])
            detectOrangeSpell = false
            testSpell = false
        end
        spellTime = { now, verifying }
    end
end)

-- ============================================================
-- COMBO: ATUALIZA TEXTO DOS WIDGETS
-- ============================================================
macro(100, function()
    for _, spellConfig in ipairs(storageProfiles.comboSpells) do
        local widget = comboWidgets[spellConfig]
        if widget then
            local r = rt(spellConfig)
            if not r.cooldownSpells or r.cooldownSpells < now then
                setWidgetText(widget, firstLetterUpper(spellConfig.onScreen) .. ' |  OK!', 'green')
            else
                setWidgetText(widget, firstLetterUpper(spellConfig.onScreen) .. ' | ' ..
                    formatRemainingTime(r.cooldownSpells), 'red')
            end
        end
    end
end)

-- ============================================================
-- FUGA: CONTROLES DA JANELA
-- ============================================================
fugaInterface.hppercent:setText('0%')
fugaInterface.hppercent.onValueChange = function(widget, value)
    widget:setText(value .. '%')
end

fugaInterface.cooldownTotal:setText('0s')
fugaInterface.cooldownTotal.onValueChange = function(widget, value)
    widget:setText(value .. 's')
end

fugaInterface.cooldownActive:setText('0s')
fugaInterface.cooldownActive.onValueChange = function(widget, value)
    widget:setText(value .. 's')
end

fugaInterface.sameSpell:setChecked(true)
fugaInterface.orangeSpell:setEnabled(false)
fugaInterface.sameSpell.onCheckChange = function(widget, checked)
    if checked then
        fugaInterface.orangeSpell:setEnabled(false)
    else
        fugaInterface.orangeSpell:setEnabled(true)
        fugaInterface.orangeSpell:setText(fugaInterface.castSpell:getText())
    end
end

fugaInterface.lifesValue:hide()
fugaInterface.lifesOption.onCheckChange = function(self, checked)
    if checked then
        fugaInterface.multipleOption:hide()
        fugaInterface.lifesValue:show()
    else
        fugaInterface.multipleOption:show()
        fugaInterface.lifesValue:hide()
    end
end

-- ============================================================
-- FUGA: LISTA
-- ============================================================
local function refreshFugaList(list, tbl)
    if not tbl then
        return
    end
    for _, child in pairs(list.spellList:getChildren()) do
        child:destroy()
    end
    for _, w in pairs(fugaWidgets) do
        w:destroy()
    end
    fugaWidgets = {}

    for position, entry in ipairs(tbl) do
        local label = setupUI(spellEntry, list.spellList)
        local widget = setupUI(widgetConfig, g_ui.getRootWidget())
        widget:setText(firstLetterUpper(entry.spellCast))
        attachSpellWidgetCallbacks(widget, entry)

        -- x = 220 para nao nascer em cima dos widgets do combo
        entry.widgetPos = safePos(entry.widgetPos, 220, 50 + 20 * (position - 1))
        widget:setPosition(entry.widgetPos)
        fugaWidgets[entry] = widget

        if entry.enableTimeSpell then widget:show() else widget:hide() end

        local function destroyEntryWidgets()
            widget:destroy()
            label:destroy()
            fugaWidgets[entry] = nil
        end

        label.onDoubleClick = function()
            list.castSpell:setText(entry.spellCast)
            if entry.orangeSpell and entry.orangeSpell ~= entry.spellCast then
                list.sameSpell:setChecked(false)
                list.orangeSpell:setEnabled(true)
                list.orangeSpell:setText(entry.orangeSpell)
            else
                list.sameSpell:setChecked(true)
                list.orangeSpell:setEnabled(false)
                list.orangeSpell:clearText()
            end
            list.onScreen:setText(entry.onScreen)
            list.hppercent:setValue(entry.selfHealth)
            list.cooldownTotal:setValue(entry.cooldownTotal)
            list.cooldownActive:setValue(entry.cooldownActive)

            -- restaura as opcoes que antes se perdiam ao editar
            list.reviveOption:setChecked(entry.enableRevive == true)
            list.lifesOption:setChecked(entry.enableLifes == true)
            list.multipleOption:setChecked(entry.enableMultiple == true and not entry.enableLifes)
            if entry.enableLifes then
                list.lifesValue:setValue(entry.amountLifes or 0)
            end

            removeEntry(tbl, entry)
            destroyEntryWidgets()
            saveProfile()
        end

        label.enabled:setChecked(entry.enabled)
        label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
        label.enabled.onClick = function()
            entry.enabled = not entry.enabled
            label.enabled:setChecked(entry.enabled)
            label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
            saveProfile()
        end

        label.showTimespell:setChecked(entry.enableTimeSpell)
        label.showTimespell:setTooltip(not entry.enableTimeSpell and 'Enable Time Spell' or 'Disable Time Spell')
        label.showTimespell.onClick = function()
            entry.enableTimeSpell = not entry.enableTimeSpell
            label.showTimespell:setChecked(entry.enableTimeSpell)
            label.showTimespell:setTooltip(not entry.enableTimeSpell and 'Enable Time Spell' or 'Disable Time Spell')
            if entry.enableTimeSpell then widget:show() else widget:hide() end
            saveProfile()
        end

        label.remove.onClick = function()
            removeEntry(tbl, entry)
            destroyEntryWidgets()
            saveProfile()
        end

        label.textToSet:setText(firstLetterUpper(entry.spellCast))
        label:setTooltip('Orange Message: ' .. entry.orangeSpell .. ' | Na Tela: ' .. entry.onScreen ..
                             ' | Tempo Cooldown: ' .. entry.cooldownTotal .. 's | Tempo ativo: ' ..
                             entry.cooldownActive .. 's | Hppercent: ' .. entry.selfHealth)
    end
end

fugaInterface.moveUp.onClick = function()
    moveEntry(fugaInterface, storageProfiles.fugaSpells, refreshFugaList, -1)
end

fugaInterface.moveDown.onClick = function()
    moveEntry(fugaInterface, storageProfiles.fugaSpells, refreshFugaList, 1)
end

fugaInterface.insertSpell.onClick = function(widget)
    local spellName = fugaInterface.castSpell:getText():trim():lower()
    local onScreen = fugaInterface.onScreen:getText()
    local selfHealth = fugaInterface.hppercent:getValue()
    local cooldownTotal = fugaInterface.cooldownTotal:getValue()
    local cooldownActive = fugaInterface.cooldownActive:getValue()

    if spellName:len() == 0 then
        return warn('Invalid Spell Name.')
    end

    local orangeMsg
    if fugaInterface.sameSpell:isChecked() then
        orangeMsg = spellName
    else
        orangeMsg = fugaInterface.orangeSpell:getText():trim():lower()
        if orangeMsg:len() == 0 then
            return warn('Invalid Magia Laranja.')
        end
    end

    if onScreen:len() == 0 then
        return warn('Invalid Text Na Tela')
    end
    if selfHealth == 0 then
        return warn('Invalid Hppercent.')
    end
    if cooldownTotal == 0 then
        return warn('Invalid Cooldown Total.')
    end

    local spellConfig = {
        spellCast = spellName,
        orangeSpell = orangeMsg,
        onScreen = onScreen,
        selfHealth = selfHealth,
        cooldownActive = cooldownActive,
        cooldownTotal = cooldownTotal,
        enableTimeSpell = true,
        enabled = true
    }

    if fugaInterface.lifesOption:isChecked() then
        if fugaInterface.lifesValue:getValue() == 0 then
            return warn('Invalid Life Value.')
        end
        spellConfig.enableLifes = true
        spellConfig.amountLifes = fugaInterface.lifesValue:getValue()
    end
    if fugaInterface.reviveOption:isChecked() then
        spellConfig.enableRevive = true
    end
    if fugaInterface.multipleOption:isChecked() and not spellConfig.enableLifes then
        spellConfig.enableMultiple = true
    end

    table.insert(storageProfiles.fugaSpells, spellConfig)
    refreshFugaList(fugaInterface, storageProfiles.fugaSpells)
    saveProfile()

    fugaInterface.castSpell:clearText()
    fugaInterface.orangeSpell:clearText()
    fugaInterface.onScreen:clearText()
    fugaInterface.sameSpell:setChecked(true)
    fugaInterface.orangeSpell:setEnabled(false)
    fugaInterface.cooldownTotal:setValue(0)
    fugaInterface.cooldownActive:setValue(0)
    fugaInterface.hppercent:setValue(0)
    fugaInterface.reviveOption:setChecked(false)
    fugaInterface.lifesOption:setChecked(false)
    fugaInterface.multipleOption:setChecked(false)
    fugaInterface.multipleOption:show()
    fugaInterface.lifesValue:hide()
end

refreshFugaList(fugaInterface, storageProfiles.fugaSpells)

-- ============================================================
-- FUGA: ESTADO (separado do desenho)
-- ============================================================
macro(200, function()
    local time = os.time()
    for _, v in ipairs(storageProfiles.fugaSpells) do
        local r = rt(v)
        if r.activeCooldown and r.activeCooldown > time then
            if v.enableLifes and r.lifes == 0 then
                r.activeCooldown = nil
            end
        elseif not (r.totalCooldown and r.totalCooldown > time) then
            -- magia pronta de novo: reseta contadores
            if v.enableMultiple and r.canReset then
                r.count = MULTIPLE_COUNT
                r.canReset = false
            end
            if v.enableLifes then
                r.lifes = 0
            end
            if v.enableRevive then
                r.alreadyChecked = false
            end
        end
    end
end)

-- FUGA: DESENHO DOS WIDGETS
macro(200, function()
    local time = os.time()
    for _, v in ipairs(storageProfiles.fugaSpells) do
        local widget = fugaWidgets[v]
        if widget then
            local r = rt(v)
            local text = firstLetterUpper(v.onScreen)
            local color = 'green'

            if r.activeCooldown and r.activeCooldown > time then
                text = text .. ' | ' .. formatOsTime(r.activeCooldown)
                color = 'blue'
            elseif r.totalCooldown and r.totalCooldown > time then
                text = text .. ' | ' .. formatOsTime(r.totalCooldown)
                color = 'red'
            else
                text = text .. ' | OK!'
            end

            if v.enableMultiple and r.count > 0 then
                text = 'COUNT: ' .. r.count .. ' | ' .. text
            end
            if v.enableLifes and r.lifes > 0 then
                text = 'VIDAS: ' .. r.lifes .. ' | ' .. text
            end

            setWidgetText(widget, text, color)
        end
    end
end)

-- ============================================================
-- HOTKEYS: JANELA
-- ============================================================
local capturandoTecla = false
keyInterface.key.onHoverChange = function(widget, hovered)
    capturandoTecla = hovered
end

-- registrado UMA vez (antes vazava um listener a cada hover)
onKeyPress(function(key)
    if capturandoTecla and keyInterface:isVisible() then
        keyInterface.key:setText(key)
    end
end)

local function refreshKeyList(list, tbl)
    if not tbl then
        return
    end
    for _, child in pairs(list.spellList:getChildren()) do
        child:destroy()
    end

    for _, entry in ipairs(tbl) do
        local label = setupUI(spellEntry, list.spellList)
        label.showTimespell:hide()

        label.onDoubleClick = function()
            list.key:setText(entry.keyPress)
            list.castSpell:setText(entry.spellCast)
            removeEntry(tbl, entry)
            label:destroy()
            saveProfile()
        end

        label.enabled:setChecked(entry.enabled)
        label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
        label.enabled.onClick = function()
            entry.enabled = not entry.enabled
            label.enabled:setChecked(entry.enabled)
            label.enabled:setTooltip(not entry.enabled and 'Enable Spell' or 'Disable Spell')
            saveProfile()
        end

        label.remove.onClick = function()
            removeEntry(tbl, entry)
            label:destroy()
            saveProfile()
        end

        label.textToSet:setText(firstLetterUpper(entry.spellCast) .. ' | Key: ' .. entry.keyPress)
    end
end

keyInterface.insertKey.onClick = function(widget)
    local keyPressed = keyInterface.key:getText()
    local spellName = keyInterface.castSpell:getText():lower():trim()

    if not keyPressed or keyPressed:len() == 0 then
        return warn('Invalid Key.')
    end
    if spellName:len() == 0 then
        return warn('Invalid Spell Name.')
    end
    for _, config in ipairs(storageProfiles.keySpells) do
        if config.keyPress == keyPressed then
            return warn('Key Already Added.')
        end
    end

    table.insert(storageProfiles.keySpells, {
        spellCast = spellName,
        keyPress = keyPressed,
        enabled = true
    })
    refreshKeyList(keyInterface, storageProfiles.keySpells)
    saveProfile()
    keyInterface.key:clearText()
    keyInterface.castSpell:clearText()
end

refreshKeyList(keyInterface, storageProfiles.keySpells)

-- ============================================================
-- PERFIL POR VOCACAO
-- ============================================================
local activeProfileCharacter
local nextVocationLookAt = 0
local lookAttempts = 0

local function refreshAll()
    refreshComboList(comboInterface, storageProfiles.comboSpells)
    refreshFugaList(fugaInterface, storageProfiles.fugaSpells)
    refreshKeyList(keyInterface, storageProfiles.keySpells)
end

local function newEmptyProfile()
    return { comboSpells = {}, fugaSpells = {}, keySpells = {} }
end

local function clearVocationProfile()
    STORAGE_DIRECTORY = nil
    storageProfiles = newEmptyProfile()
    refreshAll()
end

onTextMessage(function(mode, text)
    if not text or not text:starts("You see yourself.") then
        return
    end

    local currentPlayer = g_game.getLocalPlayer()
    if not currentPlayer then
        return
    end

    local vocationWords = {}
    local foundAre = false
    for _, word in ipairs(text:split(" ")) do
        if foundAre then
            if word == "and" then
                break
            end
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
        storage.detectedVocation = table.concat(vocationWords, " ")
        storage.detectedVocationCharacter = currentPlayer:getName()
    end
end)

macro(1000, function()
    local currentPlayer = g_game.getLocalPlayer()
    if not currentPlayer then
        return
    end

    local characterName = currentPlayer:getName()
    if activeProfileCharacter ~= characterName then
        activeProfileCharacter = characterName
        storage.detectedVocation = nil
        storage.detectedVocationCharacter = nil
        nextVocationLookAt = 0
        lookAttempts = 0
        clearVocationProfile()
    end

    local vocation
    if storage.detectedVocationCharacter == characterName
        and type(storage.detectedVocation) == "string"
        and storage.detectedVocation:trim():len() > 0 then
        vocation = storage.detectedVocation
    elseif lookAttempts >= MAX_LOOK_TRIES then
        vocation = "default" -- nao conseguiu ler a vocacao: usa perfil padrao
    else
        if now >= nextVocationLookAt then
            g_game.look(currentPlayer)
            lookAttempts = lookAttempts + 1
            nextVocationLookAt = now + 10000
        end
        return
    end

    local profileKey = vocation:trim():lower():gsub("[^%w_-]", "_")
    local profilePath = MAIN_DIRECTORY .. g_game.getWorldName() .. "_" .. profileKey .. ".json"

    if profilePath == STORAGE_DIRECTORY then
        return
    end

    STORAGE_DIRECTORY = profilePath
    storageProfiles = newEmptyProfile()

    readProfile(STORAGE_DIRECTORY, function(result)
        if type(result) ~= "table" then
            return
        end
        storageProfiles = result
        if type(storageProfiles.comboSpells) ~= "table" then storageProfiles.comboSpells = {} end
        if type(storageProfiles.fugaSpells) ~= "table" then storageProfiles.fugaSpells = {} end
        if type(storageProfiles.keySpells) ~= "table" then storageProfiles.keySpells = {} end

        -- limpa campos de execucao que versoes antigas salvavam no JSON
        sanitizeEntries(storageProfiles.comboSpells)
        sanitizeEntries(storageProfiles.fugaSpells)
        sanitizeEntries(storageProfiles.keySpells)
    end)

    refreshAll()
end)

-- ============================================================
-- MACRO COMBO
-- ============================================================
macro(10, function()
    if not comboIcon.title:isOn() then
        return
    end
    if stopToCast() then
        return
    end
    if isAnySelectedKeyPressed() then
        return
    end
    if not g_game.isAttacking() then
        return
    end

    local target = g_game.getAttackingCreature()
    if not target then
        return
    end
    local targetPos = target:getPosition()
    local playerPos = player:getPosition()
    if not targetPos or not playerPos or targetPos.z ~= playerPos.z then
        return
    end

    local targetDistance = getDistanceBetween(playerPos, targetPos)
    for _, value in ipairs(storageProfiles.comboSpells) do
        if value.enabled and targetDistance <= value.distance then
            local r = rt(value)
            if (not r.cooldownSpells or r.cooldownSpells <= now) and podeTentar(value, INTERVALO_COMBO) then
                say(value.spellCast)
                break -- respeita a ordem da lista: uma magia por vez
            end
        end
    end
end)

-- ============================================================
-- MACRO FUGA
-- ============================================================
macro(100, function()
    if not fugaIcon.title:isOn() then
        return
    end
    if isInPz() then
        return
    end

    local selfHealth = hppercent()
    if selfHealth <= 0 then
        return
    end

    local time = os.time()
    for _, value in ipairs(storageProfiles.fugaSpells) do
        if value.enabled and selfHealth <= calculatePercentage(value.selfHealth) then
            local r = rt(value)
            if (not r.totalCooldown or r.totalCooldown <= time) and not canCastFuga()
                and podeTentar(value, INTERVALO_FUGA) then
                say(value.spellCast)
                break
            end
        end
    end
end)

-- ============================================================
-- MACRO HOTKEYS
-- ============================================================
local function chatAberto()
    local console = modules.game_console
    if console and console.isChatEnabled then
        local ok, res = pcall(console.isChatEnabled)
        return ok and res
    end
    return false
end

macro(10, function()
    if not keyIcon.title:isOn() then
        return
    end
    if chatAberto() then
        return
    end
    for _, value in ipairs(storageProfiles.keySpells) do
        if value.enabled and modules.corelib.g_keyboard.areKeysPressed(value.keyPress)
            and podeTentar(value, INTERVALO_KEY) then
            say(value.spellCast)
        end
    end
end)

-- ============================================================
-- MENSAGENS LARANJA: INICIAM OS COOLDOWNS
-- ============================================================
onTalk(function(name, level, mode, text, channelId, pos)
    if name ~= player:getName() then
        return
    end
    text = text:lower():trim()

    for _, value in ipairs(storageProfiles.comboSpells) do
        if text == value.orangeSpell then
            rt(value).cooldownSpells = now + value.cooldown
            break
        end
    end

    local time = os.time()
    for _, value in ipairs(storageProfiles.fugaSpells) do
        if text == value.orangeSpell then
            local r = rt(value)

            if value.enableLifes then
                r.activeCooldown = time + value.cooldownActive
                r.totalCooldown = time + value.cooldownTotal
                r.lifes = value.amountLifes or 0
            end

            if value.enableRevive and not r.alreadyChecked then
                r.totalCooldown = time + value.cooldownTotal
                r.activeCooldown = time + value.cooldownActive
                r.alreadyChecked = true
            end

            if value.enableMultiple then
                if r.count > 0 then
                    r.count = r.count - 1
                    r.activeCooldown = time + value.cooldownActive
                    if r.count == 0 then
                        r.totalCooldown = time + value.cooldownTotal
                        r.canReset = true
                    end
                end
            end

            if not (value.enableLifes or value.enableRevive or value.enableMultiple) then
                r.activeCooldown = time + value.cooldownActive
                r.totalCooldown = time + value.cooldownTotal
            end
        end
    end
end)

-- Perdeu uma vida das especiais com "Lifes"
onTextMessage(function(mode, text)
    if not text or not text:lower():find('morreu e renasceu') then
        return
    end
    local time = os.time()
    for _, value in ipairs(storageProfiles.fugaSpells) do
        if value.enableLifes then
            local r = rt(value)
            if r.activeCooldown and r.activeCooldown >= time then
                r.lifes = math.max(0, r.lifes - 1)
            end
        end
    end
end)

-- Izanagi: ao chegar na posicao, cancela o cooldown ativo
onPlayerPositionChange(function(newPos, oldPos)
    if not newPos then
        return
    end
    if newPos.x ~= IZANAGI_POS.x or newPos.y ~= IZANAGI_POS.y or newPos.z ~= IZANAGI_POS.z then
        return
    end
    for _, value in ipairs(storageProfiles.fugaSpells) do
        if value.enableRevive and value.spellCast == 'izanagi' then
            local r = rt(value)
            r.activeCooldown = nil
            r.alreadyChecked = true
        end
    end
end)






setDefaultTab ("Romani")


macro(400, 'Tirar red', function()
if (player:getSkull() == 4) then
usewith(7474, player)
end
end)



setDefaultTab ("Romani")

local macroSubstituirMw = macro(10000, 'Substituir MW',function()

end)
-- Substituir MW
local idMw = 3633
local idSubstituirMw = 1358 -- opção 1
-- local idSubstituirMw = 4464 -- opção 2
-- local idSubstituirMw = 1600 -- opção 3

onAddThing(function(tile, thing)
  if macroSubstituirMw:isOff() then return end;

  if thing:getId() == idMw then
    thing:setId(idSubstituirMw)
  end
end)




setDefaultTab ("Romani")
local opcode = 162;
local OutputMessage = modules._G.OutputMessage;
local ProtocolGame = g_game.getProtocolGame();

local doFollow = function(player)
    local msg = OutputMessage.create();
    msg:addU8(opcode);
    msg:addU32(player:getId());
    ProtocolGame:send(msg);
end

macro(1, "Runar", function()
    if (isInPz()) then
        g_game.cancelFollow();
        return; 
    end
    
    -- local followingCreature = g_game.getFollowingCreature();
    -- if (followingCreature ~= player) then
        -- g_game.follow(player);
    -- end
    doFollow(player);
end)












local foodId = 3582
local successMessage = "Crunch."
local eatInterval = 30000
local lastEatTime = 0
local lastAttackTime = 0
local soulLimit = 200

onTextMessage(function(mode, text)
    if text == successMessage then
        lastEatTime = now
    end
end)

onAttackingCreatureChange(function(creature)
    if creature and creature:isPlayer() then
        lastAttackTime = now
    end
end)

macro(eatInterval, "Comer Food", function()
    if now - lastAttackTime < 5000 then return end
    if player:getSoul() >= soulLimit then return end
    if now - lastEatTime >= eatInterval then
        use(foodId)
    end
end)



-- corrigir zoom
onPlayerPositionChange(function(newPos, oldPos)
    if oldPos.x ~= newPos.x or oldPos.y ~= newPos.y or oldPos.z ~= newPos.z then
        modules.game_interface.getMapPanel():setZoom(12)
    end
end)

function actualDirection()
    local dir = player:getDirection()
    if dir > 3 then
        if dir < 6 then
            return 1
        else
            return 3
        end
    else
        return dir
    end
end

setDefaultTab("Romani")

macro(200, "Diferenciar Players", function()
  for _, spec in pairs(getSpectators(posz())) do
    if spec:isPlayer() then
      if spec == player then
        spec:setMarked("black")
      elseif spec:getEmblem() == 1 or spec:isPartyMember() or spec:getShield() >= 3 then
        spec:setMarked("green")
      else
        spec:setMarked("red")
      end
    end
  end
end)



local config = {
    npcName = "Blessed Tapion",
    distance = 2,
    phrases = { "hi", "bless", "yes" },
    idleDelay = 10000
}

----------------------------------------------
local script = {}

script.schedSay = function(phrases)
    local delayTime = storage.extras and storage.extras.talkDelay or 1000
    local talkDelay = 0
    for _, expr in ipairs(phrases) do
        schedule(talkDelay, function() NPC.say(expr) end)
        talkDelay = talkDelay + delayTime
    end
end

script.m_npcSay = macro(200, "NPC Say ["..config.npcName.."]", function()
    local npc = getCreatureByName(config.npcName)
    if npc then
        local nPos = npc:getPosition()
        local dist = getDistanceBetween(pos(), nPos)
        if dist <= config.distance then
            script.schedSay(config.phrases)
            delay(config.idleDelay)
        end
    end
end)



setDefaultTab("Romani")

local nomeNpcAlerta = "Gate Keaper"
local idAol = 6300
local outfitAlerta = 476

onTalk(function(name, level, mode, text, channelId, pos)
  if mode ~= 51 or name ~= nomeNpcAlerta then
    return
  end

  local ring = getFinger()
  if ring and ring:getId() == idAol then
    return
  end

  modules.game_textmessage.displayBroadcastMessage("VERIFIQUE AOL !!")

  local outfit = player:getOutfit()
  outfit.type = outfitAlerta
  player:setOutfit(outfit)
end)





setDefaultTab("Romani")

local teclaMysticDefense = "NumPad5"
local defensezerah = 0
local kawarimizerah = false
local lastBlink = 0
local blinkDelay = 5000

onTalk(function(name, level, mode, text, channelId, pos)
  text = text:lower()
  if mode ~= 44 then
    return
  end

  if name == player:getName() then
    if text == "blink" then
      kawarimizerah = false
      lastBlink = now
    end
    return
  end

  if text == "self destruction" or text == "..." or text == "explosion"
      or text == "trunks..." or text == "bulma..."
      or text == "i do this for you!" then
    for _, spec in pairs(getSpectators(posz())) do
      if spec:isPlayer() and spec:getName() == name then
        spec:setText("EXPLODINDOOOO")
        spec:setMarked("red")
        defensezerah = 1

        if now > lastBlink + blinkDelay then
          kawarimizerah = true
        end
        say("mystic defense")
      end
    end
  end
end)

macro(100, function()
  if kawarimizerah then
    say("Blink Defensive")
  end
end)

macro(300, "Mysticzerah", function()
  if defensezerah == 1 and not hasManaShield() then
    say("mystic defense")
  elseif defensezerah == 0 and hasManaShield() then
    say("mystic kai")
  end
end)

hotkey(teclaMysticDefense, function()
  defensezerah = 1 - defensezerah
end)

UI.Button("Reset Mystic", function()
  defensezerah = 0
end)






--NÃO PEGAR RED
local stopPvp;
local lastAlarm;

onTextMessage(function(mode, text)

    if text:lower():find('was not justified') then
        stopPvp = nil;
    end
end)

onTextMessage(function(mode, text)
    if (not text:match("atualmente tem %d+ frags no dia")) then return; end

    local numbersOnMessage = {};
    for _, token in ipairs(text:split(" ")) do
        local asNumber = tonumber(token);
        if (asNumber ~= nil) then
            table.insert(numbersOnMessage, asNumber);
        end
    end
    
    stopPvp = false;
    local maximumFrags = {6, 14, 30};
    for index, currentFrag in ipairs(numbersOnMessage) do
        local maximumFrag = maximumFrags[index];
        if (currentFrag >= maximumFrag) then
            stopPvp = true;
            break;
        end
    end
    
    say(tr("!pvp %s", stopPvp and "off" or "on"));
end)

macro(1000, function()
    
    if (stopPvp == nil) then
        say("!frags");
        return;
    end
    
    if (stopPvp == true and (lastAlarm or 0) < os.time()) then
		
        say("!pvp off");
		lastAlarm = os.time() + 180;
		playSound("/sounds/alarm.ogg");
    end

end)



setDefaultTab("Main")
local bugMapMobile = {}
local cursorWidget = g_ui.getRootWidget():recursiveGetChildById('pointer')

if cursorWidget then
  local initialPos = {
    x = cursorWidget:getPosition().x / cursorWidget:getWidth(),
    y = cursorWidget:getPosition().y / cursorWidget:getHeight()
  }

  local availableKeys = {
    ['Up'] = { 0, -6 },
    ['Down'] = { 0, 6 },
    ['Left'] = { -7, 0 },
    ['Right'] = { 7, 0 }
  }

  function bugMapMobile.logic()
    local pos = pos()
    local keypadPos = {
      x = cursorWidget:getPosition().x / cursorWidget:getWidth(),
      y = cursorWidget:getPosition().y / cursorWidget:getHeight()
    }
    local diffPos = {
      x = initialPos.x - keypadPos.x,
      y = initialPos.y - keypadPos.y
    }

    if (diffPos.y < 0.46 and diffPos.y > -0.46) then
      if (diffPos.x > 0) then
        pos.x = pos.x + availableKeys['Left'][1]
      elseif (diffPos.x < 0) then
        pos.x = pos.x + availableKeys['Right'][1]
      else
        return
      end
    elseif (diffPos.x < 0.46 and diffPos.x > -0.46) then
      if (diffPos.y > 0) then
        pos.y = pos.y + availableKeys['Up'][2]
      elseif (diffPos.y < 0) then
        pos.y = pos.y + availableKeys['Down'][2]
      else
        return
      end
    end

    local tile = g_map.getTile(pos)
    if (not tile) then
      return
    end

    g_game.use(tile:getTopUseThing())
  end

  bugMapMobile.macro = macro(1, "Bug Map", bugMapMobile.logic)
end





---------------------------------------------------------------
----------------------    PZ  ---------------------------------
xtela, ytela = 300, 200

local widget = setupUI([[
Panel
  height: 400
  width: 900
]], modules.game_interface.getMapPanel())


local TempoPK = 15 -- tempo em minutos

if type(storage.att) ~= 'table' or storage.id ~= player:getId() then
storage.TimeRemain = 0
storage.att = {}
storage.id = player:getId()
end

onTextMessage(function(mode, text)

o = text:lower()

if o:find('was not justified') then
storage.TimeRemain = now + (TempoPK * 60 * 1000)
end
if not o:find('due to your') and not o:lower():find('you deal') then return end
for _, x in ipairs(getSpectators(posz())) do
if x:isPlayer() and text:find(x:getName()) then
for v, u in pairs(storage.att) do

if x:getName() == u.nk then
table.remove(storage.att, v)
end

end

table.insert(storage.att, {nk = x:getName(), t = now + 60000, i = x:getId()})

end
end

end)

local function doFormatMin(v)

if v < 1000 then
return '00:00'
end

v = v/1000
local mins = 00
local seconds = 00

if v >= 60 then
mins = string.format("%02.f", math.floor(v / 60))
end

seconds = string.format("%02.f", math.abs(math.floor(math.mod(v, 60))))

return mins .. ":" .. seconds

end

local timepk = g_ui.loadUIFromString([[
Label
  color: white
  opacity: 0.85
  text-horizontal-auto-resize: true
]], widget)

macro(1, function()

for c, q in ipairs(storage.att) do
for _, x in ipairs(getSpectators(true)) do
if x:isPlayer() and q.nk == x:getName() then

if x:getHealthPercent() == 0 then
storage.TimeRemain = now + (TempoPK * 60 * 1000)
table.remove(storage.att, c)
end

end

if q.t < now or q.t - now > 60000 or (q.nk == x:getName() and q.i ~= x:getId()) then
table.remove(storage.att, c)
end

end
end

timepk:setPosition({y = ytela -150, x =  xtela -97})

if storage.TimeRemain < now then

timepk:setText('PZ: 00:00')
timepk:setColor('green')

else

timepk:setText('PZ: ' ..doFormatMin(math.abs(now - storage.TimeRemain))..'')
timepk:setColor('red')

end

end)


---------------------------------------------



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

    tyrBot.comboDelay = now + 300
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












macro(1, 'virar target', function()
 if not g_game.isAttacking() then return end
 local tt = g_game.getAttackingCreature()
 local tx = tt:getPosition().x
 local ty = tt:getPosition().y
 local dir = player:getDirection()
 local tdx = math.abs(tx-pos().x)
 local tdy = math.abs(ty-pos().y)
 if (tdy >= 2 and tdx >= 2) or tdx > 7 or tdy > 7 then return end 
 if tdy >= tdx then
  if ty > pos().y then
   if dir ~= 2 then
    return turn(2)
   end
  else
   if dir ~= 0 then
    return turn(0)
   end
  end
 else
  if tx > pos().x then
   if dir ~= 1 then
    return turn(1)
   end
  else
   if dir ~= 3 then
    return turn(3)
   end
  end
 end
end)






setDefaultTab('Romani')
-- ATIVAR COMBO LEADER

combomaker = macro(100, 'Combo Leader Romani', function() end)

onTalk(function(name, level, mode, text, channelId, pos)

if combomaker.isOn() then

if getChannel('Last Standing') then

makertarget = tonumber(text:match('%d+'));
makertarget = getCreatureById(makertarget)

if makertarget and makertarget:getPosition().z == posz() and makertarget ~= g_game.getAttackingCreature() then
g_game.attack(makertarget)
end

end

end

end)





setDefaultTab("Tools")

local trocarSet = true
local teclaDesequipar = "Pause"
local setAtual = 1

-- IDs dos itens de cada set.
-- Use 0 em qualquer slot que não quiser equipar.
local sets = {
  { -- SET 1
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

-- Ícones dos sets
local dadosIcones = {
  {nome = "SET 1", id = 7924, x = 0.72},
  {nome = "SET 2", id = 7908, x = 0.79}
}

local icones = {}

local function atualizarCoresSets()
  for numero, icone in ipairs(icones) do
    if icone and icone.text then
      icone.text:setColor(setAtual == numero and "green" or "red")
    end
  end
end

for numero, dados in ipairs(dadosIcones) do
  icones[numero] = addIcon("RomanizordSet" .. numero, {
    item = {id = dados.id, count = 1},
    text = dados.nome,
    x = dados.x,
    y = 0.35,
    switchable = false
  }, function()
    if trocarSet then
      setAtual = numero
      atualizarCoresSets()
    end
  end)
end

local function moverParaSlot(idItem, getter, slot, quantidade, idComparar)
  if not idItem or idItem == 0 then return end

  local equipado = getter()
  local idEsperado = idComparar or idItem

  if equipado and equipado:getId() == idEsperado then
    return
  end

  local item = findItem(idItem)
  if item then
    g_game.move(item, {x = 65535, y = slot, z = 0}, quantidade or 1)
  end
end

local function desequiparTudo()
  local ammo = getAmmo()
  local left = getLeft()
  local right = getRight()

  local itens = {
    {getNeck(), 1},
    {ammo, ammo and ammo:getCount() or 1},
    {getFinger(), 1},
    {left, left and left:getCount() or 1},
    {right, right and right:getCount() or 1},
    {getHead(), 1},
    {getBody(), 1},
    {getLeg(), 1},
    {getFeet(), 1}
  }

  for _, dados in ipairs(itens) do
    if dados[1] then
      g_game.move(dados[1], {x = 65535, y = SlotBack, z = 0}, dados[2])
    end
  end
end

local otherWeapon

local function equiparSet(config)
  moverParaSlot(config[1], getNeck, SlotNeck)
  moverParaSlot(config[3], getRight, SlotRight)
  moverParaSlot(config[4], getHead, SlotHead)
  moverParaSlot(config[5], getBody, SlotBody)
  moverParaSlot(config[6], getLeg, SlotLeg)
  moverParaSlot(config[7], getFeet, SlotFeet)
  moverParaSlot(config[8], getAmmo, SlotAmmo)
  moverParaSlot(config[10], getFinger, SlotFinger, 1, config[9])

  -- A macro OTHER WEAPON controla a mao esquerda quando estiver ligada.
  if not otherWeapon or otherWeapon.isOff() then
    moverParaSlot(config[2], getLeft, SlotLeft)
  end
end

macro(100, "Romanizord Sets", function()

  -- PAUSE: DESEQUIPAR TUDO
  if trocarSet and modules.corelib.g_keyboard.isKeyPressed(teclaDesequipar) then
    setAtual = 0

  -- VOLTA PARA O SET 1 AO SE MOVIMENTAR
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

  -- PARALYZE: EQUIPA AUTOMATICAMENTE O SET 2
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
    g_game.move(arma, {x = 65535, y = SlotLeft, z = 0}, 1)
  end
end)













