-- CONFIGURAÇÃO DE STACK (MOBILE - BOTÃO ID 3387)
local id_botao_stack = 3387
local tecla_ativar_stack = 'F2' -- opcional, se o mapeador mandar tecla
local usar_icone_mobile = true

local stack1_name = 'Shunkanido'
local stack1_ml = 140
local stack1_range = 8
local stack1_exausted = 10
local stacktime1 = 0

local stack2_name = 'teleport'
local stack2_ml = 150
local stack2_range = 4
local stack2_exausted = 4
local stacktime2 = 0

local stack3_name = ''
local stack3_ml = 140
local stack3_range = 4
local stack3_exausted = 10
local stacktime3 = 0

local xtela_stack = xtela or 300
local ytela_stack = ytela or 200

local widget_stack = widget or setupUI([[
Panel
  height: 400
  width: 900
]], modules.game_interface.getMapPanel())

local g_keyboard = modules.corelib.g_keyboard
local stackAtivo = false
local ultimoMovimentoAnalogico = 0
local current_vocation = nil
local vocacaoAplicada = nil

onPlayerPositionChange(function(newPos, oldPos)
  if newPos.z == oldPos.z and (newPos.x ~= oldPos.x or newPos.y ~= oldPos.y) then
    ultimoMovimentoAnalogico = now + 1200
  end
end)

local stackSpellsPorVocacao = {
  ["Paikuhan"] = {name = "Blazing Zephyr", cooldown = 2, mlevel = 140, level = 400, range = 8},
  ["Hitto"] = {name = "Time Skip Vital Point Attack", cooldown = 7, mlevel = 100, level = 200, range = 8}
}

