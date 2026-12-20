-- CONFIGURAÇÃO DE STACK
local tecla_ativar_stack = 'F2' -- mesma lógica do segundo script (segurar para ativar)

local stack1_name = 'Shunkanido' -- se não quiser nada deixa apenas as aspas
local stack1_ml = 140 -- escolher a ml necessaria
local stack1_range = 8 -- escolher o maximo de sqms que a stack alcança
local stack1_exausted = 10 -- escolher tempo do exausted (em segundos)
local stacktime1 = 0 -- nao mudar aqui

local stack2_name = 'teleport' -- se não quiser nada deixa apenas as aspas
local stack2_ml = 150 -- escolher a ml necessaria
local stack2_range = 4 -- escolher o maximo de sqms que a stack alcança
local stack2_exausted = 4 -- escolher tempo do exausted (em segundos)
local stacktime2 = 0 -- nao mudar aqui

local stack3_name = '' -- se não quiser nada deixa apenas as aspas
local stack3_ml = 140 -- escolher a ml necessaria
local stack3_range = 4 -- escolher o maximo de sqms que a stack alcança
local stack3_exausted = 10 -- escolher tempo do exausted (em segundos)
local stacktime3 = 0 -- nao mudar aqui

local tecla_estacar_ultimo_com_dist = 'Shift' -- escolher tecla
local tecla_estacar_ultimo_sem_dist = 'Ctrl' -- escolher tecla
local tecla_estacar_ultimo_cima = {'W', 'Numpad8'} -- escolher teclas
local tecla_estacar_ultimo_baixo = {'S', 'Numpad2'} -- escolher teclas
local tecla_estacar_ultimo_esquerda = {'A', 'Numpad4'} -- escolher teclas
local tecla_estacar_ultimo_direita = {'D', 'Numpad6'} -- escolher teclas

local xtela_stack = xtela or 300
local ytela_stack = ytela or 200

local widget_stack = widget or setupUI([[
Panel
  height: 400
  width: 900
]], modules.game_interface.getMapPanel())

local g_keyboard = modules.corelib.g_keyboard
local stackAtivo = false
local current_vocation = nil
local vocacaoAplicada = nil

-- Spells extras por vocação (sem duplicar)
local stackSpellsPorVocacao = {
  ["Paikuhan"] = {name = "Blazing Zephyr", cooldown = 2, mlevel = 140, level = 400, range = 8},
  ["Hitto"] = {name = "Time Skip Vital Point Attack", cooldown = 7, mlevel = 100, level = 200, range = 8}
}

-- Atualiza vocação do player via "You see yourself."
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

-- Aplica a spell da vocação uma vez por vocação detectada (sem duplicar)
macro(100, function()
  if not current_vocation or vocacaoAplicada == current_vocation then return end
  local extra = stackSpellsPorVocacao[current_vocation]
  if extra then
    -- Promove a magia da vocação para stack1 mantendo a anterior em stack2/3 se não for igual
    if stack1_name:lower() ~= extra.name:lower() then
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
  end
  vocacaoAplicada = current_vocation
end)

local function setStackAtivo(value)
    stackAtivo = value
    if (keepTarget ~= nil) then
        keepTarget.isStacking = value
    end
    if (value == true and tyrBot) then
        tyrBot.Delay = now + 500
    end
end

