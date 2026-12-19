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

carregar("Tools.lua")
carregar("Travel.lua")

setDefaultTab("tools")
-- =========================================================
-- [MACRO] AUTO REGENERATION
-- =========================================================
do
    local lastRegeneration
    macro(1, function()
        if player:getLevel() < 10 then return end
        if hppercent() < 100 or lastRegeneration == nil then
            local headers = {"Majin", "Namekian", "Big", ""}
            for _, header in ipairs(headers) do
                local spell = header .. " Regeneration"
                say(spell)
                if lastRegeneration == spell:trim():lower() then return end
            end
        end
    end)

    onTalk(function(name, level, mode, text)
        if name ~= player:getName() or mode ~= 44 then return end
        local talked_msg = text:trim():lower()
        if talked_msg:find("regeneration") then
            lastRegeneration = talked_msg
        end
    end)
end



os = os or modules.os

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

SetDefaultTab ('Romani')

local sharedSpells = {
["Sayan Power"] = {"Oozaru Power"},
["Tetsu no kawa"] = {"Kinzoku no Kawa"},
["Power Impact"] = {"Power Impact Reverse"},
["Power Impact Reverse"] = {"Power Impact"},
["Ultimate Power"] = {"Destruction Power"},
["Oozaru Transf"] = {"Oozaru Transformation"}
};

local msgStart = "You are exhausted in ";
local config = tyrBot.storage.especiaisConfig.spells;

local doSetEntry = function(name, value)
local entry = tyrBot.getSpellData(name);
if (not entry) then return; end
if (entry.cooldownTime ~= value) then
entry.cooldownTime = value;
end
end

local setCooldown = function(spellName, cooldown)
local sharedCooldowns = sharedSpells[spellName];
local time = os.time() + cooldown;
if (sharedCooldowns ~= nil) then
for _, spell in ipairs(sharedCooldowns) do
doSetEntry(spell, time);
end
end
doSetEntry(spellName, time);
end

onTextMessage(function(mode, text)
local _, startIndex = text:find(msgStart);
if (not startIndex) then return; end
local split = text:sub(startIndex):split("for:");
local spellName = split[1]:trim();
local cooldown = tonumber(text:match("%d+"));
if (not cooldown) then return; end

setCooldown(spellName, cooldown);

end)

macro(100, function()
local data = {};
local time = os.time();
for type, values in pairs(config) do
for _, entry in ipairs(values) do
local cooldownTime = entry.cooldownTime;
if ((cooldownTime or 0) >= time) then
local formattedName = entry.spellName:ucwords();
if (sharedSpells[formattedName]) then
data[formattedName] = cooldownTime;
end
end
end
end

for name, cooldown in pairs(data) do  
	local sharedCooldowns = sharedSpells[name];  
	for _, spell in ipairs(sharedCooldowns) do  
		doSetEntry(spell, cooldown);  
	end  
end  
  
data = nil;

end);

local name = name();
if (type(storage.cooldownTable) ~= "table") then
storage.cooldownTable = {};
end
if (storage.cooldownTable[name] == nil) then
storage.cooldownTable[name] = {};
end
cooldownTable = storage.cooldownTable[name];

setCooldownTime = function(var_name, value)
cooldownTable[var_name] = (os.time() + tonumber(value));
end

isOnCooldown = function(var_name)
local value = (cooldownTable[var_name] or 0);
return os.time() < value;
end;

local bolAction = "hi";
local blessAction = "hi";

hasProtections = function()
if (storage.bless == player:getId()) then
local ringItem = getFinger();
if (ringItem and ringItem:getId() == 6300) then
return true;
end
end
end

local talk = function(msg)
if (msg == "hi") then
g_game.talkChannel(2, 0, msg); -- whisper
delay(1000);
return;
end
NPC.say(msg);
end

