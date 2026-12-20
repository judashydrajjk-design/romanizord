
setDefaultTab("Tools")

----------------------------------------------------------------------------------------------------
UI.Label("--- Kamui ---")
----------------------------------------------------------------------------------------------------

local kamuiMinX = 740
local kamuiMinY = 1770

local kamuiMaxX = 975
local kamuiMaxY = 1865

----------------------------------------------------------------------------------------------------

local tpsKamui = {
    ----- TESTE
    -- YAMA
    {x=316, y=34, z=6, tag='TEMPLO'},


    ----- 1° PARTE
    -- SAÍDA
    {x=848, y=1810, z=10, tag='SAIDA'},

    -- INICIO
    {x=880, y=1802, z=10, tag='MIOLO'},

    {x=829, y=1811, z=10, tag='ALAVANCAS'},

    -- MIOLO
    {x=870, y=1795, z=10, tag='LABIRINTO'},

    {x=870, y=1794, z=10, tag='INICIO'},

    -- ALAVANCAS
    {x=885, y=1813, z=10, tag='CRUZ'},

    -- LABIRINTO
    {x=756, y=1784, z=10, tag='CRUZ'},

    ---

    ----- 2° PARTE
    -- CRUZ NORTE
    {x=827, y=1798, z=9, tag='SUL'},
    {x=828, y=1798, z=9, tag='NORTE'},

    -- CRUZ SUL
    {x=827, y=1831, z=9, tag='SUL'},
    {x=828, y=1831, z=9, tag='NORTE'},

    -- CRUZ ESQUERDA
    {x=806, y=1813, z=9, tag='DIREITA'},
    {x=806, y=1814, z=9, tag='ESQUERDA'},

    -- CRUZ DIREITA
    {x=848, y=1813, z=9, tag='DIREITA'},
    {x=848, y=1814, z=9, tag='ESQUERDA'},

    -- NORTE
    {x=754, y=1782, z=9, tag='INICIO'},

    -- SUL
    {x=843, y=1844, z=9, tag='CRUZ'},
    {x=843, y=1845, z=9, tag='INICIO'},
    {x=843, y=1846, z=9, tag='CRUZ'},
    
    -- ESQUERDA
    {x=769, y=1799, z=9, tag='CRUZ'},
    {x=769, y=1800, z=9, tag='INICIO'},
    
    -- ESQUERDA
    {x=883, y=1798, z=9, tag='INICIO'},
    {x=884, y=1798, z=9, tag='CRUZ'},
}

local idTp = 1949

local macroRenomearTpsKamui = macro(10000, '[KAMUI] Renomear TPS',function()
end)

onAddThing(function(tile, thing)
    local posThing = tile:getPosition()
    local px, py, pz = posThing.x, posThing.y, posThing.z


    if macroRenomearTpsKamui:isOff() then return end;

    if thing:getId() ~= idTp then return end;

    if px > kamuiMaxX or px < kamuiMinX then return end;
    if py > kamuiMaxY or py < kamuiMinY then return end;

    for _, tp in pairs(tpsKamui) do
        if (tp.x == px and tp.y == py and tp.z == pz) then
            -- info("achei um: "..px.." "..py) -- debugging
            tile:setText(tp.tag)
            -- thing:setMarked('#00FF00') -- debugging
        end
    end


end)
----------------------------------------------------------------------------------------------------

local macroSubstituirOutfitKamui = macro(10000, '[KAMUI] Substituir OUTFIT', function()
    
end)

onCreatureAppear(function(creature)

    if macroSubstituirOutfitKamui:isOff() then return end;

    local nameCreatureAttack = 'God Guard Attack'
    if creature:getName() == nameCreatureAttack then
        local creatureOutfit = creature:getOutfit()
        -- info("type:"..creatureOutfit.type)
        creatureOutfit.type = 128
        creature:setOutfit(creatureOutfit)
    end
end)

----------------------------------------------------------------------------------------------------

local macroSubstituirParedeKamui = macro(10000, '[KAMUI] Substituir PAREDE', function()

end)
-- Substituir KAMUI
local idWallVer = 1356
local idWallHor = 1357
local idWallCorner = 1360
local idWallPilar = 1358
local idStair = 1958