onTextMessage(function(mode, text)
  if text:starts("You see yourself.") then
    text = text:split(" ")
    local vocation = {}
    local start_found = false
    for index = 1, table.size(text) do
      local word = text[index]
      if start_found then
        if word == "and" then break end
        table.insert(vocation, word)
        if word:find("%.") then
          vocation[#vocation] = word:sub(1, -2)
          break
        end
      elseif word == "are" then
        start_found = true
      end
    end
    vocation = table.concat(vocation, " ")
    if vocation ~= "" then
      current_vocation = vocation
    end
  end
end)

macro(100, function()
  if not current_vocation or vocacaoAplicada == current_vocation then return end
  local extra = stackSpellsPorVocacao[current_vocation]
  if extra and stack1_name:lower() ~= extra.name:lower() then
    if stack2_name == '' and stack1_name ~= '' then
      stack2_name = stack1_name
      stack2_ml = stack1_ml
      stack2_range = stack1_range
      stack2_exausted = stack1_exausted
    end
    stack1_name = extra.name
    stack1_ml = extra.mlevel or stack1_ml
    stack1_range = extra.range or stack1_range
    stack1_exausted = extra.cooldown or stack1_exausted
    stacktime1 = 0
  end
  vocacaoAplicada = current_vocation
end)

local stackToggleMacro = macro(50, "STACK MOBILE", function()
end)
stackToggleMacro.setOff()

local botaoStackItem = nil

local function atualizarVisualBotaoStack()
  local ativo = stackToggleMacro.isOn()
  if Icon_STACK_3387 and Icon_STACK_3387.text then
    Icon_STACK_3387.text:setColor(ativo and 'green' or 'red')
  end
  if botaoStackItem then
    botaoStackItem:setBorderColor(ativo and '#00FF00' or '#FF0000')
  end
end

toggleStackMobile = function(state)
  if state == nil then
    stackToggleMacro.setOn(not stackToggleMacro.isOn())
  else
    stackToggleMacro.setOn(state)
  end
  atualizarVisualBotaoStack()
end

if usar_icone_mobile then
  local ok = pcall(function()
    Icon_STACK_3387 = addIcon("IconStack3387", {
      item = {id = id_botao_stack, count = 1},
      text = "STACK",
      x = 0.86,
      y = 0.42,
      switchable = true
    }, function(icon, isOn)
      stackToggleMacro.setOn(isOn)
      atualizarVisualBotaoStack()
    end)
  end)

  -- Fallback caso o addIcon do APK não aceite item ou falhe
  if not ok or not Icon_STACK_3387 then
    local mapPanel = modules.game_interface.getMapPanel()
    botaoStackItem = g_ui.loadUIFromString([[
UIItem
  id: botaoStack3387
  size: 36 36
  anchors.right: parent.right
  anchors.bottom: parent.bottom
  margin-right: 120
  margin-bottom: 180
  border-width: 2
  border-color: #FF0000
  background-color: #00000099
  virtual: true
]], mapPanel)

    if botaoStackItem then
      botaoStackItem:setItemId(id_botao_stack)
      botaoStackItem.onClick = function()
        toggleStackMobile()
      end
    end
  end
end

atualizarVisualBotaoStack()

if tecla_ativar_stack ~= '' then
  hotkey(tecla_ativar_stack, function()
    toggleStackMobile()
  end)
end

local function analogicoEmUso()
  if now <= ultimoMovimentoAnalogico then
    return true
  end
  for _, k in ipairs({'Up', 'Down', 'Left', 'Right', 'W', 'A', 'S', 'D', 'Numpad8', 'Numpad2', 'Numpad4', 'Numpad6'}) do
    if g_keyboard.isKeyPressed(k) then
      return true
    end
  end
  return false
end

macro(1, function()
  local gatilho = stackToggleMacro.isOn() or (tecla_ativar_stack ~= '' and g_keyboard.isKeyPressed(tecla_ativar_stack))
  stackAtivo = gatilho and analogicoEmUso()
  if keepTarget ~= nil then
    keepTarget.isStacking = stackAtivo
  end
  if stackAtivo and tyrBot then
    tyrBot.Delay = now + 500
  end
end)

-- STACK AUTOMATICO QUANDO ALGUÉM PEGAR RED SKULL NA TELA
macro(10, function()
  if not stackAtivo then return end
  if g_game.isAttacking() and g_game.getAttackingCreature():isPlayer() and g_game.getAttackingCreature():getEmblem() ~= 1 and g_game.getAttackingCreature():getShield() <= 2 and g_game.getAttackingCreature():getSkull() >= 4 then
    if stack1_name ~= '' then say(stack1_name) end
    if stack2_name ~= '' then say(stack2_name) end
    if stack3_name ~= '' then say(stack3_name) end
  end
  delay(100)
end)

-- TIMERS E HUD (STACK 1 / 2 / 3)
local function bindStackTimer(getName, getExausted, setTime, getTime)
  onTalk(function(name, level, mode, text, channelId, pos)
    local sName = getName()
    if sName == '' then return end
    if name == player:getName() and text:lower() == sName:lower() then
      setTime(getExausted())
    end
  end)
  macro(1000, function()
    if getTime() >= 1 then
      setTime(getTime() - 1)
    end
  end)
end

bindStackTimer(function() return stack1_name end, function() return stack1_exausted end, function(v) stacktime1 = v end, function() return stacktime1 end)
bindStackTimer(function() return stack2_name end, function() return stack2_exausted end, function(v) stacktime2 = v end, function() return stacktime2 end)
bindStackTimer(function() return stack3_name end, function() return stack3_exausted end, function(v) stacktime3 = v end, function() return stacktime3 end)

local show_stack1 = g_ui.loadUIFromString("Label\n  color: white\n  opacity: 1\n  text-horizontal-auto-resize: true", widget_stack)
local show_stack2 = g_ui.loadUIFromString("Label\n  color: white\n  opacity: 1\n  text-horizontal-auto-resize: true", widget_stack)
local show_stack3 = g_ui.loadUIFromString("Label\n  color: white\n  opacity: 1\n  text-horizontal-auto-resize: true", widget_stack)

macro(200, function()
  local function render(lbl, sName, t, color, xSingle, xPair, xTriple)
    if sName ~= '' then
      local x = xSingle
      if stack2_name ~= '' then x = xPair end
      if stack3_name ~= '' then x = xTriple end
      lbl:setPosition({y = ytela_stack + 35, x = xtela_stack + x})
      lbl:setColor(color)
      if t >= 60 then
        lbl:setText(string.format("%02.f:%02.f", math.floor(t / 60), math.abs(math.floor(math.mod(t, 60)))))
      else
        lbl:setText(tostring(t))
      end
    else
      lbl:setText()
    end
  end
  render(show_stack1, stack1_name, stacktime1, 'red', 255, 215, 450)
  render(show_stack2, stack2_name, stacktime2, '#ff0096', 295, 295, 530)
  render(show_stack3, stack3_name, stacktime3, '#8a00ff', 599, 599, 599)
end)

local function escolherStack()
  if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
    return stack1_name, stack1_range
  elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
    return stack2_name, stack2_range
  elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
    return stack3_name, stack3_range
  end
  return '', 8
end

macro(5, function()
  if not stackAtivo or stack1_name == '' then return end
  local pPos = player:getPosition()
  local dir = player:getDirection() -- 0=N, 1=E, 2=S, 3=W
  local stack_name, stack_range = escolherStack()
  if stack_name == '' then return end

  local mids = {}
  for _, mid in ipairs(getSpectators(posz())) do
    local mPos = mid:getPosition()
    local naDirecao =
      (dir == 0 and (mPos.y - pPos.y) < 0) or
      (dir == 1 and (mPos.x - pPos.x) > 0) or
      (dir == 2 and (mPos.y - pPos.y) > 0) or
      (dir == 3 and (mPos.x - pPos.x) < 0)

    if naDirecao and (mid:isMonster() or (mid:isPlayer() and mid:getSkull() >= 1)) then
      local distx = math.abs(mPos.x - pPos.x)
      local disty = math.abs(mPos.y - pPos.y)
      if stack_range >= distanceFromPlayer(mPos) and disty <= 6 then
        table.insert(mids, {id = mid:getId(), distx = distx, disty = disty})
      end
    end
  end

  if dir == 0 or dir == 2 then
    table.sort(mids, function(a, b)
      if a.disty ~= b.disty then return a.disty > b.disty end
      return a.distx < b.distx
    end)
  else
    table.sort(mids, function(a, b)
      if a.distx ~= b.distx then return a.distx > b.distx end
      return a.disty < b.disty
    end)
  end

  if #mids >= 1 then
    local target = getCreatureById(mids[1].id)
    if target and g_game.getAttackingCreature() ~= target then
      g_game.attack(target)
    end
    if g_game.isAttacking() then
      say(stack_name)
    end
  end
end)