blessMacro = macro(1, function(self)
if (storage.bless == player:getId()) then
return self.setOff();
end
if (checkBless == nil) then
NPC.say("!bless");
return delay(300);
end

local playerPos = player:getPosition();  
for _, spec in ipairs(getSpectators(playerPos.z)) do  
	if (spec:isNpc() and spec:getName() == "Blessed Tapion") then  
		local specPos = spec:getPosition();  
		if (specPos ~= nil) then  
			local distance = getDistanceBetween(specPos, playerPos);  
			if (distance <= 1) then  
				sayBless = true;  
			elseif (distance >= 7) then  
				player:autoWalk(specPos);  
				delay(500);  
			end  
			g_game.use(spec:getTile():getTopUseThing());  
			break;  
		end  
	end  
end  
if (sayBless == true) then  
	talk(blessAction);  
end

end)

bolMacro = macro(1, function(self)
if (blessMacro.isOn()) then
return;
end
if (getFinger()) then
modules.game_console.removeTab("NPCs");
NPC.closeTrade();
return self.setOff();
end

local playerPos = player:getPosition();  
for _, spec in ipairs(getSpectators(playerPos.z)) do  
	if (spec:isNpc() and spec:getName() == "Yama Helper") then  
		local specPos = spec:getPosition();  
		if (specPos ~= nil) then  
			local distance = getDistanceBetween(specPos, playerPos);  
			if (distance <= 1) then  
				sayBol = true;  
			elseif (distance >= 7) then  
				player:autoWalk(specPos);  
				delay(500);  
			end  
			g_game.use(spec:getTile():getTopUseThing());  
			break;  
		end  
	end  
end  
  
if (not sayBol) then  
	return;  
end  
if (bolAction ~= true) then  
	talk(bolAction);  
	return;  
end  
NPC.buy(6299, 1)  
delay(500);

end)

onTalk(function(name, level, mode, text, channelId, pos)
if (blessMacro.isOff() and bolMacro.isOff()) then
return;
end
if (mode ~= 51) then
return;
end
if (name ~= "Blessed Tapion" and name ~= "Yama Helper") then
if (bolAction == "hi" or blessAction == "hi") then
for i = 1, 5 do
schedule(i * 200, function()
talk("bye");
end)
end
end
return
end
if (text:find("Estou aqui para oferecer")) then
blessAction = "yes"
elseif text:find("{protegido} !") then
blessMacro.setOff();
storage.bless = player:getId();
modules.game_console.removeTab("NPCs");
talkPrivate(player:getName(), "Bless comprado!");
elseif text:find("Estou ajudando o Yama aqui no mund") then
bolAction = "trade"
elseif text:find("Don't you like it?") then
bolAction = true
end
end)

onTextMessage(function(mode, text)
if (text == "Not protected!") then
checkBless = true;
elseif (text == "Protected!") then
blessMacro.setOff();
storage.bless = player:getId();
end
end)

onTextMessage(function(mode, text)
if (text:find("pode se transformar!")) then
outfitTransform = player:getOutfit().type;
elseif (text:find("precisa estar no level")) then
levelTransform = tonumber(text:match("%d+"));
end
end)

transformMacro = macro(1, function()
if (levelTransform and level() < levelTransform) then
return;
end
if (player:getOutfit().type == outfitTransform) then
return;
end

say("!transformar");

end);