local idSubstituirWallVer = 1345
local idSubstituirWallHor = 1346
local idSubstituirWallCorner = 1351
local idSubstituirStair = 5258

local idSubstituirWallPilar = 1843

onAddThing(function(tile, thing)
	if macroSubstituirParedeKamui:isOff() then return end;

    local posThing = tile:getPosition()
    local px, py, pz = posThing.x, posThing.y, posThing.z

    if px > kamuiMaxX or px < kamuiMinX then return end;
    if py > kamuiMaxY or py < kamuiMinY then return end;

	if thing:getId() == idWallHor then
		thing:setId(idSubstituirWallHor)
	end

	if thing:getId() == idWallVer then
		thing:setId(idSubstituirWallVer)
	end

	if thing:getId() == idWallCorner then
		thing:setId(idSubstituirWallCorner)
	end
	
	if thing:getId() == idWallPilar then
		thing:setId(idSubstituirWallPilar)
	end

	if thing:getId() == idStair then
		thing:setId(idSubstituirStair)
	end
end)

----------------------------------------------------------------------------------------------------
local macroSubstituirPisoKamui = macro(10000, '[KAMUI] Substituir PISO', function()

end)
-- Substituir KAMUI
local idPiso = 280
local idPisoSubstituir = 429

onAddThing(function(tile, thing)
	if macroSubstituirPisoKamui:isOff() then return end;

    local posThing = tile:getPosition()
    local px, py, pz = posThing.x, posThing.y, posThing.z

    if px > kamuiMaxX or px < kamuiMinX then return end;
    if py > kamuiMaxY or py < kamuiMinY then return end;

	if thing:getId() == idPiso then
		thing:setId(idPisoSubstituir)
	end

end)

----------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------
setDefaultTab("Main")


local Stack = {};
 
Stack.northPattern = [[
    11111
    11111
    11111
    11111
    11111
    11111
    11111
    11111
    00000
    00000
    00000
    00000
    00000
    00000
    00000
    00000
    00000
]];
 
Stack.southPattern = [[
    00000
    00000
    00000
    00000
    00000
    00000
    00000
    00000
    00000
    11111
    11111
    11111
    11111
    11111
    11111
    11111
    11111
]];
 
Stack.westPattern = [[
    1111111110000000000
    1111111110000000000
    1111111110000000000
    1111111110000000000
    1111111110000000000
]];
 
Stack.eastPattern = [[
    0000000000111111111
    0000000000111111111
    0000000000111111111
    0000000000111111111
    0000000000111111111
]];
 
local spell = "Teleport";
local maxDistance = 6;
 
 
Stack.icon = addIcon("Stack",  {item=10607, text="Stack"}, macro(1, "Stack", function() 
    local furthestMonster = nil;
    local pattern = nil;
    if (modules.corelib.g_keyboard.areKeysPressed("F2+UP")) then
        pattern = Stack.northPattern;
    elseif (modules.corelib.g_keyboard.areKeysPressed("F2+DOWN")) then
        pattern = Stack.southPattern;
    elseif (modules.corelib.g_keyboard.areKeysPressed("F2+LEFT")) then
        pattern = Stack.westPattern;
    elseif (modules.corelib.g_keyboard.areKeysPressed("F2+RIGHT")) then
        pattern = Stack.eastPattern;
    end
 
    if (not pattern) then return; end
 
    local playerPos = pos();
    for _, creature in pairs(getSpectators(playerPos, pattern)) do
        if (not creature:isNpc()) then
            local monsterDistance = getDistanceBetween(playerPos, creature:getPosition())
            if (monsterDistance <= maxDistance and
                (
                    furthestMonster == nil or
                    monsterDistance > getDistanceBetween(playerPos, furthestMonster:getPosition())
                )
            ) then
                furthestMonster = creature;
            end
        end
    end
 
    if (not furthestMonster) then return; end
 
    g_game.stop();
    g_game.attack(furthestMonster);
 
    say(spell);
 
    schedule(600, function()
        g_game.cancelAttack();
    end);
end));

UI.Label("--- ------- ---")
UI.Separator()
