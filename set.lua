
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