setDefaultTab("Romani")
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
-- [MACRO] ATTACK-TARGET (ABA OTHERS)
-- =========================================================
do
    local function doAttack(target)
        if not target or not g_game.getLocalPlayer() then return end
        if not g_game.canPerformGameAction() or target:getId() == g_game.getLocalPlayer():getId() then return end
        if g_game.getFollowingCreature() and g_game.getFollowingCreature():getId() == target:getId() then
            g_game.cancelFollow()
        end
        if g_game.getAttackingCreature() and g_game.getAttackingCreature():getId() == target:getId() then
            g_game.cancelAttack()
            local message = OutputMessage.create()
            message:addU8(0xBE)
            message:addU32(target:getId())
            g_game.getProtocolGame():send(message)
        else
            g_game.attack(target)
            local message = OutputMessage.create()
            message:addU8(0xF4)
            message:addU32(target:getId())
            g_game.getProtocolGame():send(message)
        end
    end

    local AtkTarget = {
        targetId = nil,
        MESSAGE_NOT_SHOOTING_SKILLS = {
            'you can only use it on creatures.',
            'pode usar isso em criaturas.',
        },
        lastCast = 0,
        lastRecast = 0,
    }

    macro(1, function()
        local target = g_game.getAttackingCreature()
        if target and (not AtkTarget.targetId or target:getId() ~= AtkTarget.targetId) then
            AtkTarget.targetId = target:getId()
        end
    end)

    setDefaultTab('Romani')
    macro(200, 'Attack-Target', function()
        if isInPz() or not AtkTarget.targetId or g_game.isAttacking() or AtkTarget.lastCast >= now then return end
        for _, creature in pairs(getSpectators()) do
            if creature:isPlayer() and creature:getId() == AtkTarget.targetId then
                doAttack(creature)
                AtkTarget.lastCast = now + 20
            end
        end
    end)

    onKeyDown(function(key)
        if key == 'Escape' then
            local target = g_game.getAttackingCreature()
            if not target or target:getId() == AtkTarget.targetId then
                g_game.cancelAttackAndFollow()
                AtkTarget.targetId = nil
            end
        end
    end)

    onTextMessage(function(mode, text)
        text = text:lower()
        if AtkTarget.lastRecast >= now then return end
        for _, message in ipairs(AtkTarget.MESSAGE_NOT_SHOOTING_SKILLS) do
            if text:find(message) and g_game.isAttacking() and AtkTarget.targetId then
                g_game.cancelAttack()
                AtkTarget.lastRecast = now + 20
            end
        end
    end)
end


-- =========================================================
-- [MACRO] AUTO JOIN PARTY
-- =========================================================
do
    macro(100, function()
        for _, spec in ipairs(getSpectators()) do
            if spec:getShield() == 1 then
                g_game.partyJoin(spec:getId())
                return
            end
        end
    end)

    macro(100, function()
        local s = player:getShield()
        if s == 3 or s == 5 or s == 7 or s == 9 then return end
        for _, pla in ipairs(getSpectators(posz())) do
            if pla:isPlayer() and pla:getEmblem() == 1 and pla:isPartyLeader() then
                g_game.partyJoin(pla:getId())
            end
        end
    end)
end


-- =========================================================
-- [MACRO] AUTO CURA (ITEM 3587)
-- =========================================================
do
    macro(50, function()
        if not modules.corelib.g_keyboard.areKeysPressed('F1') and hppercent() <= 68 then
            usewith(3587, player)
            delay(100)
        end
    end)
    macro(50, function()
        if not modules.corelib.g_keyboard.areKeysPressed('F1') and hasManaShield() and player:getMana() <= 20 then
            usewith(3587, player)
            delay(100)
        end
    end)
end


-- =========================================================
-- [MACRO] PEDRA REVIVER (ID 3062)
-- =========================================================
do
    local healthId = 3062
    local healthPercent = 30
    macro(200, "Pedra Reviver", function()
        if hppercent() <= healthPercent then
            usewith(healthId, player)
        end
    end)
end

-- =========================================================
-- [MACRO] ENEMY (ÍCONE)
-- =========================================================
do
    local EnemyIcon = addIcon("Enemy", { item = 7657, text = "Enemy" }, macro(1, function()
        local attcked = g_game.getAttackingCreature()
        local analiseHP1 = 100
        local analiseCID1 = nil
        for _, pla in ipairs(getSpectators(posz())) do
            if not attcked or attcked:isMonster() or (attcked:isPlayer() and pla:getHealthPercent() <= attcked:getHealthPercent() * 0.6) then
                if pla:isPlayer() and pla:getEmblem() ~= 1 and pla:getShield() <= 2 and pla:getHealthPercent() <= analiseHP1 then
                    analiseHP1 = pla:getHealthPercent()
                    analiseCID1 = getCreatureById(pla:getId())
                end
            end
        end
        if analiseCID1 ~= nil then
            g_game.attack(analiseCID1)
        end
    end))
    EnemyIcon:breakAnchors()
    EnemyIcon:move(150, 260)
end

