local isStacking = false;
local stackMonster = nil;
local current_vocation;
local lastStackSay = 0;

local g_mouse = modules.corelib.g_mouse;
local g_keyboard = modules.corelib.g_keyboard;

local stackSpells = {
    {
        name = "Shunkanido",
        distance = 8
    },
    {
        name = "Teleport",
        distance = 4
    }
};

local availableKeys = {
    ['Up'] = { 0, -6 },
    ['Down'] = { 0, 6 },
    ['Left'] = { -7, 0 },
    ['Right'] = { 7, 0 }
};

local directions = {
    ["Up"] = "n",
    ["Down"] = "s",
    ["Left"] = "w",
    ["Right"] = "e"
};

local dirMap = {
    [0] = "n",
    [1] = "e",
    [2] = "s",
    [3] = "w"
};

local stackData = {
    ["n"] = function(playerPos, creaturePos) return playerPos.y > creaturePos.y; end,
    ["s"] = function(playerPos, creaturePos) return playerPos.y < creaturePos.y; end,
    ["w"] = function(playerPos, creaturePos) return playerPos.x > creaturePos.x; end,
    ["e"] = function(playerPos, creaturePos) return playerPos.x < creaturePos.x; end
};

local sortData = {
    ["n"] = function(a, b) return a.position.y < b.position.y; end,
    ["s"] = function(a, b) return a.position.y > b.position.y; end,
    ["w"] = function(a, b) return a.position.x < b.position.x; end,
    ["e"] = function(a, b) return a.position.x > b.position.x; end
};

local doFilter = function(data, dir)
    local i = 1;
    local canStack = stackData[dir];
    local playerPos = player:getPosition();
    while true do
        local currentValue = data[i];
        if (currentValue == nil) then
            break;
        end

        if (not canStack(playerPos, currentValue.position)) then
            table.remove(data, i);
            i = 0;
        end
        i = i + 1;
    end
end

local function setStacking(value)
    isStacking = value;
    if (keepTarget ~= nil) then
        keepTarget.isStacking = value;
    end

    if (value == true and tyrBot) then
        tyrBot.Delay = now + 500;
    end

    if (value == false and stackMonster ~= nil and stackMonster == g_game.getAttackingCreature()) then
        stackMonster = nil;
        g_game.cancelAttack();
    end
end

local function getStackDir()
    if (not player or not player.getDirection) then
        return nil;
    end
    return dirMap[player:getDirection()];
end

local function collectMonsters(playerPos, filterDir)
    local list = {};
    local canStack = filterDir and stackData[filterDir] or nil;
    local spectators = getSpectators(playerPos.z);

    for _, creature in ipairs(spectators) do
        if (creature:isMonster() or creature:getEmblem() == 1) then
            local creaturePos = creature:getPosition();
            if (creaturePos ~= nil and getDistanceBetween(playerPos, creaturePos) >= 1) then
                if (not canStack or canStack(playerPos, creaturePos)) then
                    table.insert(list, {
                        creature = creature,
                        position = creaturePos
                    });
                end
            end
        end
    end

    return list;
end

function StackToMonster(target)
    if (not target) then
        return false;
    end

    local playerPos = player and player:getPosition() or pos();
    if (not playerPos) then
        return false;
    end

    local targetPos = target:getPosition();
    if (not targetPos) then
        return false;
    end

    setStacking(true);
    stackMonster = target;

    if (g_game.getAttackingCreature() ~= target) then
        g_game.attack(target);
    end

    if (now - lastStackSay >= 700) then
        local distance = getDistanceBetween(playerPos, targetPos);
        local spellToUse = stackSpells[#stackSpells] and stackSpells[#stackSpells].name or "Teleport";

        for _, spell in ipairs(stackSpells) do
            if (distance >= (spell.distance or 8)) then
                spellToUse = spell.name;
                break;
            end
        end

        if (distance > 7) then
            say("Shunkanido");
        else
            say(spellToUse);
        end
        lastStackSay = now;
    end

    return true;
end

function Stack()
    local playerPos = player:getPosition();
    if (not playerPos) then
        return false;
    end

    local dir = getStackDir();
    local creatures = collectMonsters(playerPos, dir);

    -- Fallback para o monstro mais próximo se não houver alvo na direção atual
    if (#creatures == 0) then
        creatures = collectMonsters(playerPos, nil);
    end

    if (dir and sortData[dir] and #creatures > 0 and stackData[dir](playerPos, creatures[1].position)) then
        table.sort(creatures, sortData[dir]);
    else
        table.sort(creatures, function(a, b)
            return getDistanceBetween(playerPos, a.position) < getDistanceBetween(playerPos, b.position);
        end);
    end

    local closestMonster = creatures[1];
    if (closestMonster == nil) then
        return false;
    end

    return StackToMonster(closestMonster.creature);
end

-- Macro principal / Mobile F2 unificado (sem duplicidade nem erro de StackToMonster)
macro(50, "Stack Mobile", function()
    if (g_keyboard.isKeyPressed("F2")) then
        if (Stack()) then
            return;
        end
    end
    setStacking(false);
end)

-- Atualiza vocação do player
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
        current_vocation = vocation
    end
end)

-- Adiciona spells extras por vocação
macro(100, function(self)
    if not current_vocation then return end
    if current_vocation == "Paikuhan" then
        table.insert(stackSpells, 1, { name = "Blazing Zephyr", cooldown = 2, distance = 8, mlevel = 140, level = 400 })
    elseif current_vocation == "Hitto" then
        table.insert(stackSpells, 1, { name = "Time Skip Vital Point Attack", cooldown = 7, distance = 8, mlevel = 100, level = 200 })
    end
    self:setOff()
end)