-- ATIVAÇÃO IGUAL AO SEGUNDO SCRIPT (MACRO 1 + TECLA)
macro(1, function()
    if tecla_ativar_stack ~= '' and g_keyboard.isKeyPressed(tecla_ativar_stack) then
        setStackAtivo(true)
        return
    end
    setStackAtivo(false)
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

-- TIME STACK1
onTalk(function(name, level, mode, text, channelId, pos)
    if stack1_name == '' then return end
    text = text:lower()
    local s1 = stack1_name:lower()
    if (name == player:getName() and text == s1) then
        stacktime1 = stack1_exausted
    end
end)

macro(1000, function()
    if stacktime1 >= 1 then
        stacktime1 = stacktime1 - 1
    end
end)

local show_stack1 = g_ui.loadUIFromString([[
Label
  color: white
  opacity: 1
  text-horizontal-auto-resize: true 
]], widget_stack)

macro(200, function()
    if stack1_name ~= '' then
        if stack2_name == '' then
            show_stack1:setPosition({y = ytela_stack+35, x = xtela_stack+255})
        else
            show_stack1:setPosition({y = ytela_stack+35, x = xtela_stack+215})
        end
        if stack3_name ~= '' then
            show_stack1:setPosition({y = ytela_stack+35, x = xtela_stack+450})
        end
        show_stack1:setColor('red')
        if stacktime1 >= 60 then
            show_stack1:setText('STACK1: '..string.format("%02.f", math.floor(stacktime1 / 60))..':'..string.format("%02.f", math.abs(math.floor(math.mod(stacktime1, 60))))..'')
        else
            show_stack1:setText('STACK1: '..stacktime1..'')
        end
    else
        show_stack1:setPosition({y = ytela_stack+35, x = xtela_stack+255})
        show_stack1:setText()
    end
end)

-- TIME STACK2
onTalk(function(name, level, mode, text, channelId, pos)
    if stack2_name == '' then return end
    text = text:lower()
    local s2 = stack2_name:lower()
    if (name == player:getName() and text == s2) then
        stacktime2 = stack2_exausted
    end
end)

macro(1000, function()
    if stacktime2 >= 1 then
        stacktime2 = stacktime2 - 1
    end
end)

local show_stack2 = g_ui.loadUIFromString([[
Label
  color: white
  opacity: 1
  text-horizontal-auto-resize: true 
]], widget_stack)

macro(200, function()
    if stack2_name ~= '' then
        show_stack2:setPosition({y = ytela_stack+35, x = xtela_stack+295})
        if stack3_name ~= '' then
            show_stack2:setPosition({y = ytela_stack+35, x = xtela_stack+530})
        end
        show_stack2:setColor('#ff0096')
        if stacktime2 >= 60 then
            show_stack2:setText('STACK2: '..string.format("%02.f", math.floor(stacktime2 / 60))..':'..string.format("%02.f", math.abs(math.floor(math.mod(stacktime2, 60))))..'')
        else
            show_stack2:setText('STACK2: '..stacktime2..'')
        end
    else
        show_stack2:setPosition({y = ytela_stack+35, x = xtela_stack+255})
        show_stack2:setText()
    end
end)

-- TIME STACK3
onTalk(function(name, level, mode, text, channelId, pos)
    if stack3_name == '' then return end
    text = text:lower()
    local s3 = stack3_name:lower()
    if (name == player:getName() and text == s3) then
        stacktime3 = stack3_exausted
    end
end)

macro(1000, function()
    if stacktime3 >= 1 then
        stacktime3 = stacktime3 - 1
    end
end)

local show_stack3 = g_ui.loadUIFromString([[
Label
  color: white
  opacity: 1
  text-horizontal-auto-resize: true 
]], widget_stack)

macro(200, function()
    if stack3_name ~= '' then
        show_stack3:setPosition({y = ytela_stack+35, x = xtela_stack+599})
        show_stack3:setColor('#8a00ff')
        if stacktime3 >= 60 then
            show_stack3:setText('STACK3: '..string.format("%02.f", math.floor(stacktime3 / 60))..':'..string.format("%02.f", math.abs(math.floor(math.mod(stacktime3, 60))))..'')
        else
            show_stack3:setText('STACK3: '..stacktime3..'')
        end
    else
        show_stack3:setPosition({y = ytela_stack+35, x = xtela_stack+255})
        show_stack3:setText()
    end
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

local function keysPressed(list)
    return (list[1] ~= nil and g_keyboard.areKeysPressed(list[1]))
        or (list[2] ~= nil and g_keyboard.areKeysPressed(list[2]))
        or (list[3] ~= nil and g_keyboard.areKeysPressed(list[3]))
end

local function executarStackDirecional(dir, usarCanShoot, defaultRange)
    if not stackAtivo or stack1_name == '' then return end

    local targetingid = 0
    local stack_name, stack_range = escolherStack()
    stack_range = stack_range or defaultRange
    if stack_name == '' then return end

    if g_game.isAttacking() then
        targetingid = g_game.getAttackingCreature():getId()
    end

    local mids = {}
    local pPos = player:getPosition()

    for _, mid in ipairs(getSpectators(posz())) do
        local mPos = mid:getPosition()
        local validoDirecao =
            (dir == 'up' and (mPos.y - pPos.y) < 0) or
            (dir == 'down' and (mPos.y - pPos.y) > 0) or
            (dir == 'left' and (mPos.x - pPos.x) < 0) or
            (dir == 'right' and (mPos.x - pPos.x) > 0)

        if validoDirecao then
            local validoAlvo = mid:isMonster() or (mid:isPlayer() and mid:getSkull() >= 1)
            if validoAlvo and (not usarCanShoot or mid:canShoot()) then
                local distx = math.abs(mPos.x - pPos.x)
                local disty = math.abs(mPos.y - pPos.y)
                if stack_range >= distanceFromPlayer(mPos) and disty <= 6 then
                    table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                end
            end
        end
    end

    if dir == 'up' or dir == 'down' then
        table.sort(mids, function(a, b) return a.distfromx < b.distfromx end)
        table.sort(mids, function(a, b) return a.distfromy > b.distfromy end)
    else
        table.sort(mids, function(a, b) return a.distfromy < b.distfromy end)
        table.sort(mids, function(a, b) return a.distfromx > b.distfromx end)
    end

    if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
        g_game.attack(getCreatureById(mids[1].id))
    end

    if stack_name ~= '' and g_game.isAttacking() then
        say(stack_name)
    end
end

-- COM DISTÂNCIA
macro(5, function()
    if not stackAtivo or tecla_estacar_ultimo_com_dist == '' or not g_keyboard.areKeysPressed(tecla_estacar_ultimo_com_dist) then return end
    if keysPressed(tecla_estacar_ultimo_cima) then executarStackDirecional('up', false, 8)
    elseif keysPressed(tecla_estacar_ultimo_baixo) then executarStackDirecional('down', false, 20)
    elseif keysPressed(tecla_estacar_ultimo_esquerda) then executarStackDirecional('left', false, 20)
    elseif keysPressed(tecla_estacar_ultimo_direita) then executarStackDirecional('right', false, 20) end
end)

-- SEM DISTÂNCIA (CANSHOOT)
macro(5, function()
    if not stackAtivo or tecla_estacar_ultimo_sem_dist == '' or not g_keyboard.areKeysPressed(tecla_estacar_ultimo_sem_dist) then return end
    if keysPressed(tecla_estacar_ultimo_cima) then executarStackDirecional('up', true, 20)
    elseif keysPressed(tecla_estacar_ultimo_baixo) then executarStackDirecional('down', true, 20)
    elseif keysPressed(tecla_estacar_ultimo_esquerda) then executarStackDirecional('left', true, 20)
    elseif keysPressed(tecla_estacar_ultimo_direita) then executarStackDirecional('right', true, 20) end
end)