-- =========================================================
-- [MACRO] ENEMY ALL (FOCO POR PRIORIDADE)
-- =========================================================
SetDefaultTab ('Romani')
do
	setDefaultTab('main')
    local focos = {
        {'Rubinho Barrichello'},
        {'DanielAuregliett'},
        {'IgorKarkaroff', 'JaoTIpoPIRANHA'},
        {'HAFIKI', 'GLEISSAOTANKDEGUERRA', ' HASHIRAMAcarniceiro'}
    }
    macro(100, "Enemy All", function()
        local attcked = g_game.getAttackingCreature()
        local spectators = getSpectators(posz())
        for _, lista in ipairs(focos) do
            for _, pla in ipairs(spectators) do
                if not attcked or attcked:isMonster() or (attcked:isPlayer() and pla:getHealthPercent() <= attcked:getHealthPercent() * 0.6) then
                    if pla:isPlayer() and pla:getEmblem() ~= 1 and pla:getShield() <= 2 and table.find(lista, pla:getName()) then
                        g_game.attack(pla)
                        return
                    end
                end
            end
        end
        local analiseHP2 = 100
        local analiseCID2 = nil
        for _, pla in ipairs(spectators) do
            if not attcked or attcked:isMonster() or (attcked:isPlayer() and pla:getHealthPercent() <= attcked:getHealthPercent() * 0.6) then
                if pla:isPlayer() and pla:getEmblem() ~= 1 and pla:getShield() <= 2 and pla:getHealthPercent() <= analiseHP2 then
                    analiseHP2 = pla:getHealthPercent()
                    analiseCID2 = getCreatureById(pla:getId())
                end
            end
        end
        if analiseCID2 ~= nil then
            g_game.attack(analiseCID2)
        end
    end)
end

-- =========================================================
-- [MACRO] YELLOW SKULL% / WHITE SKULL PK% / WHITE SKULL ALL
-- =========================================================
SetDefaultTab ('Romani')
do
	setDefaultTab('main')
    macro(200, "Yellow Skull%", function()
        for _, pla in ipairs(getSpectators(posz())) do
            local attacked = g_game.getAttackingCreature()
            if not attacked or attacked:isMonster() or (attacked:isPlayer() and pla:getHealthPercent() < attacked:getHealthPercent() * 0.6) then
                if pla:isPlayer() and pla ~= player and pla:getHealthPercent() < 90 and pla:getEmblem() ~= 1 and pla:getSkull() == 1 and pla:getShield() <= 2 then
                    g_game.attack(pla)
                end
            end
        end
        delay(100)
    end)

    macro(200, "White Skull PK%", function()
        for _, pla in ipairs(getSpectators(posz())) do
            local attacked = g_game.getAttackingCreature()
            if not attacked or attacked:isMonster() or (attacked:isPlayer() and pla:getHealthPercent() < attacked:getHealthPercent() * 0.6) then
                if pla:isPlayer() and pla ~= player and pla:getHealthPercent() < 85 and pla:getEmblem() ~= 1 and pla:getSkull() == 3 and pla:getShield() <= 2 then
                    g_game.attack(pla)
                end
            end
        end
        delay(100)
    end)

    macro(200, "White Skull All", function()
        for _, pla in ipairs(getSpectators(posz())) do
            local attacked = g_game.getAttackingCreature()
            if not attacked or attacked:isMonster() or (attacked:isPlayer() and pla:getHealthPercent() < attacked:getHealthPercent() * 0.6) then
                if pla:isPlayer() and pla ~= player and pla:getEmblem() ~= 1 and pla:getSkull() == 3 and pla:getShield() <= 2 then
                    g_game.attack(pla)
                end
            end
        end
        delay(100)
    end)
end



if (storage.senzuCooldown == nil or storage.senzuCooldown - 2750 > now) then
	storage.senzuCooldown = 0;
end



macro(1, function()
	local time = storage.senzuCooldown;
	if (time >= now) then
		local new_time = now + 100;
		if ((potExhaust or 0) < new_time) then
			potExhaust = new_time;
		end
	end

end)

local senzuMessages = {"I feel much better!!!", "I feel better!!!", "Christmas Time!!!"};
onTalk(function(name, level, mode, text)
	-- if (mode ~= 44) then return; end
	if (name ~= player:getName()) then return; end
	
	if (table.find(senzuMessages, text, true)) then
		storage.senzuCooldown = now + 2500;
	end
	
end)




