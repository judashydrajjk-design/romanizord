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

