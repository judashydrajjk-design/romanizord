if _G.ROMANI_AUTO_LOADER_RUNNING then return end
_G.ROMANI_AUTO_LOADER_RUNNING = true

local REPO_OWNER = 'judashydrajjk-design'
local REPO_NAME  = 'romanizord'
local BRANCH     = 'main'
local API_URL    = string.format('https://api.github.com/repos/%s/%s/contents?ref=%s', REPO_OWNER, REPO_NAME, BRANCH)
local RAW_BASE   = string.format('https://raw.githubusercontent.com/%s/%s/refs/heads/%s/', REPO_OWNER, REPO_NAME, BRANCH)

local function logMsg(msg)
  print('[RomaniLoader] ' .. tostring(msg))
end

local function runLuaCode(name, code)
  if not code or code == '' then
    logMsg('Vazio: ' .. name)
    return
  end
  local chunk, loadErr = loadstring(code, '@' .. name)
  if not chunk then
    logMsg('Erro de sintaxe em ' .. name .. ': ' .. tostring(loadErr))
    return
  end
  local ok, runErr = pcall(chunk)
  if not ok then
    logMsg('Erro ao executar ' .. name .. ': ' .. tostring(runErr))
  end
end

local function loadFallback()
  local fallbackFiles = { 'Painel_romani.lua' }
  for _, fileName in ipairs(fallbackFiles) do
    modules.corelib.HTTP.get(RAW_BASE .. fileName, function(script)
      runLuaCode(fileName, script)
    end)
  end
end

local function extractLuaUrls(jsonText)
  local urls = {}
  -- Extracao simples para evitar depender de JSON decoder ausente no client
  for block in jsonText:gmatch('%b{}') do
    local name = block:match('"name"%s*:%s*"([^"]+)"')
    local dl   = block:match('"download_url"%s*:%s*"([^"]+)"')
    if name and dl and name:match('%.lua$') and name:lower() ~= 'main.lua' then
      table.insert(urls, { name = name, url = dl })
    end
  end
  return urls
end

modules.corelib.HTTP.get(API_URL, function(body)
  if not body or body == '' or body:find('"message"%s*:') then
    logMsg('API indisponivel ou limite atingido; usando fallback.')
    loadFallback()
    return
  end

  local files = extractLuaUrls(body)
  if #files == 0 then
    logMsg('Nenhum .lua extra encontrado; usando fallback.')
    loadFallback()
    return
  end

  for _, item in ipairs(files) do
    modules.corelib.HTTP.get(item.url, function(script)
      logMsg('Carregando ' .. item.name)
      runLuaCode(item.name, script)
    end)
  end
end)
