
-- CONFIGURAÇÃO DE STACK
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

local tecla_estacar_ultimo_com_dist = 'F2' -- escolher tecla
local tecla_estacar_ultimo_sem_dist = 'Ctrl' -- escolher tecla
local tecla_estacar_ultimo_cima = {'W', 'Up'} -- escolher teclas
local tecla_estacar_ultimo_baixo = {'S', 'Down'} -- escolher teclas
local tecla_estacar_ultimo_esquerda = {'A', 'Left'} -- escolher teclas
local tecla_estacar_ultimo_direita = {'D', 'Right'} -- escolher teclas

local xtela_stack = xtela or 300
local ytela_stack = ytela or 200

local widget_stack = widget or setupUI([[
Panel
  height: 400
  width: 900
]], modules.game_interface.getMapPanel())

-- STACK AUTOMATICO QUANDO ALGUÉM PEGAR RED SKULL NA TELA
macro(10, function()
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
    stack1_name = stack1_name:lower()
    if (name == player:getName() and text == stack1_name) then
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
    stack1_name = stack1_name:lower()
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
    stack2_name = stack2_name:lower()
    if (name == player:getName() and text == stack2_name) then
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
    stack2_name = stack2_name:lower()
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
    stack3_name = stack3_name:lower()
    if (name == player:getName() and text == stack3_name) then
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
    stack3_name = stack3_name:lower()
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

-- PAUZAO QUE ESTACA NO ULTIMO PLAYER OU MONSTER DA TELA (COM DISTANCIA)
macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 8
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_cima[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[1])
    or tecla_estacar_ultimo_cima[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[2])
    or tecla_estacar_ultimo_cima[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[3]) then
        if tecla_estacar_ultimo_com_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_com_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().y - player:getPosition().y) < 0 then
                    if mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1 then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromx < b.distfromx end)
            table.sort(mids, function(a, b) return a.distfromy > b.distfromy end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_baixo[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[1])
    or tecla_estacar_ultimo_baixo[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[2])
    or tecla_estacar_ultimo_baixo[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[3]) then
        if tecla_estacar_ultimo_com_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_com_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().y - player:getPosition().y) > 0 then
                    if mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1 then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromx < b.distfromx end)
            table.sort(mids, function(a, b) return a.distfromy > b.distfromy end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_esquerda[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[1])
    or tecla_estacar_ultimo_esquerda[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[2])
    or tecla_estacar_ultimo_esquerda[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[3]) then
        if tecla_estacar_ultimo_com_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_com_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().x - player:getPosition().x) < 0 then
                    if mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1 then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromy < b.distfromy end)
            table.sort(mids, function(a, b) return a.distfromx > b.distfromx end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_direita[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[1])
    or tecla_estacar_ultimo_direita[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[2])
    or tecla_estacar_ultimo_direita[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[3]) then
        if tecla_estacar_ultimo_com_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_com_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().x - player:getPosition().x) > 0 then
                    if mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1 then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromy < b.distfromy end)
            table.sort(mids, function(a, b) return a.distfromx > b.distfromx end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

-- PAUZAO QUE ESTACA NO ULTIMO PLAYER OU MONSTER DA TELA (SEM DISTANCIA / CANSHOOT)
macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_cima[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[1])
    or tecla_estacar_ultimo_cima[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[2])
    or tecla_estacar_ultimo_cima[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_cima[3]) then
        if tecla_estacar_ultimo_sem_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_sem_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().y - player:getPosition().y) < 0 then
                    if (mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1) and mid:canShoot() then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromx < b.distfromx end)
            table.sort(mids, function(a, b) return a.distfromy > b.distfromy end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_baixo[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[1])
    or tecla_estacar_ultimo_baixo[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[2])
    or tecla_estacar_ultimo_baixo[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_baixo[3]) then
        if tecla_estacar_ultimo_sem_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_sem_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().y - player:getPosition().y) > 0 then
                    if (mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1) and mid:canShoot() then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromx < b.distfromx end)
            table.sort(mids, function(a, b) return a.distfromy > b.distfromy end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_esquerda[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[1])
    or tecla_estacar_ultimo_esquerda[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[2])
    or tecla_estacar_ultimo_esquerda[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_esquerda[3]) then
        if tecla_estacar_ultimo_sem_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_sem_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().x - player:getPosition().x) < 0 then
                    if (mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1) and mid:canShoot() then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromy < b.distfromy end)
            table.sort(mids, function(a, b) return a.distfromx > b.distfromx end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)

macro(5, function()
    local targetingid = 0
    local stack_name = ''
    local stack_range = 20
    if stack1_name == '' then return end

    if tecla_estacar_ultimo_direita[1] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[1])
    or tecla_estacar_ultimo_direita[2] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[2])
    or tecla_estacar_ultimo_direita[3] ~= nil and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_direita[3]) then
        if tecla_estacar_ultimo_sem_dist ~= '' and modules.corelib.g_keyboard.areKeysPressed(tecla_estacar_ultimo_sem_dist) then
            if stack1_name ~= '' and stacktime1 <= 0 and player:getMagicLevel() >= stack1_ml then
                stack_name = stack1_name
                stack_range = stack1_range
            elseif stack2_name ~= '' and stacktime2 <= 0 and player:getMagicLevel() >= stack2_ml then
                stack_name = stack2_name
                stack_range = stack2_range
            elseif stack3_name ~= '' and stacktime3 <= 0 and player:getMagicLevel() >= stack3_ml then
                stack_name = stack3_name
                stack_range = stack3_range
            end
            if stack_name == '' then return end
            if g_game.isAttacking() then targetingid = g_game.getAttackingCreature():getId() end
            mids = {}
            for _, mid in ipairs(getSpectators(posz())) do
                if (mid:getPosition().x - player:getPosition().x) > 0 then
                    if (mid:isMonster() or mid:isPlayer() and mid:getSkull() >= 1) and mid:canShoot() then
                        distx = math.abs(mid:getPosition().x - player:getPosition().x)
                        disty = math.abs(mid:getPosition().y - player:getPosition().y)
                        if stack_range >= distanceFromPlayer(mid:getPosition()) and disty <= 6 then
                            table.insert(mids, {id = mid:getId(), distfromx = distx, distfromy = disty})
                        end
                    end
                end
            end
            table.sort(mids, function(a, b) return a.distfromy < b.distfromy end)
            table.sort(mids, function(a, b) return a.distfromx > b.distfromx end)
            if #mids >= 1 and (not g_game.isAttacking() or mids[1].id ~= targetingid) then
                g_game.attack(getCreatureById(mids[1].id))
            end
            if stack_name ~= '' and g_game.isAttacking() then say(stack_name) end
        end
    end
end)
