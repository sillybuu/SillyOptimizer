--[[
	Silly Optimizer  ·  v1.2
	Edição 1.2: superfícies quentes unificadas, transições de fundo suaves e atlas de ícones normalizado.
	FPS booster e utilitários para Roblox (Luau) — celular e PC

	Como usar
	  • Executor: loadstring(game:HttpGet("link raw do GitHub"))()
	  • Roblox Studio: LocalScript em StarterPlayer > StarterPlayerScripts.
	  • Botão flutuante: toque abre/fecha · arraste move · segure tira print limpa
	  • Engrenagem do botão: perfis, tamanho e opacidade do botão, presets visíveis.

	Abas
	  Home/Players · Desempenho · Visual · Áudio · Servidor · Proteção · Scripts · Configurações

	Tudo é local (só no seu aparelho) e pode ser desfeito. Recursos de executor
	(setfpscap, writefile, HttpGet, setclipboard, gethui) ficam marcados como
	indisponíveis quando não existem.
]]

local SillyAbort -- limpa esta execução se o carregamento falhar
local function SillyMain()

-- estado e peças da interface ficam em G (poupa variáveis locais: alguns executores têm limite baixo)
local G = {}
-- A troca de tema pode reiniciar a interface sem consultar URL externa. O snapshot
-- temporário preserva configurações e efeitos ativos durante a reconstrução.
local restartEnvelope = rawget(_G, "__SillyOptimizerRestartEnvelope")
if type(restartEnvelope) == "table" then
	G.RestartEnvelope = restartEnvelope
	G.RestartHydrate = true
	G.RestartUiState = type(restartEnvelope.ui) == "table" and restartEnvelope.ui or nil
	G.IsThemeRestart = true
	rawset(_G, "__SillyOptimizerRestartEnvelope", nil)
end
local requestThemeReload

local VERSION = "1.2"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local SoundService = game:GetService("SoundService")
local LocalizationService = game:GetService("LocalizationService")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.1)
	LocalPlayer = Players.LocalPlayer
end

-- reexecução: desliga a instância anterior (devolve tudo ao normal) antes de começar
do
	local prev = _G.__SillyOptimizer
	if type(prev) == "table" and type(prev.Destroy) == "function" then
		pcall(prev.Destroy)
	end
end

local Destroyed = false
local Connections = {}
local function track(conn)
	Connections[#Connections + 1] = conn
	return conn
end

--------------------------------------------------------------------------
-- AMBIENTE (funções de executor são opcionais)
--------------------------------------------------------------------------
local GENV = {}
pcall(function()
	if type(getgenv) == "function" then
		local g = getgenv()
		if type(g) == "table" then
			GENV = g
		end
	end
end)
local function asFn(f, name)
	if type(f) == "function" then
		return f
	end
	local g = name and rawget(GENV, name)
	return type(g) == "function" and g or nil
end

local Env = {
	setfpscap = asFn(setfpscap, "setfpscap"),
	getfpscap = asFn(getfpscap, "getfpscap"),
	writefile = asFn(writefile, "writefile"),
	readfile = asFn(readfile, "readfile"),
	isfile = asFn(isfile, "isfile"),
	gethui = asFn(gethui, "gethui"),
	delfile = asFn(delfile, "delfile"),
	makefolder = asFn(makefolder, "makefolder"),
	getcustomasset = asFn(getcustomasset, "getcustomasset") or asFn(getsynasset, "getsynasset"),
	setfflag = asFn(setfflag, "setfflag"),
	getfflag = asFn(getfflag, "getfflag"),
	sethiddenproperty = asFn(sethiddenproperty, "sethiddenproperty"),
	gethiddenproperty = asFn(gethiddenproperty, "gethiddenproperty"),
	setclipboard = asFn(setclipboard, "setclipboard") or asFn(toclipboard, "toclipboard"),
	studio = RunService:IsStudio(),
	touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
}
Env.canSave = Env.writefile ~= nil and Env.readfile ~= nil and Env.isfile ~= nil
-- celular: sem CanvasGroup (no mobile eles podem não aparecer quando a memória de vídeo aperta)
Env.lite = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
do
	local idf = asFn(identifyexecutor) or asFn(getexecutorname)
	if idf then
		local ok, name = pcall(idf)
		if ok and type(name) == "string" and name ~= "" then
			Env.executor = name
		end
	end
end

--------------------------------------------------------------------------
-- TEMA  (Clássico ameixa-grafite com gradientes quentes e acentos pastel)
--------------------------------------------------------------------------
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local C = {
	Bg = rgb(23, 17, 23),       -- ameixa grafite profundo, sem preto chapado
	Side = rgb(31, 23, 31),     -- lateral integrada ao fundo principal
	Surface = rgb(42, 31, 42),  -- cartões ameixa/grafite
	Surface2 = rgb(55, 41, 55), -- superfícies elevadas com calor e profundidade
	Stroke = rgb(82, 62, 81),   -- contorno violeta quente, discreto
	Text = rgb(249, 245, 248),
	Sub = rgb(205, 190, 201),
	Dim = rgb(160, 143, 157),
	Off = rgb(83, 66, 82),
	Ink = rgb(44, 29, 42),
	White = rgb(255, 255, 255),
	Black = rgb(0, 0, 0),

	Salmon = rgb(255, 157, 143),
	Peach = rgb(255, 190, 148),
	Gold = rgb(240, 198, 116),
	Pink = rgb(246, 190, 207),
	Apricot = rgb(246, 210, 182),
	Butter = rgb(250, 220, 146),
	Rose = rgb(246, 164, 192),
	Blush = rgb(255, 200, 214),
	Terra = rgb(236, 166, 136),
	Coral = rgb(255, 169, 153),

	Good = rgb(156, 226, 180),
	Warn = rgb(255, 150, 128),
}
local CLASSIC_PALETTE = table.clone(C)
-- Cores semânticas não pertencem à identidade decorativa do tema.
-- FPS, ping e estabilidade continuam legíveis em verde/amarelo/vermelho no tema Carvão.
local STATUS_COLORS = {
	Good = CLASSIC_PALETTE.Good,
	Mid = CLASSIC_PALETTE.Gold,
	Bad = CLASSIC_PALETTE.Warn,
}
local CSK, NSK = ColorSequenceKeypoint.new, NumberSequenceKeypoint.new
local EASE, DIR = Enum.EasingStyle, Enum.EasingDirection
G.BRAND = ColorSequence.new({ CSK(0, C.Gold), CSK(0.5, C.Salmon), CSK(1, C.Pink) })
G.PASTELS = { C.Salmon, C.Peach, C.Gold, C.Pink, C.Apricot }

local function pickFont(primary, fallback)
	local ok, f = pcall(function()
		return Enum.Font[primary]
	end)
	if ok and f then
		return f
	end
	return Enum.Font[fallback]
end

local F = {
	-- Família tipográfica usada antes da v7.8.
	Heavy = pickFont("BuilderSansExtraBold", "GothamBlack"),
	Bold = pickFont("BuilderSansBold", "GothamBold"),
	Semi = pickFont("BuilderSansMedium", "GothamMedium"),
	Reg = pickFont("BuilderSans", "Gotham"),
}

-- preferências (salvas em Configurações quando o executor permite)
local Prefs = {
	remember = false,
	openOnStart = true,
	reduceMotion = false,
	keybind = "RightShift",
	hudVisible = true,
	hudLayout = 1, -- 1 = lista, 2 = linha
	hudSize = 2, -- 1 pequeno, 2 médio, 3 grande
	lang = "pt", -- "pt" | "en"
	notify = true,
	fabSize = 2, -- 1 pequeno, 2 médio, 3 grande
	fabAlpha = 1, -- 1 = 100%, 2 = 80%, 3 = 60%, 4 = 40%
	shotMode = 1, -- 1 = normal, 2 = cinema
	shotHold = 3, -- índice em SHOT_HOLDS (5 s)
	shotHide = 2, -- índice em SHOT_HIDES (por quanto tempo tudo fica escondido)
	hiddenPresets = {},
	lastVersion = "",
	keyOk = "",
	theme = "classic", -- "classic", "charcoal", "glass" ou "rose"
}

-- leitura antecipada do arquivo salvo (idioma e preferências valem já na montagem)
G.SAVE_FILE = "SillyOptimizer.json"
G.UPDATE_URL = "https://raw.githubusercontent.com/sillybuu/SillyOptimizer/refs/heads/main/SillyOptimizer_v6.lua"
-- G.SaveData fica em G
if Env.canSave then
	local okF, exists = pcall(Env.isfile, G.SAVE_FILE)
	if okF and exists then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(Env.readfile(G.SAVE_FILE))
		end)
		if ok and type(data) == "table" then
			G.SaveData = data
		end
	end
end
if G.RestartEnvelope and type(G.RestartEnvelope.data) == "table" then
	-- O snapshot da sessão tem prioridade sobre o arquivo, mesmo sem writefile.
	G.SaveData = G.RestartEnvelope.data
end
if G.SaveData and type(G.SaveData.prefs) == "table" then
	for k, v in pairs(G.SaveData.prefs) do
		if Prefs[k] ~= nil and type(v) == type(Prefs[k]) then
			Prefs[k] = v
		end
	end
end
if G.SaveData and G.SaveData.remember == true then
	Prefs.remember = true -- compatível com o arquivo da v4
end

-- Paletas completas: a identidade selecionada é definida antes da construção da interface.
local CHARCOAL_PALETTE = {
	Bg = rgb(12, 13, 14), Side = rgb(16, 17, 19), Surface = rgb(23, 24, 26),
	Surface2 = rgb(31, 33, 36), Stroke = rgb(47, 49, 53), Text = rgb(240, 241, 243),
	Sub = rgb(177, 180, 185), Dim = rgb(126, 130, 136), Off = rgb(70, 73, 78), Ink = rgb(18, 19, 21),
	White = CLASSIC_PALETTE.White, Black = CLASSIC_PALETTE.Black,
	Salmon = rgb(190, 194, 199), Peach = rgb(178, 183, 189), Gold = rgb(198, 198, 190),
	Pink = rgb(193, 190, 196), Apricot = rgb(186, 189, 193), Butter = rgb(194, 192, 184),
	Rose = rgb(190, 187, 193), Blush = rgb(202, 198, 200), Terra = rgb(185, 181, 178),
	Coral = rgb(211, 190, 185), Good = rgb(127, 207, 160), Warn = rgb(224, 132, 121),
}
local LIQUID_PALETTE = {
	-- Vidro fumê preto: neutros quentes quase pretos, sem dominante azul ou roxa.
	Bg = rgb(5, 5, 6), Side = rgb(9, 9, 10), Surface = rgb(15, 15, 16),
	Surface2 = rgb(23, 23, 24), Stroke = rgb(72, 68, 62), Text = rgb(248, 246, 241),
	Sub = rgb(190, 185, 176), Dim = rgb(145, 139, 129), Off = rgb(67, 64, 59), Ink = rgb(16, 14, 12),
	White = CLASSIC_PALETTE.White, Black = CLASSIC_PALETTE.Black,
	-- Acentos concentrados em coral queimado e dourado fosco; estados semânticos preservados.
	Salmon = rgb(232, 139, 121), Peach = rgb(218, 163, 127), Gold = rgb(205, 164, 96),
	Pink = rgb(232, 139, 121), Apricot = rgb(218, 163, 127), Butter = rgb(205, 164, 96),
	Rose = rgb(224, 143, 143), Blush = rgb(222, 204, 190), Terra = rgb(184, 123, 98),
	Coral = rgb(239, 145, 126), Good = rgb(81, 213, 143), Warn = rgb(250, 128, 157),
}
local ROSE_PALETTE = {
	-- Identidade ameixa com rosa pastel e lavanda, menos saturada que a versão anterior.
	Bg = rgb(15, 11, 19), Side = rgb(23, 18, 29), Surface = rgb(31, 24, 39),
	Surface2 = rgb(43, 33, 53), Stroke = rgb(74, 57, 87), Text = rgb(248, 242, 251),
	Sub = rgb(198, 185, 210), Dim = rgb(151, 137, 164), Off = rgb(78, 66, 91), Ink = rgb(31, 18, 35),
	White = CLASSIC_PALETTE.White, Black = CLASSIC_PALETTE.Black,
	Salmon = rgb(226, 169, 190), Peach = rgb(211, 181, 222), Gold = rgb(219, 190, 218),
	Pink = rgb(235, 184, 214), Apricot = rgb(220, 186, 212), Butter = rgb(231, 208, 226),
	Rose = rgb(224, 169, 197), Blush = rgb(245, 211, 229), Terra = rgb(201, 160, 190),
	Coral = rgb(232, 174, 188), Good = rgb(81, 213, 143), Warn = rgb(250, 128, 157),
}
local THEME_PALETTES = { classic = CLASSIC_PALETTE, charcoal = CHARCOAL_PALETTE, glass = LIQUID_PALETTE, rose = ROSE_PALETTE }
if not THEME_PALETTES[Prefs.theme] then Prefs.theme = "classic" end
for key, value in pairs(THEME_PALETTES[Prefs.theme]) do C[key] = value end
if Prefs.theme == "classic" then
	G.BRAND = ColorSequence.new({ CSK(0, C.Gold), CSK(0.5, C.Salmon), CSK(1, C.Pink) })
	G.PASTELS = { C.Salmon, C.Peach, C.Gold, C.Pink, C.Apricot }
else
	G.BRAND = ColorSequence.new({ CSK(0, C.Peach), CSK(0.48, C.Pink), CSK(1, C.Rose) })
	G.PASTELS = { C.Pink, C.Rose, C.Peach, C.Blush, C.Apricot }
end

-- tradução: o texto em português é a chave; sem tradução, fica em português
local EN = { -- EN_DICT
	["Nova sub-aba Movement em EXPLOITS › Universal: WalkSpeed, Fly, Infinite Jump e NoClip"] = "New Movement sub-tab in EXPLOITS › Universal: WalkSpeed, Fly, Infinite Jump and NoClip",
	["Sub-abas do Universal reordenadas: Visual, Movement e Câmera"] = "Universal sub-tabs reordered: Look, Movement and Camera",
	["Novo controle deslizante preciso: arraste, ajuste fino puxando para longe da barra, botões - e + e campo numérico"] = "New precise slider: drag, fine-tune by pulling away from the bar, - and + buttons and a number field",
	["Novos ícones de movimento, voo, pulo e NoClip"] = "New movement, flight, jump and NoClip icons",
	["VELOCIDADE"] = "SPEED",
	["VOO"] = "FLIGHT",
	["OUTROS"] = "OTHER",
	["Quantia de boost"] = "Boost amount",
	["Corre mais rápido (o padrão do Roblox é 16)"] = "Run faster (Roblox default is 16)",
	["Voa pelo mapa · Espaço sobe, Ctrl desce"] = "Fly around the map · Space goes up, Ctrl goes down",
	["Pula de novo no ar, quantas vezes quiser"] = "Jump again in mid-air, as many times as you like",
	["Atravessa paredes e chão · use com Fly"] = "Walk through walls and floor · use with Fly",
	["Universal ganhou sub-abas próprias: Câmera e Visual"] = "Universal now has its own sub-tabs: Camera and Look",
	["Opções de câmera (FOV, câmera sem colisão e zoom) saíram da aba Visual e agora ficam em EXPLOITS › Universal › Câmera"] = "Camera options (FOV, no-collision camera and zoom) left the Look tab and now live in EXPLOITS › Universal › Camera",
	["Destaque de jogadores virou Wallhack (ESP) e agora fica em EXPLOITS › Universal › Visual"] = "Player highlight became Wallhack (ESP) and now lives in EXPLOITS › Universal › Look",
	["Aba Visual ficou só com o ambiente: horário, céu, shaders, fullbright e galeria"] = "The Look tab now only has the environment: time, sky, shaders, fullbright and gallery",
	["Novo ícone de câmera"] = "New camera icon",
	["Câmera"] = "Camera",
	["Destaque de jogadores agora aparece através das paredes e de longe"] = "Player highlight now shows through walls and from far away",
	["Aba EXPLOITS ganhou sub-abas horizontais: Universal e Murder"] = "EXPLOITS tab now has horizontal sub-tabs: Universal and Murder",
	["Murder em sub-aba própria, com ícone de faca e o script do Murder Mystery 2"] = "Murder now has its own sub-tab, with a knife icon and the Murder Mystery 2 script",
	["Nova sub-aba Universal: as opções entram nas próximas versões"] = "New Universal sub-tab: options arrive in upcoming versions",
	["Opções para qualquer jogo"] = "Options for any game",
	["Botão flutuante sempre dentro da tela e sem o X pequeno: o botão abre e fecha"] = "Floating button always on screen and no tiny X: the button opens and closes",
	["Arrastar a câmera por cima do HUD ou do botão não puxa mais eles junto"] = "Dragging the camera over the HUD or button no longer drags them along",
	["FFlags que não existem na sua versão do Roblox não aparecem mais"] = "FFlags that don't exist in your Roblox version no longer show up",
	["Servidor: reentrar, mais vazio e menor ping com mais compatibilidade e motivo do erro"] = "Server: rejoin, emptiest and lowest ping with better compatibility and error reasons",
	["Amigos online em qualquer experiência e convite direto para um amigo"] = "Friends online in any experience and direct invite to one friend",
	["Home nova com informações do seu aparelho e preset recomendado"] = "New Home with your device info and a recommended preset",
	["Seu celular, a conta e o que está ligado"] = "Your phone, your account and what's on",
	["Seu PC, a conta e o que está ligado"] = "Your PC, your account and what's on",
	["PLATAFORMA"] = "PLATFORM",
	["CONTROLE"] = "INPUT",
	["TELA"] = "SCREEN",
	["GRÁFICOS"] = "GRAPHICS",
	["Celular"] = "Phone",
	["Celular Android"] = "Android phone",
	["Tablet Android"] = "Android tablet",
	["Toque"] = "Touch",
	["Toque + teclado"] = "Touch + keyboard",
	["Teclado e mouse"] = "Keyboard & mouse",
	["Controle"] = "Controller",
	["deitado"] = "landscape",
	["em pé"] = "portrait",
	["Automático"] = "Automatic",
	["RECOMENDADO PARA O SEU CELULAR"] = "RECOMMENDED FOR YOUR PHONE",
	["RECOMENDADO PARA O SEU PC"] = "RECOMMENDED FOR YOUR PC",
	["O FPS está baixo para um celular."] = "FPS is low for a phone.",
	["O celular está aguentando bem."] = "Your phone is handling it well.",
	["Dá para ganhar FPS no seu PC."] = "You can gain FPS on your PC.",
	["Seu PC está sobrando."] = "Your PC has power to spare.",
	["Sugestão"] = "Suggestion",
	["já está ligado"] = "already on",
	["Convidar"] = "Invite",
	["Não consegui falar com o Roblox"] = "Couldn't reach Roblox",
	["O Roblox recusou a busca"] = "Roblox refused the search",
	["Nenhum outro servidor com vaga agora"] = "No other server with free slots right now",
	["A lista de servidores vem do próprio Roblox. O ping de cada servidor é uma estimativa. Ao trocar de servidor o painel abre sozinho de novo quando o executor permite."] = "The server list comes from Roblox itself. Each server's ping is an estimate. After switching servers the panel reopens by itself when the executor allows it.",
	["Esse ajuste não existe na sua versão do Roblox · removido da lista"] = "This tweak doesn't exist in your Roblox version · removed from the list",
	["Opções que seu executor não suporta ficam escondidas (sem lista cheia de Indisponível)"] = "Options your executor can't run are hidden (no list full of Unavailable)",
	["Quando algo falha, mostra o motivo real e gera um relatório em Configurações"] = "When something fails it shows the real reason and builds a report in Settings",
	["Procura as funções do executor também no getgenv"] = "Also looks for executor functions in getgenv",
	["opções escondidas: não funcionam no seu executor ou nesta versão do Roblox"] = "options hidden: they don't work on your executor or this Roblox version",
	["Indisponível neste executor/versão do Roblox"] = "Unavailable in this executor/Roblox version",
	["Esse ajuste não é compatível com esta versão e ficou desabilitado"] = "This setting is not compatible with this version and was disabled",
	["Ligar disponíveis"] = "Enable available",
	["Todas as opções disponíveis foram ligadas"] = "All available options were enabled",
	["Todas as opções disponíveis foram desligadas"] = "All available options were disabled",
	["Libera mais de 60 FPS"] = "Unlocks more than 60 FPS",
	["Não funcionou aqui"] = "Didn't work here",
	["Ajustes por FFlag"] = "FFlag tweaks",
	["Função setfflag (rede, FPS e avançados)"] = "setfflag function (network, FPS and advanced)",
	["Propriedades escondidas"] = "Hidden properties",
	["Função sethiddenproperty"] = "sethiddenproperty function",
	["Ícones desenhados"] = "Drawn icons",
	["Função getcustomasset"] = "getcustomasset function",
	["Relatório de erros"] = "Error report",
	["Copia o que não funcionou para você me mandar"] = "Copies what failed so you can send it",
	["Copiar"] = "Copy",
	["Relatório copiado"] = "Report copied",
	["Sem setclipboard · relatório no console (F9)"] = "No setclipboard · report in console (F9)",
	["Achar servidor com ping menor"] = "Find a lower-ping server",
	["Alerta de lag"] = "Lag alert",
	["Animações só de perto"] = "Animations only up close",
	["Ativo · vigiando o ping"] = "Active · watching ping",
	["Atualização disponível"] = "Update available",
	["Avisa quando a conexão começar a oscilar"] = "Warns when your connection starts to fluctuate",
	["Busca na lista do Roblox e entra no mais rápido"] = "Searches Roblox's list and joins the fastest one",
	["Cinema liga gráficos no máximo e shader enquanto está escondido"] = "Cinema maxes graphics and shader while hidden",
	["Conexão com lag agora"] = "Connection lagging right now",
	["Conexão estável"] = "Stable connection",
	["Céu limpo"] = "Clear sky",
	["Espaço"] = "Space",
	["Tropical"] = "Tropical",
	["Céus reais com várias opções e modo print que esconde tudo"] = "Real skyboxes with several options and a screenshot mode that hides everything",
	["Desbloqueio de FPS por FFlag e opções avançadas de executor"] = "FPS unlock via FFlag and advanced executor options",
	["Digite a key"] = "Enter the key",
	["Efeitos só de perto"] = "Effects only up close",
	["Enviando"] = "Sending",
	["Recebendo"] = "Receiving",
	["Esconder"] = "Hide",
	["Esconder agora"] = "Hide now",
	["Esconder jogadores distantes"] = "Hide distant players",
	["Esconder tudo por"] = "Hide everything for",
	["Fecha o menu e esconde tudo; depois volta sozinho"] = "Closes the menu and hides everything; comes back on its own",
	["Iluminação leve forçada"] = "Forced light lighting",
	["Troca a tecnologia de luz do jogo pela mais leve (Compatibility)"] = "Switches the game's lighting tech to the lightest (Compatibility)",
	["Indisponível: precisa de executor (sethiddenproperty)"] = "Unavailable: needs an executor (sethiddenproperty)",
	["Indisponível: precisa de executor (setfflag)"] = "Unavailable: needs an executor (setfflag)",
	["AVANÇADO · EXECUTOR"] = "ADVANCED · EXECUTOR",
	["FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS"] = "EXPERIMENTAL · FPS & GRAPHICS FFLAGS",
	["FFLAGS EXPERIMENTAIS · REDE"] = "EXPERIMENTAL · NETWORK FFLAGS",
	["ALIVIAR O APARELHO"] = "LIGHTEN THE DEVICE",
	["AO VIVO"] = "LIVE",
	["REDE"] = "NETWORK",
	["MODO PRINT"] = "SCREENSHOT MODE",
	["Key correta"] = "Correct key",
	["Key incorreta"] = "Wrong key",
	["Média neste jogo"] = "Average in this game",
	["Nenhum script diminui a distância até o servidor. Os ajustes de rede (FFlag) são experimentais: ajudam em conexões instáveis, mas o efeito varia por jogo e aparelho."] = "No script can shorten the distance to the server. Network tweaks (FFlag) are experimental: they help on unstable connections, but results vary by game and device.",
	["Nova aba Rede: ping ao vivo, gráfico, ajustes por FFlag e limites por distância"] = "New Network tab: live ping, graph, FFlag tweaks and distance limits",
	["Para liberar o Silly Optimizer"] = "To unlock Silly Optimizer",
	["Partículas, fogo e fumaça longe ficam desligados"] = "Distant particles, fire and smoke are turned off",
	["Personagens longe somem (só para você)"] = "Far characters disappear (only for you)",
	["Ping alto há 30 s · procurando servidor melhor"] = "High ping for 30 s · looking for a better server",
	["Ping, oscilação, ajustes de rede e o que aliviar no aparelho"] = "Ping, jitter, network tweaks and what to lighten on the device",
	["Preparando ícones"] = "Preparing icons",
	["Ícones carregados"] = "Icons loaded",
	["Presets Soft, Medium, High e Extreme (Extreme substitui o Potato)"] = "Soft, Medium, High and Extreme presets (Extreme replaces Potato)",
	["Print: esconder a interface para tirar pelo próprio celular"] = "Screenshot: hide the interface to take it with your own phone",
	["Procurar"] = "Search",
	["Quem está longe fica parado até chegar perto"] = "Far players stay still until they get close",
	["Rede"] = "Network",
	["Segure o botão flutuante sem mover: tudo some por alguns segundos e você tira a print pelo celular."] = "Hold the floating button without moving: everything vanishes for a few seconds so you can screenshot with your phone.",
	["Sistema de key e aviso de atualização"] = "Key system and update notice",
	["Tempo para você tirar a print"] = "Time to take your screenshot",
	["Tempo segurando até esconder tudo"] = "Hold time before hiding everything",
	["Trocar de servidor se o ping passar de"] = "Switch server if ping goes above",
	["Depois de 30 s com ping alto, entra num servidor melhor"] = "After 30 s of high ping, joins a better server",
	["efeitos desligados"] = "effects off",
	["jogador parado"] = "player frozen",
	["jogadores parados"] = "players frozen",
	["jogador escondido"] = "player hidden",
	["jogadores escondidos"] = "players hidden",
	["ajuste de rede"] = "network tweak",
	["ajustes de rede"] = "network tweaks",
	["execute o loadstring de novo"] = "run the loadstring again",
	["oscilação"] = "jitter",
	["Ícones desenhados e áreas de toque separadas (sem desligar sem querer)"] = "Hand-drawn icons and separated touch areas (no accidental toggles)",
	["Texturas em baixa resolução"] = "Low-res textures",
	["Força todas as texturas na qualidade mínima"] = "Forces every texture to minimum quality",
	["Menos detalhe de longe"] = "Less detail at distance",
	["Objetos distantes usam a versão mais simples"] = "Distant objects use the simplest version",
	["Sem grama (forçado)"] = "No grass (forced)",
	["Desliga a grama até em jogos que travam essa opção"] = "Turns grass off even in games that lock it",
	["Sem sombras (forçado)"] = "No shadows (forced)",
	["Zera a intensidade de todas as sombras"] = "Sets every shadow's intensity to zero",
	["Congelar luz de voxel"] = "Freeze voxel lighting",
	["Para de recalcular a iluminação do mapa"] = "Stops recalculating the map's lighting",
	["Sem pós-processamento (forçado)"] = "No post-processing (forced)",
	["Desliga bloom, blur e cor no motor"] = "Turns off bloom, blur and color in the engine",
	["Atualizar menos as luzes"] = "Update lights less",
	["Luzes locais atualizam bem menos vezes"] = "Local lights update far less often",
	["Sem antisserrilhado"] = "No anti-aliasing",
	["Bordas um pouco serrilhadas, mais FPS"] = "Slightly jagged edges, more FPS",
	["Otimizar rede"] = "Optimize network",
	["Liga as otimizações de rede internas do Roblox (experimental)"] = "Turns on Roblox's internal network optimizations (experimental)",
	["Pacotes menores"] = "Smaller packets",
	["Pode reduzir travadas em Wi-Fi ou 4G instável (experimental)"] = "May reduce stutter on unstable Wi-Fi or 4G (experimental)",
	["Reenvio rápido de pacotes"] = "Fast packet resend",
	["Recupera mais rápido quando um pacote se perde (experimental)"] = "Recovers faster when a packet is lost (experimental)",
	["Ping medido mais vezes"] = "Ping measured more often",
	["O jogo reage mais rápido a mudanças de conexão (experimental)"] = "The game reacts faster to connection changes (experimental)",
	["Jogadores atualizados mais rápido"] = "Players updated faster",
	["Movimento dos outros mais fluido (experimental)"] = "Smoother movement of others (experimental)",
	["Tudo no mínimo + ajustes de executor (FFlags e iluminação forçada). Máximo de FPS."] = "Everything at minimum + executor tweaks (FFlags and forced lighting). Maximum FPS.",
	["Tudo no mínimo. No executor também força FFlags e iluminação leve."] = "Everything at minimum. On an executor it also forces FFlags and light lighting.",
	["Áudio virou aba própria na lateral, sem ficar escondido"] = "Audio is now its own sidebar tab, no longer buried",
	["Ícones refeitos: cheios, arredondados e fáceis de reconhecer"] = "Redrawn icons: solid, rounded and easy to recognize",
	["Ícones também nas sub-abas horizontais"] = "Icons on the horizontal sub-tabs too",
	["Aviso de print mais claro quando o app não tem o recurso do Roblox"] = "Clearer screenshot notice when the app lacks Roblox's capture feature",
	["Este app não tem o recurso de print do Roblox · use o print do seu aparelho"] = "This app has no Roblox screenshot feature · use your device's screenshot",
	["Este app bloqueou a print do Roblox · use o print do seu aparelho"] = "This app blocked the Roblox screenshot · use your device's screenshot",
	["Otimização"] = "Optimization",
	["Personalizar"] = "Customize",
	["Servidores"] = "Servers",
	["Amigos"] = "Friends",
	["Geral"] = "General",
	["Perfis"] = "Profiles",
	["Botão"] = "Button",
	["Reentre ou ache um servidor melhor"] = "Rejoin or find a better server",
	["AMIGOS"] = "FRIENDS",
	["Quem está online, entrar no servidor deles e convidar"] = "Who's online, join their server and invite",
	["Salve e aplique configurações de todas as abas"] = "Save and apply setups from every tab",
	["BOTÃO"] = "BUTTON",
	["Tamanho, opacidade e presets visíveis"] = "Size, opacity and visible presets",
	["AGORA"] = "NOW",
	["Convidar amigos"] = "Invite friends",
	["Este jogo não permite convites"] = "This game doesn't allow invites",
	["JOGANDO AGORA"] = "PLAYING NOW",
	["ONLINE"] = "ONLINE",
	["No app do Roblox"] = "In the Roblox app",
	["Jogando"] = "Playing",
	["No site"] = "On the website",
	["No Studio"] = "In Studio",
	["No Xbox"] = "On Xbox",
	["No Team Create"] = "In Team Create",
	["Online"] = "Online",
	["Vocês já estão no mesmo servidor"] = "You're already in the same server",
	["O servidor desse amigo é privado"] = "This friend's server is private",
	["Não foi possível carregar"] = "Couldn't load",
	["Ninguém mais online"] = "Nobody else online",
	["amigo online"] = "friend online",
	["amigos online"] = "friends online",
	["jogando agora"] = "playing now",
	["online"] = "online",
	["jogando"] = "playing",
	["Ver amigos"] = "See friends",
	["Segure o botão flutuante sem mover para tirar uma print limpa. O modo e o tempo ficam em Personalizar › Visual."] = "Hold the floating button without moving it for a clean screenshot. Mode and timing are in Customize › Look.",
	["Menu lateral com 6 abas, ícones e botões maiores"] = "Sidebar with 6 tabs, icons and bigger buttons",
	["Sub-abas horizontais dentro de Otimização, Personalizar, Servidor e Configurações"] = "Horizontal sub-tabs inside Optimization, Customize, Server and Settings",
	["Nova sub-aba Amigos: quem está online, entrar no servidor e convidar"] = "New Friends sub-tab: who's online, join their server and invite",
	["Perfis e botão flutuante agora ficam em Configurações (sem engrenagem no botão)"] = "Profiles and floating button now live in Settings (no gear on the button)",
	["Troca de abas sem páginas encavaladas"] = "Tab switching without overlapping pages",
	["Preparando…"] = "Getting ready…",
	["Tudo pronto"] = "All set",
	["Carregando tema e fontes"] = "Loading theme and fonts",
	["Lendo iluminação e terreno"] = "Reading lighting and terrain",
	["Mapeando o mundo"] = "Mapping the world",
	["objetos"] = "objects",
	["Montando interface"] = "Building interface",
	["Carregando preferências"] = "Loading preferences",
	["Nível"] = "Level",
	["ILUMINAÇÃO"] = "LIGHTING",
	["Remover sombras globais"] = "Remove global shadows",
	["Desliga as sombras do sol em todo o mapa"] = "Turns off sun shadows across the map",
	["Remover neblina"] = "Remove fog",
	["Deixa a distância limpa, sem névoa"] = "Clear view into the distance",
	["Remover reflexo do céu"] = "Remove sky reflections",
	["Zera o brilho do ambiente refletido nas superfícies"] = "Removes environment shine on surfaces",
	["Desligar luzes dinâmicas"] = "Turn off dynamic lights",
	["Point, Spot e Surface lights"] = "Point, Spot and Surface lights",
	["Limpar atmosfera"] = "Clear atmosphere",
	["Zera densidade, névoa e brilho da atmosfera"] = "Removes atmosphere density, haze and glare",
	["EFEITOS"] = "EFFECTS",
	["Desligar pós-processamento"] = "Turn off post-processing",
	["Bloom, blur, raios de sol, cor e profundidade"] = "Bloom, blur, sun rays, color and depth",
	["Desligar partículas"] = "Turn off particles",
	["Emissores de partícula, trilhas e feixes"] = "Particle emitters, trails and beams",
	["Desligar fogo e fumaça"] = "Turn off fire and smoke",
	["Fire, Smoke, Sparkles, explosões e escudos"] = "Fire, Smoke, Sparkles, explosions and shields",
	["Esconder sol, lua e estrelas"] = "Hide sun, moon and stars",
	["Remove os corpos celestes do céu"] = "Removes celestial bodies from the sky",
	["ÁGUA E TERRENO"] = "WATER AND TERRAIN",
	["Parar ondas da água"] = "Stop water waves",
	["Zera tamanho e velocidade das ondas"] = "Sets wave size and speed to zero",
	["Remover reflexo da água"] = "Remove water reflections",
	["A água para de refletir o mundo"] = "Water stops reflecting the world",
	["Remover grama do terreno"] = "Remove terrain grass",
	["Tira a grama animada e detalhes do chão"] = "Removes animated grass and ground details",
	["OBJETOS"] = "OBJECTS",
	["Tirar sombra dos objetos"] = "Remove object shadows",
	["Cada parte para de projetar sombra"] = "Parts stop casting shadows",
	["Materiais lisos"] = "Smooth materials",
	["Troca todos os materiais por plástico liso"] = "Turns every material into smooth plastic",
	["Esconder texturas e decals"] = "Hide textures and decals",
	["Preserva o rosto dos personagens"] = "Keeps character faces",
	["Simplificar malhas"] = "Simplify meshes",
	["MeshParts em modo de desempenho"] = "MeshParts in performance mode",
	["Tirar brilho dos objetos"] = "Remove object shine",
	["Zera o reflexo de todas as partes"] = "Removes reflectance from all parts",
	["SISTEMA"] = "SYSTEM",
	["Reduzir qualidade gráfica"] = "Lower graphics quality",
	["Nível 1 é o mais leve. O preset escolhe o nível"] = "Level 1 is the lightest. Presets pick the level",
	["Sem permissão neste ambiente"] = "No permission here",
	["Pausar animações dos outros"] = "Pause other players' animations",
	["Personagens alheios ficam parados (volta ao se mexerem)"] = "Other characters freeze (they resume when they move)",
	["Ativo"] = "On",
	["personagem"] = "character",
	["personagens"] = "characters",
	["Remover eco do som"] = "Remove sound echo",
	["Desliga o reverb global do ambiente"] = "Turns off global ambient reverb",
	["DESEMPENHO"] = "PERFORMANCE",
	["Distância de renderização"] = "Render distance",
	["Esconde o que está longe da câmera (só para você)"] = "Hides what is far from the camera (only for you)",
	["objetos escondidos"] = "objects hidden",
	["Esconder acessórios dos outros"] = "Hide other players' accessories",
	["Chapéus, cabelos e asas pesados somem (só para você)"] = "Heavy hats, hair and wings disappear (only for you)",
	["peças escondidas"] = "pieces hidden",
	["FPS desbloqueado"] = "Unlocked FPS",
	["Libera mais de 60 FPS em telas rápidas"] = "Allows more than 60 FPS on fast screens",
	["Indisponível: precisa de executor (setfpscap)"] = "Unavailable: needs an executor (setfpscap)",
	["Sem limite"] = "Unlimited",
	["Pausado: o Limitar FPS do Farm está ligado"] = "Paused: Farm's FPS limit is on",
	["sem limite"] = "unlimited",
	["Desligado"] = "Off",
	["Competitivo"] = "Competitive",
	["Cinema"] = "Cinema",
	["Voz clara"] = "Clear voice",
	["Graves"] = "Bass",
	["Modo farm ativo · toque no botão flutuante para abrir o menu"] = "Farm mode on · tap the floating button to open the menu",
	["Tempo de farm encerrado"] = "Farm time is over",
	["PROTEÇÃO"] = "PROTECTION",
	["Anti-AFK"] = "Anti-AFK",
	["Evita o kick do Roblox depois de ~20 min parado"] = "Avoids Roblox's kick after ~20 min idle",
	["Ativo · protegido contra kick por inatividade"] = "On · protected from idle kick",
	["ATIVIDADE"] = "ACTIVITY",
	["Pulinho periódico"] = "Periodic jump",
	["Para jogos com AFK próprio"] = "For games with their own AFK check",
	["Ativo · próximo pulo em"] = "On · next jump in",
	["Reconectar sozinho"] = "Auto reconnect",
	["Volta ao jogo (servidor novo) se cair ou for kickado"] = "Rejoins (new server) if you disconnect or get kicked",
	["Reconectando…"] = "Reconnecting…",
	["Ativo · vigiando a conexão"] = "On · watching the connection",
	["BATERIA E CALOR"] = "BATTERY AND HEAT",
	["Parar renderização 3D"] = "Stop 3D rendering",
	["Para de desenhar o mundo: menos GPU e calor"] = "Stops drawing the world: less GPU and heat",
	["Ativo · mundo pausado"] = "On · world paused",
	["Tela preta"] = "Black screen",
	["Cobre tudo de preto (economiza em tela OLED)"] = "Covers everything in black (saves OLED battery)",
	["Limitar FPS"] = "Limit FPS",
	["Menos quadros = menos esforço do aparelho"] = "Fewer frames = less work for your device",
	["Ativo · limite de"] = "On · limit of",
	["Silenciar sons"] = "Mute sounds",
	["Zera o volume dos sons do jogo"] = "Sets every game sound to zero",
	["sons"] = "sounds",
	["som"] = "sound",
	["Esconder outros jogadores"] = "Hide other players",
	["Personagens e nomes somem (só para você)"] = "Characters and names disappear (only for you)",
	["jogador oculto"] = "player hidden",
	["jogadores ocultos"] = "players hidden",
	["Esconder telas do jogo"] = "Hide game screens",
	["Desliga as interfaces do próprio jogo"] = "Turns off the game's own interfaces",
	["tela oculta"] = "screen hidden",
	["telas ocultas"] = "screens hidden",
	["Esconder menus do Roblox"] = "Hide Roblox menus",
	["Chat, lista de jogadores, mochila, emotes e vida"] = "Chat, player list, backpack, emotes and health",
	["AUTOMÁTICO"] = "AUTOMATIC",
	["Desligar tudo depois de"] = "Turn everything off after",
	["Encerra o modo farm sozinho"] = "Ends farm mode by itself",
	["Ativo · desliga em"] = "On · turns off in",
	["Manhã"] = "Morning",
	["Dia"] = "Day",
	["Tarde"] = "Afternoon",
	["Pôr do sol"] = "Sunset",
	["Noite"] = "Night",
	["Padrão do Roblox"] = "Roblox default",
	["Limpo"] = "Clear",
	["Entardecer"] = "Dusk",
	["Rosa"] = "Pink",
	["Noite azul"] = "Blue night",
	["Suave"] = "Soft",
	["Vibrante"] = "Vibrant",
	["Neon"] = "Neon",
	["Retrô"] = "Retro",
	["Salmão"] = "Salmon",
	["Pêssego"] = "Peach",
	["Amarelo"] = "Yellow",
	["Branco"] = "White",
	["AMBIENTE"] = "ENVIRONMENT",
	["Horário do dia"] = "Time of day",
	["Troca o horário só para você"] = "Changes the time only for you",
	["Tudo iluminado, sem cantos escuros"] = "Everything lit, no dark corners",
	["Trocar o céu"] = "Change the sky",
	["Tira o céu do jogo e aplica um estilo"] = "Replaces the game's sky with a style",
	["Cor, brilho e raios de sol mais bonitos (pesa no FPS)"] = "Nicer color, glow and sun rays (costs FPS)",
	["CÂMERA"] = "CAMERA",
	["Campo de visão (FOV)"] = "Field of view (FOV)",
	["Pode atrapalhar a mira com zoom de alguns jogos"] = "May interfere with scoped aiming in some games",
	["Câmera sem colisão"] = "No-clip camera",
	["Paredes ficam transparentes em vez de empurrar a câmera"] = "Walls turn see-through instead of pushing the camera",
	["Este jogo controla a câmera"] = "This game controls the camera",
	["Zoom máximo maior"] = "Bigger max zoom",
	["Deixa afastar mais a câmera"] = "Lets you pull the camera further out",
	["JOGADORES"] = "PLAYERS",
	["Mostra os jogadores através das paredes e de longe"] = "Shows players through walls and from far away",
	["Contorno"] = "Outline",
	["Preenchido"] = "Filled",
	["Anti-fling"] = "Anti-fling",
	["Ninguém consegue te arremessar encostando em você"] = "Nobody can fling you by touching you",
	["arremessos bloqueados"] = "flings blocked",
	["Anti-lag de efeitos"] = "Effect anti-lag",
	["Limita partículas e feixes exagerados (inclusive dos outros)"] = "Limits excessive particles and beams (including others')",
	["efeito limitado"] = "effect limited",
	["efeitos limitados"] = "effects limited",
	["PRIVACIDADE"] = "PRIVACY",
	["Modo streamer"] = "Streamer mode",
	["Esconde nomes, a lista de jogadores e o ID do servidor"] = "Hides names, the player list and the server ID",
	["Indisponível neste ambiente"] = "Unavailable here",
	["Aplicando…"] = "Applying…",
	["Sem efeito neste jogo"] = "No effect in this game",
	["Ativo · nada disso neste mapa"] = "On · none of this in this map",
	["objeto"] = "object",
	["bloqueados"] = "blocked",
	["Bloqueia spam de efeitos, sons e explosões que travam o jogo"] = "Blocks effect, sound and explosion spam that freezes the game",
	["Voa movendo o CFrame · alternativa ao Fly normal"] = "Flies by moving the CFrame · alternative to normal Fly",
	["Nova opção Anti-crash na aba Proteção: bloqueia spam de efeitos, sons e explosões"] = "New Anti-crash option in the Protection tab: blocks effect, sound and explosion spam",
	["Novo CFly (Fly por CFrame) no Movement, com slider de velocidade próprio"] = "New CFly (CFrame Fly) in Movement, with its own speed slider",
	["luz"] = "light",
	["luzes"] = "lights",
	["efeito"] = "effect",
	["efeitos"] = "effects",
	["textura"] = "texture",
	["texturas"] = "textures",
	["malha"] = "mesh",
	["malhas"] = "meshes",
	["Mantém o visual bonito. Tira neblina, pós-processamento, água animada e sombras globais."] = "Keeps it pretty. Removes fog, post-processing, animated water and global shadows.",
	["Equilíbrio entre visual e FPS. Soma partículas, fogo, grama e sombra dos objetos."] = "Balance between looks and FPS. Adds particles, fire, grass and object shadows.",
	["FPS alto. Remove luzes, atmosfera e céu, deixa materiais lisos e malhas simples."] = "High FPS. Removes lights, atmosphere and sky, smooth materials and simple meshes.",
	["Tudo no mínimo. Visual bem simples, feito para aparelho fraco."] = "Everything at minimum. Very simple look, made for weak devices.",
	["Olá!"] = "Hi!",
	["Olá"] = "Hi",
	["Seu resumo: conta, servidor, desempenho e amigos"] = "Your summary: account, server, performance and friends",
	["Desempenho em um toque"] = "Performance in one tap",
	["Escolha um nível ou deixe o benchmark decidir"] = "Pick a level or let the benchmark decide",
	["Ajustes"] = "Tweaks",
	["AJUSTES"] = "TWEAKS",
	["Ajustes individuais"] = "Individual tweaks",
	["Ligado = otimização aplicada · Desligado = visual original"] = "On = optimization applied · Off = original look",
	["MODO FARM"] = "FARM MODE",
	["Deixe rodando leve"] = "Keep it running light",
	["Fique no jogo gastando o mínimo de bateria e calor"] = "Stay in game using as little battery and heat as possible",
	["Servidor"] = "Server",
	["Reentre, ache um servidor melhor ou chame amigos"] = "Rejoin, find a better server or invite friends",
	["Deixe do seu jeito"] = "Make it yours",
	["Horário, céu, shaders e print limpa"] = "Time, sky, shaders and clean screenshot",
	["Áudio"] = "Audio",
	["ÁUDIO"] = "AUDIO",
	["Ouça o que importa"] = "Hear what matters",
	["Mixer, realce de passos e combate, equalizador e voice"] = "Mixer, footstep and combat boost, equalizer and voice",
	["Proteção"] = "Protection",
	["Jogue tranquilo"] = "Play worry-free",
	["Anti-fling, anti-AFK, reconexão e privacidade"] = "Anti-fling, anti-AFK, reconnect and privacy",
	["Informações na tela"] = "On-screen info",
	["Escolha o que aparece no painel flutuante"] = "Choose what shows on the floating panel",
	["Configurações"] = "Settings",
	["CONFIGURAÇÕES"] = "SETTINGS",
	["Preferências"] = "Preferences",
	["Idioma, notificações, salvamento e compatibilidade"] = "Language, notifications, saving and compatibility",
	["Shift direito"] = "Right Shift",
	["Ctrl direito"] = "Right Ctrl",
	["abre e fecha"] = "opens and closes",
	["Botão flutuante"] = "Floating button",
	["Precisa de executor com setfpscap"] = "Needs an executor with setfpscap",
	["COMPARATIVO DO BENCHMARK"] = "BENCHMARK COMPARISON",
	["FPS medido antes e nos dois perfis sugeridos para este jogo"] = "FPS measured before and with the two suggested profiles for this game",
	["REFERÊNCIA"] = "BASELINE",
	["SEM MEDIÇÃO"] = "NOT MEASURED",
	["VS. ORIGINAL"] = "VS. ORIGINAL",
	["AGUARDANDO BENCHMARK"] = "AWAITING BENCHMARK",
	["Rode o benchmark para comparar os resultados deste jogo"] = "Run the benchmark to compare this game's results",
	["BENCHMARK DESTE JOGO"] = "THIS GAME'S BENCHMARK",
	["Teste otimizações do jogo e gere perfis Competitivo e Desempenho."] = "Test the game's optimizations and generate Competitive and Performance profiles.",
	["AO ENTRAR NESTE JOGO"] = "ON JOINING THIS GAME",
	["Original"] = "Original",
	["Desempenho"] = "Performance",
	["Iniciar benchmark"] = "Start benchmark",
	["Salvar ajustes atuais"] = "Save current tweaks",
	["Cancelar"] = "Cancel",
	["Ao entrar neste jogo"] = "When joining this game",
	["Nada"] = "Nothing",
	["Meu preset"] = "My preset",
	["Salve um preset para este jogo primeiro"] = "Save a preset for this game first",
	["Rode o benchmark primeiro"] = "Run the benchmark first",
	["Será aplicado sozinho quando você entrar neste jogo"] = "It will apply automatically when you join this game",
	["Preset"] = "Preset",
	["aplicado"] = "applied",
	["Preset salvo para este jogo"] = "Preset saved for this game",
	["Sombras"] = "Shadows",
	["Pós-processamento"] = "Post-processing",
	["Partículas e fogo"] = "Particles and fire",
	["Luzes e atmosfera"] = "Lights and atmosphere",
	["Água e grama"] = "Water and grass",
	["Malhas e brilho"] = "Meshes and shine",
	["Qualidade gráfica"] = "Graphics quality",
	["Medindo o jogo original"] = "Measuring the original game",
	["Testando"] = "Testing",
	["Medindo o preset Competitivo"] = "Measuring the Competitive preset",
	["Medindo o preset Desempenho"] = "Measuring the Performance preset",
	["Benchmark pronto · o jogo já estava no limite de FPS, a escolha usou a quantidade de efeitos"] = "Benchmark done · the game was already at the FPS cap, so effect counts decided",
	["Benchmark pronto · toque num resultado para aplicar"] = "Benchmark done · tap a result to apply it",
	["Cancelando…"] = "Cancelling…",
	["Este jogo"] = "This game",
	["ESCOLHA UM NÍVEL"] = "PICK A LEVEL",
	["ATIVO"] = "ON",
	["Aplicar"] = "Apply",
	["Preset desfeito · visual original de volta"] = "Preset undone · original look is back",
	["Desfazer preset"] = "Undo preset",
	["Restaurar padrão"] = "Restore default",
	["Desliga todos os ajustes e devolve o visual original"] = "Turns off every tweak and restores the original look",
	["Restaurar"] = "Restore",
	["Visual original restaurado"] = "Original look restored",
	["Tudo acontece só no seu aparelho e pode ser desfeito a qualquer momento."] = "Everything happens only on your device and can be undone at any time.",
	["ajustes"] = "tweaks",
	["ajuste"] = "tweak",
	["qualidade"] = "quality",
	["de"] = "of",
	["OTIMIZAÇÕES ATIVAS"] = "ACTIVE OPTIMIZATIONS",
	["Ligar todas"] = "Turn all on",
	["Ligado = otimização aplicada"] = "On = optimization applied",
	["Desligado = visual original do jogo"] = "Off = the game's original look",
	["Buscar ajuste…"] = "Search tweaks…",
	["Todas"] = "All",
	["Ligadas"] = "On",
	["Desligadas"] = "Off",
	["MEMÓRIA"] = "MEMORY",
	["Limpar memória"] = "Clean memory",
	["Libera o cache do script e o que o executor permitir"] = "Frees the script cache and whatever the executor allows",
	["Limpar"] = "Clean",
	["Memória"] = "Memory",
	["Nenhum ajuste encontrado"] = "No tweaks found",
	["Todas as otimizações ligadas"] = "All optimizations on",
	["Farm desligado"] = "Farm off",
	["Farm ativo"] = "Farm on",
	["Início rápido liga: Anti-AFK, Reconectar, Parar 3D, Silenciar"] = "Quick start turns on: Anti-AFK, Reconnect, Stop 3D, Mute",
	["e 15 FPS"] = "and 15 FPS",
	["Início rápido"] = "Quick start",
	["Desligar tudo"] = "Turn all off",
	["Modo farm desligado"] = "Farm mode off",
	["Modo farm iniciado"] = "Farm mode started",
	["recurso ligado"] = "feature on",
	["recursos ligados"] = "features on",
	["Quadros por segundo"] = "Frames per second",
	["Latência até o servidor"] = "Latency to the server",
	["SERVIDOR"] = "SERVER",
	["Distância do servidor"] = "Server distance",
	["Estimativa pela latência (o Roblox não informa a região)"] = "Estimated from latency (Roblox doesn't share the region)",
	["ESTABILIDADE"] = "STABILITY",
	["Lag do servidor"] = "Server lag",
	["Mostra se a conexão com o servidor está oscilando"] = "Shows whether the server connection is unstable",
	["Memória usada pelo Roblox"] = "Memory used by Roblox",
	["QUADRO"] = "FRAME",
	["Tempo de quadro"] = "Frame time",
	["Milissegundos por quadro"] = "Milliseconds per frame",
	["Jogadores"] = "Players",
	["Pessoas no servidor"] = "People in the server",
	["Preset ativo"] = "Active preset",
	["Qual preset está aplicado"] = "Which preset is applied",
	["HORA"] = "TIME",
	["Horário"] = "Clock",
	["Hora local"] = "Local time",
	["Tempo de farm"] = "Farm time",
	["Há quanto tempo o modo farm está ligado"] = "How long farm mode has been on",
	["nenhum"] = "none",
	["desligado"] = "off",
	["medindo…"] = "measuring…",
	["perto · provável BR"] = "close · probably BR",
	["meio longe · talvez fora do BR"] = "a bit far · maybe outside BR",
	["longe · provável fora do BR"] = "far · probably outside BR",
	["perto de você"] = "close to you",
	["distância média"] = "medium distance",
	["longe de você"] = "far from you",
	["Com lag"] = "Lagging",
	["Oscilando"] = "Unstable",
	["Estável"] = "Stable",
	["PAINEL"] = "PANEL",
	["Mostrar painel"] = "Show panel",
	["Liga ou esconde o painel inteiro"] = "Shows or hides the whole panel",
	["Formato"] = "Layout",
	["Em lista ou numa linha só"] = "As a list or a single line",
	["Lista"] = "List",
	["Linha"] = "Line",
	["Tamanho"] = "Size",
	["Tamanho do texto no painel"] = "Panel text size",
	["Pequeno"] = "Small",
	["Médio"] = "Medium",
	["Grande"] = "Large",
	["Posição"] = "Position",
	["Arraste o painel na tela para mover"] = "Drag the panel on screen to move it",
	["Redefinir"] = "Reset",
	["INFORMAÇÕES"] = "INFO",
	["Selecionar tudo"] = "Select all",
	["Liga ou desliga todas as informações de uma vez"] = "Turns all info on or off at once",
	["MODO STREAMER"] = "STREAMER MODE",
	["SESSÃO"] = "SESSION",
	["Conta com"] = "Account is",
	["dias"] = "days old",
	["USANDO AGORA"] = "IN USE NOW",
	["efeito visual"] = "visual effect",
	["efeitos visuais"] = "visual effects",
	["Áudio personalizado"] = "Custom audio",
	["proteção"] = "protection",
	["proteções"] = "protections",
	["HUD na tela"] = "HUD on screen",
	["Nada ligado ainda · experimente um preset"] = "Nothing on yet · try a preset",
	["AMIGOS JOGANDO AGORA"] = "FRIENDS PLAYING NOW",
	["Atualizar"] = "Refresh",
	["Procurando amigos…"] = "Looking for friends…",
	["Não foi possível carregar os amigos"] = "Couldn't load friends",
	["Amigo"] = "Friend",
	["Aqui"] = "Here",
	["Entrar"] = "Join",
	["Privado"] = "Private",
	["Entrando no servidor de"] = "Joining the server of",
	["Nenhum amigo jogando agora"] = "No friends playing right now",
	["por"] = "by",
	["Novidades"] = "What's new",
	["Jogador"] = "Player",
	["Não deu para entrar"] = "Couldn't join",
	["SERVIDOR ATUAL"] = "CURRENT SERVER",
	["ONLINE HÁ"] = "UPTIME",
	["Precisa de executor (HttpGet)"] = "Needs an executor (HttpGet)",
	["Entrando no servidor…"] = "Joining server…",
	["Nenhum servidor livre encontrado"] = "No free server found",
	["jogadores"] = "players",
	["Procurando servidores…"] = "Searching servers…",
	["Não foi possível listar os servidores"] = "Couldn't list servers",
	["SERVIDORES COM MENOR PING"] = "LOWEST PING SERVERS",
	["SERVIDORES MAIS VAZIOS"] = "EMPTIEST SERVERS",
	["Reentrar"] = "Rejoin",
	["Volta para este mesmo servidor"] = "Back to this same server",
	["Reentrando…"] = "Rejoining…",
	["Menor ping"] = "Lowest ping",
	["Procura o servidor mais rápido para você"] = "Finds the fastest server for you",
	["Mais vazio"] = "Emptiest",
	["Entra no servidor com menos gente"] = "Joins the server with the fewest people",
	["Copiar link"] = "Copy link",
	["Para um amigo entrar no mesmo servidor"] = "So a friend can join the same server",
	["Precisa de executor (setclipboard)"] = "Needs an executor (setclipboard)",
	["Link do servidor copiado"] = "Server link copied",
	["MELHORES SERVIDORES"] = "BEST SERVERS",
	["Toque em Menor ping ou Mais vazio para buscar"] = "Tap Lowest ping or Emptiest to search",
	["A lista de servidores vem do próprio Roblox e precisa de executor (HttpGet). O ping de cada servidor é uma estimativa."] = "The server list comes from Roblox itself and needs an executor (HttpGet). Each server's ping is an estimate.",
	["servidor de teste"] = "test server",
	["Escolha um servidor na lista abaixo"] = "Pick a server from the list below",
	["Já está entrando num servidor, aguarde"] = "Already joining a server, hold on",
	["Servidor indisponível"] = "Server unavailable",
	["Indisponível"] = "Unavailable",
	["servidor cheio"] = "server is full",
	["servidor encerrado"] = "server has shut down",
	["servidor não encontrado"] = "server not found",
	["sem permissão para entrar"] = "not allowed to join",
	["muitas tentativas, espere alguns segundos"] = "too many attempts, wait a few seconds",
	["já há uma entrada em andamento"] = "a join is already in progress",
	["Horário do jogo"] = "Game time",
	["Cor do destaque"] = "Highlight color",
	["Cor do contorno ou do preenchimento"] = "Outline or fill color",
	["Opacidade do preenchimento"] = "Fill opacity",
	["Só vale no modo Preenchido"] = "Only in Filled mode",
	["Contorno dos jogadores através das paredes"] = "Player outline through walls",
	["Preenchimento dos jogadores através das paredes"] = "Player fill through walls",
	["Caixa 2D ao redor de cada jogador"] = "2D box around each player",
	["Nome e distância acima de cada jogador"] = "Name and distance above each player",
	["Linhas da parte de baixo da tela até cada jogador"] = "Lines from the bottom of the screen to each player",
	["O ESP ignora quem está no seu time"] = "ESP skips players on your team",
	["Deixa as paredes semi transparentes · só você vê"] = "Makes walls semi-transparent · only you see it",
	["Escolha a cor deste efeito"] = "Pick this effect's color",
	["Quanto o efeito aparece"] = "How visible the effect is",
	["Cor"] = "Color",
	["Verde"] = "Green",
	["Azul"] = "Blue",
	["Roxo"] = "Purple",
	["Esconde a sua cabeça e o rosto (só você vê)"] = "Hides your head and face (only you see it)",
	["Perna direita Korblox no seu avatar R15 (só você vê)"] = "Korblox right leg on your R15 avatar (only you see it)",
	["Faltam os IDs do mesh · preencha KORBLOX no código"] = "Mesh IDs missing · fill in KORBLOX in the code",
	["Korblox precisa de avatar R15"] = "Korblox needs an R15 avatar",
	["perna direita não encontrada"] = "right leg not found",
	["o executor não deixa trocar o mesh"] = "the executor does not allow changing the mesh",
	["cabeça não encontrada"] = "head not found",
	["Sem personagem"] = "No character",
	["Carregando avatar..."] = "Loading avatar...",
	["Avatar indisponível neste executor"] = "Avatar unavailable on this executor",
	["Esconde cabeça e rosto · só você vê"] = "Hides head and face · only you see it",
	["Perna direita Korblox · só você vê"] = "Korblox right leg · only you see it",
	["Korblox ainda não carregou"] = "Korblox has not loaded yet",
	["não foi possível montar o Korblox (API de avatar indisponível)"] = "could not build Korblox (avatar API unavailable)",
	["GALERIA"] = "GALLERY",
	["Noite neon"] = "Neon night",
	["Dia limpo"] = "Clear day",
	["Salvo por você"] = "Saved by you",
	["Visual pronto"] = "Ready-made look",
	["Visual apagado da galeria"] = "Look removed from the gallery",
	["Salvar visual atual"] = "Save current look",
	["Horário, céu, shader e fullbright"] = "Time, sky, shader and fullbright",
	["Nome do visual"] = "Look name",
	["Salvar"] = "Save",
	["Meu visual"] = "My look",
	["Visual salvo na galeria"] = "Look saved to the gallery",
	["Visual"] = "Look",
	["PRINT LIMPA"] = "CLEAN SCREENSHOT",
	["Segure o botão flutuante sem mover para tirar uma print sem menus nem HUD."] = "Hold the floating button without moving it to take a screenshot without menus or HUD.",
	["Modo da print"] = "Screenshot mode",
	["Cinema liga gráficos no máximo e shader só na hora"] = "Cinema turns on max graphics and a shader just for the shot",
	["Normal"] = "Normal",
	["Segurar o botão por"] = "Hold the button for",
	["Tempo até a print ser tirada"] = "Time until the screenshot is taken",
	["Tirar print agora"] = "Take screenshot now",
	["Fecha o menu, tira a print e volta"] = "Closes the menu, takes the shot and comes back",
	["Tirar print"] = "Screenshot",
	["EQUALIZADOR"] = "EQUALIZER",
	["Equalizador"] = "Equalizer",
	["Médios"] = "Mids",
	["Agudos"] = "Treble",
	["vozes no servidor"] = "voices in the server",
	["Sem voice novo neste servidor"] = "No new voice chat in this server",
	["MIXER"] = "MIXER",
	["Música"] = "Music",
	["Trilha sonora do jogo"] = "The game's soundtrack",
	["Efeitos"] = "Effects",
	["Sons de ação, objetos e personagens"] = "Action, object and character sounds",
	["Ambiente"] = "Ambience",
	["Vento, chuva, natureza e fundo"] = "Wind, rain, nature and background",
	["Interface"] = "Interface",
	["Cliques e sons de menu"] = "Clicks and menu sounds",
	["Voz"] = "Voice",
	["Voice chat dos outros (jogos com voice novo)"] = "Other players' voice chat (games with new voice)",
	["Mudo"] = "Muted",
	["Mais alto que o original"] = "Louder than original",
	["Mais baixo que o original"] = "Quieter than original",
	["REALCES"] = "BOOSTS",
	["Realçar passos"] = "Boost footsteps",
	["Ouça quem está chegando"] = "Hear who is coming",
	["Realçar sons de combate"] = "Boost combat sounds",
	["Tiros, golpes e explosões mais altos"] = "Louder shots, hits and explosions",
	["Remover música"] = "Remove music",
	["Tira só a trilha sonora, o resto continua"] = "Removes only the soundtrack, the rest stays",
	["Abafar sons muito altos"] = "Tame very loud sounds",
	["Evita estouros e sustos de volume"] = "Prevents sudden volume spikes",
	["ligado"] = "on",
	["O Roblox não informa o tipo de cada som: passos, combate e música são identificados pelo nome e pelo lugar do som. Funciona na maioria dos jogos."] = "Roblox doesn't say what each sound is: footsteps, combat and music are detected by the sound's name and location. Works in most games.",
	["Todas as proteções ligadas"] = "All protections on",
	["Proteções desligadas"] = "Protections off",
	["Protegido"] = "Protected",
	["Sem proteção"] = "Unprotected",
	["proteções ativas"] = "protections on",
	["Desligar todas"] = "Turn all off",
	["Sobre anti-kick: bloquear o kick do próprio jogo é burlar a moderação, então não é feito aqui. O Reconectar sozinho te devolve ao jogo se você cair."] = "About anti-kick: blocking the game's own kick bypasses moderation, so it isn't done here. Auto reconnect brings you back if you drop.",
	["Print indisponível neste ambiente"] = "Screenshots unavailable here",
	["Print tirada · confirme para salvar na galeria"] = "Screenshot taken · confirm to save it to your gallery",
	["Não foi possível tirar a print neste ambiente"] = "Couldn't take a screenshot here",
	["GERAL"] = "GENERAL",
	["Lembrar minhas escolhas"] = "Remember my choices",
	["Reaplica presets, ajustes, farm e HUD ao executar de novo"] = "Reapplies presets, tweaks, farm and HUD when you run it again",
	["Indisponível: precisa de executor (writefile)"] = "Unavailable: needs an executor (writefile)",
	["Precisa de executor com writefile"] = "Needs an executor with writefile",
	["Suas escolhas serão lembradas"] = "Your choices will be remembered",
	["Escolhas não serão mais lembradas"] = "Choices won't be remembered anymore",
	["Abrir o menu ao iniciar"] = "Open the menu on start",
	["Mostra esta janela logo depois do carregamento"] = "Shows this window right after loading",
	["Idioma"] = "Language",
	["Muda na próxima vez que você executar o script"] = "Changes the next time you run the script",
	["O idioma muda na próxima execução"] = "Language changes on the next run",
	["Notificações"] = "Notifications",
	["Avisos no topo da tela ao salvar e aplicar (erros sempre aparecem)"] = "Top-of-screen notices when saving and applying (errors always show)",
	["Reduzir animações"] = "Reduce motion",
	["Troca transições por mudanças instantâneas"] = "Swaps transitions for instant changes",
	["Atalho do teclado"] = "Keyboard shortcut",
	["No celular, use o botão flutuante"] = "On mobile, use the floating button",
	["Tecla que abre e fecha o menu"] = "Key that opens and closes the menu",
	["COMPATIBILIDADE"] = "COMPATIBILITY",
	["Disponível"] = "Available",
	["Indisponível"] = "Unavailable",
	["Cliente"] = "Client",
	["Ambiente de execução"] = "Runtime",
	["Onde o Silly Optimizer está rodando"] = "Where Silly Optimizer is running",
	["Função setfpscap do executor"] = "Executor's setfpscap function",
	["Salvar escolhas"] = "Save choices",
	["Funções writefile e readfile"] = "writefile and readfile functions",
	["Interface protegida"] = "Protected interface",
	["gethui esconde o menu de outros scripts"] = "gethui hides the menu from other scripts",
	["Novidades da versão"] = "What's new",
	["Veja o que mudou na v"] = "See what changed in v",
	["Ver novidades"] = "See what's new",
	["Restaurar tudo"] = "Restore everything",
	["Desliga presets, ajustes, farm, visual, áudio e proteções"] = "Turns off presets, tweaks, farm, look, audio and protections",
	["Tudo restaurado"] = "Everything restored",
	["Reset de fábrica"] = "Factory reset",
	["Apaga perfis, presets por jogo, galeria e preferências"] = "Deletes profiles, per-game presets, gallery and preferences",
	["Resetar"] = "Reset",
	["Confirmar"] = "Confirm",
	["Reset de fábrica concluído"] = "Factory reset done",
	["Fechar o Silly Optimizer"] = "Close Silly Optimizer",
	["Devolve tudo ao normal e remove o menu da tela"] = "Puts everything back to normal and removes the menu",
	["Fechar"] = "Close",
	["Aba Home com sua conta, Premium, servidor, desempenho e amigos jogando"] = "Home tab with your account, Premium, server, performance and friends playing",
	["Benchmark que monta presets Competitivo e Desempenho para cada jogo"] = "Benchmark that builds Competitive and Performance presets for each game",
	["Preset salvo por jogo, aplicado sozinho quando você entra"] = "Per-game preset, applied automatically when you join",
	["Aba Server: reentrar, menor ping, mais vazio e copiar link"] = "Server tab: rejoin, lowest ping, emptiest and copy link",
	["Aba Visual: horário, céu, shaders, fullbright, FOV, câmera e destaque de jogadores"] = "Look tab: time, sky, shaders, fullbright, FOV, camera and player highlight",
	["Galeria de visuais e print limpa segurando o botão flutuante"] = "Look gallery and clean screenshot by holding the floating button",
	["Aba Áudio: mixer, realce de passos e combate, equalizador e voice"] = "Audio tab: mixer, footstep and combat boost, equalizer and voice",
	["Aba Proteção: anti-fling, anti-lag de efeitos e modo streamer"] = "Protection tab: anti-fling, effect anti-lag and streamer mode",
	["Engrenagem no botão flutuante: perfis, tamanho e opacidade"] = "Gear on the floating button: profiles, size and opacity",
	["Distância de renderização, acessórios dos outros e FPS desbloqueado"] = "Render distance, other players' accessories and unlocked FPS",
	["Limpar memória, idioma Português/English e reset de fábrica"] = "Clean memory, Portuguese/English language and factory reset",
	["Modo leve no celular: a interface não usa mais CanvasGroup no mobile"] = "Mobile lite mode: the interface no longer uses CanvasGroup on mobile",
	["Se algo der errado ao abrir, aparece um aviso na tela com o motivo"] = "If something goes wrong on start, an on-screen notice shows why",
	["Corrigido o erro \"Out of local registers\" no Delta e em outros executores"] = "Fixed the \"Out of local registers\" error on Delta and other executors",
	["Correção para executores em que a interface não aparecia"] = "Fix for executors where the interface didn't show up",
	["Visual novo, tela de carregamento e animações"] = "New look, loading screen and animations",
	["Ajustes com estado claro, busca e filtros"] = "Tweaks with clear state, search and filters",
	["HUD personalizável e aba Configurações"] = "Customizable HUD and Settings tab",
	["ATUAL"] = "CURRENT",
	["Entendi"] = "Got it",
	["PAINEL RÁPIDO"] = "QUICK PANEL",
	["Perfis e botão flutuante"] = "Profiles and floating button",
	["PERFIS"] = "PROFILES",
	["Nenhum perfil salvo ainda. Configure as abas e salve abaixo."] = "No saved profiles yet. Set up the tabs and save below.",
	["Perfil"] = "Profile",
	["Perfil apagado"] = "Profile deleted",
	["Salvar configuração atual"] = "Save current setup",
	["Escolha quais abas entram no perfil:"] = "Choose which tabs go into the profile:",
	["Nome do perfil (ex.: Ranked)"] = "Profile name (e.g. Ranked)",
	["Salvar perfil"] = "Save profile",
	["Escolha pelo menos uma aba"] = "Pick at least one tab",
	["Perfil salvo só nesta sessão (sem writefile)"] = "Profile saved for this session only (no writefile)",
	["salvo"] = "saved",
	["BOTÃO FLUTUANTE"] = "FLOATING BUTTON",
	["Tamanho do botão na tela"] = "Button size on screen",
	["Opacidade"] = "Opacity",
	["Deixe o botão mais discreto"] = "Make the button more subtle",
	["PRESETS NA TELA"] = "PRESETS ON SCREEN",
	["Mostrar este preset na aba Presets"] = "Show this preset in the Presets tab",
	["toque no botão flutuante para abrir"] = "tap the floating button to open",
	["abre o menu"] = "opens the menu",
	["Silly Optimizer pronto"] = "Silly Optimizer ready",
	["Preset deste jogo aplicado"] = "This game's preset applied",
	["Desligar"] = "Turn off",
	["Fullbright"] = "Fullbright",
	["Shaders"] = "Shaders",
}
local function T(s)
	if Prefs.lang == "en" and type(s) == "string" then
		return EN[s] or s
	end
	return s
end

-- estado compartilhado dos recursos novos (uma variável só, para poupar locais)
local Ext = {
	hidden = {},
	fov = 90,
	SHOT_HIDES = { 3, 5, 10 },
	hl = { oColor = 1, oAlpha = 10, fColor = 1, fAlpha = 4, bColor = 1, bAlpha = 10, nColor = 5, nAlpha = 10, lColor = 1, lAlpha = 10 },
	pings = {},
	gameName = "",
	sessionStart = os.clock(),
	Games = (G.SaveData and type(G.SaveData.games) == "table") and G.SaveData.games or {},
	Profiles = (G.SaveData and type(G.SaveData.profiles) == "table") and G.SaveData.profiles or {},
	Gallery = (G.SaveData and type(G.SaveData.gallery) == "table") and G.SaveData.gallery or {},
}
-- Ícones do Silly Optimizer em base64; laterais vetoriais 128px, gravadas pelo executor
local ICON_DATA = {
	home = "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",
	zap = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAFJ0lEQVR4nO2dy4sdRRSHf0cGQxAEE3ys4gOZEBJ3goEQBP8AB59kowQlbowLQRAxwZ0uFWfAF7jQhWCcQFyYjQqapQsFRUHJQ3dBM5IZI2Y0+dz0wGVy7/Spftyq6qkPZjNUVf+6znRXn1Pn1EiFQqFQKBQKhcwBZoFFYLn6WQRmY+vaFAC7gSWuZakYoWeA7cDpMZO/xmJsjYMFmAG+2GDyAS7G1jlYgPmayQdYia1zkAAHHZMP8GNsrYMD2A9cdhrgZGy9k7gutoAmADskfSLpemeXsz1Lakx2BgC2SlqUdEtAt197lNSKrAwAmKT3Jd0b2PVcT5I2F8BR5zt/PffF1p49wBxwpaEBbo2tP2uAXcDFhpP/d/XqSpLk1wBgm6RPJd3YcIhzZkbHsjojaQMAM5KOSbq7xTBJL8BJG0DSG5IeaDlGMUATgIOSnu1gqGR9AKVqAGC/pHccTVcknalpUwwQQkCYAUlPS1qtaZdsGCI5gK3AN87Py5cBAy4VH6ADqsn8yDn5i1X723L2AZIiIMzwLXBD1WdvTduyD+AhIMzwB3DnSL8DNe0/i3tn9URfhIFdkj5waPlX0iNmNrqo3lHTJ2kfQLENEBhmOGxmX6373e01fZL+BFVMAwSGGebN7N0xv8/+CYgGsOBcdL8GxvoEwE81fcs+wDgCshnOAjdPGKP4AE0A9gH/OCZ/Bbhng3GKDxAKsAM475j8q8BjNWMNwgeY2iIcmM1w1MyO1bQZxAI8FQMEZjMcl/Sqo90gDDAVgCOO1w6jYQbHmG85x+yLPOoPAsIM56tQtHfck1OYZA+t6g96fQUBeyR96LjOqqRHzey3gOHrXkHT4iZJr8UWcQ2OoolRDjUYv84HmCaN6w96eQKqMMPHku5yNF8ws/caXOa/Bn2So69X0OvObIYvJT3f8BqfN+zXB+loAQ45H9vTwPYW15mdUJQ3bZaBnd3OYkMCiiaWqwW67fVGy1JjcAWY62b2WtJlmCEmoYkBsfVKuYoeQ5PEgNia8xQ9gSaJAdHJUvQYmiYGRKVl0URbOovFAHucC/nlKm0yPsDOiF8fo7SKxfTtsfdG9deXCo3OgnAec7DGfPez2IIWJUN90CgW4zzmgMpIM93PYgKJWR0RPDnV6+Swo+kZSY+bWS+xpzYGSCf+IYWEsdfqDxYcTVckzZnZhebSNqaNAV6S9GeHWtrg3n4MqD+4KukJM/uhvbzJNDaAmf0saW+1hxv7OBiXASo/5IQzMeAVMzvRXtoAcOz/vugYI0mPPZdFuIsMiCOSDjjafSfpyZRri6dO2xzQLMMMqdA2BzTgmINV4P7p3l0GtMkBBbYBvzgmH+CZ6d9dBjTNAQ0MM7w5/TvLhKZ1YF3UH0yDHL6Cgr+AAo45OFfVndUVe/dGDgYIqgMD9kl62zHuX5IeNLPf28lrRw4GcD8BVZjhuKQtNX2Q9JSZfd+NxAHj9QGGkhiQFF4fINUwQ/Z4fYChJAYkh8cHyD3MkPoiXLcAbwmoP3ho3TEHSdDLPmeH1BnAk/4uSc+Z2akO9HRO6k9AnQ/gYdIxB0mQugHaliGdkvRCR1p6YcgGiB5myBqnDzCJDY85KDhw+ACTSLr+IBscPsAkSpihCxz7AOPILsyQ8iIcugBnmc2QsgFCfIALkh42s0s96umFlA3gfQKSDTNkjWMfYI2SzdAH1bd8HWkVTQwJRzJVb0UThfoSqFbHHBQcbHAWxBKwO7a+TUH5F+WFQqFQKBQKQ+V/qJz29ZEnXz4AAAAASUVORK5CYII=",
	wifi = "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",
	server = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAKcklEQVR42u2de4wV9RXHv2fmXpbdO4+7LmUBtSmFhhS1iVAe9RFFpfVRSluwagsNaaMp0bakEUtLtYmt0YBpSIlBmybGBOgDaCqotRqtbRSlxMbUtqCgQIAVWB53fjMXWPbO7/SPvVJqgJm5e2fv3N3zSfav/c3szvl+5/zO78wLEARBEARBEARBEARBEARBEARBEARhcEL12AkzG6UguMYAZkPjGhBGAxhZr/0L0AR0MbCHgL8SYbVt29syYYBSENxAIS8D4XLRaUDP3WdYV75XLBZ3NcQAzGz4fvkhBi8RMRqWv48zsKBo2+sG1ADMTMr3nwJovqjQ+OmBCQuLtv2rATNASaklBHpYYp8ZKpows922X0ndAJ7njQcZ/wGQl7hniq6ekycmjBw5MkiykZH4zxjGgyJ+JhnT0tJ6b6oZ4OjRo66Zyx8CMEzinUkOO7Y1mogqqWQAI5+/UcTPNCM8rzwjyQa5ROlC49J4OYOfYqLnALBoUofVnqYciO8BcEXkYJOnAngxFQMw0WiK1JS3uo6zQGSrL4cOHdo0fHjrNgYuOm+WZlycWhFogJ3oooJ2i1z1p1rdvxF5kjLa010FCIOKXCP/ODPnVBDMJcZ1AIpM6GKiTUXLeqmW/ZWC4HpinkWMMVkMdn+Pb1AZoFwuj1ZB8AwYk05XFQwQ8/eV8jfYtvUNIuqJaaQW3w/WsOY5yHLl+b/jW2/b1ry4x5cmRoPOfKqEeh0Yk84RpzkqCJbH3Z8KguUMzGmWtMvAXBUEy7LwvzTEAF4QzABwZUSUFiqlRkSKr9QIMBY23eTbd3wdQ9IAFGc9C+SYzSnR2cSc0uhapkbyzMaUIWkAITs0pgYANscYViEKt0Zmk74xlSaMfS+R3jokDeBa1l8AvBYxT6xyHOdw1L4cxzkMwqqmk7/v+I4MzRqAiHOmcSsI/zhHjbDBsazFcffnWNZiAjY0j/ZY71jWfUO6D1AoFD5g5mlnawS5CRsl1fX03GZpBLnSCDotXAXAb6s//abaYXsJgqwChBQMwBRdbTPYlrCmtnrKx1A0TM8AzF0xEvtMz/NuEbnqi+d5nwJwbQyRDqRWAxDRrhhXWkyQsVEp/+04GUOIgYYBwkQALdErDGNfwhVJfI4cP35xrhLugTzzl1lMgz5jWdbbqUwBHW1texHVwBEayXtJxK9pFWAQfiJxziYEfjj5NrUUJL6/BoyvS8gztUR4y3GszxJRmGoGAIAT5fJdDPxLop4ZjjCHc5KKX3MGAIAgCDpD5ufOdVePMGB0E3i24ziv17JxzZ1Ay7IOVk6dmsGgJyEPgDSKzTqsTK1V/H5lgDNRSl3FoHsB3AR5dCz9rgCwhQm/cC1rAxH16+Sr63q+eo/b1do0LzFCfJKZTdGrDtU9IWTm3Wxge94wXi0UCh/Ub+VQP+G/xaDZAD4HuciUFidB+Bs0rXacwnoiOtFQAzCz6fn+YgItAeCKPgOaF3aBw++6rvtsQwzQ3d1tD2tpXQPwLBGjkT7ALx3LWlRrLVDrS6KGK7/8CsDTRIEMwHjMde17BmwZqPzyKhE/U1ng7pJSdw5IBvA8bzrI2Ay5IpixJIATYc6cUL1gl14GIDIeFvGzmATQmq+E96eaAcrl8phKqPeJATLrguM9J050JnlVXKIMEIbhzSJ+pueBtmGtrTcm2SThbeHG+Bhtfw3GIubwWVGkTic2kclk/pDA344cq3EpgPWpGIChR0cmAMbLrmuvFNnqfHIz3+X5wVQCLjvvOKKPp1YEEqg12q04JnKlkgW0AbwTOY65kHofQBg8NPzFCt3d3XY+3zodJhcN5i7btrcS0aka0+Qw3/enaKJMPhvY3+MbVAZgZkMFwY8B/AjMbWCAQVB+cNDz/UWubSd6XtDz/duVH6wAqJMyentK9fgOlHx/UdG2f5cJUzbqD3t++REwfgZG20d+1QnGWs/3b08iPhhrAXQ2QdYdRYzflHz/tiFrAM/zxhP4B+etNxkrmHlYjEwyDIwVTdafIOo7vvwQzQDmLQCi7hbq9H1/atSeqmM60XyMinN8g9QAfEHMgR11GpNVOoaoAWhHzLXvu/UYk2HeHZIGqFR6NgLojhi2Oc7HEatjNjeh+K85jrN9SBqgo6NDgembAE6eY8gBsF4Qf0bRCwAcaCLxP0h0fINxGei61vOhQdOqb/f6sH3cRcATOdOY7Lrujvj7cnfkTGMyAU8A6Mqq6gzsB+Px6vHtzML/1NBO4AWW9U8Ac+uxr0Kh0AXgO9UfIesZQGhCAzD4ZIw0d6GENa0phK3opRP3pGYAgrE/xrArPN+/PwtdrkEjPLOplPoKQNdHm8RI9NhY0hpge0yrPqj84EFP+aJeHVB+gNidbuJdqWUArSsbAZwSSTKcLSqV51MzQLFYPEbAJglzVqEt7e3tu1NeBfBSAL0S7Aye/RoPpL4MdBznHRAeknBnjqeLReuFxDmjxqrUUH7wBwCzJe6ZYFul99T0jo4OlXoGAPruUHVs62sgrJXYN3rax5uVnPn5WsSv2QBVE5xyLGs+CHcDKIkSA04vCCsdy7q6o61tX+3+qQPVV8bdCcY8ABNEmzQrPeyFgT9C65VJLpilaoBqXZBTSk0yTXNiResJICpCrjXULbgAPGi9M5fLvVEoFP5NRLo+M0g/KZVK42DklhL4y0CyT5cLNYu2D6A1zOEy13WPNsQAzEwqCB4AYynifMlCSIPDTLi7aNu/H1AD9F2cCNaAcJto0PgJgkD3OY716ICtAlQQPCriZ2dGYPByzwvmDUgGUEpdyaBXJe6ZKwyO60puYnt7655UMwCDHpFoZ3J52GaYvT9PNQOUSqVxZJg7JdqZpWIQxti23Z1KBiAyb5IYZ5ocM92caIOEJeO4mF8G8ND3WvPoPRJawJwHiABoAno1c09/X4M+CMkDsGKM+3R6BojzECbhBde2vxA9nZQnkaH/DIZ7xkxkMJAjovcNwnW2bR8S3U8vvfNKBVtAuPz8a0K+KLUikDjaMMTwYhxMCxm8HsCIcwy5RDP9WmQ/c/qlXiK8FzlQJ2vKNeb9AEHwRYDHRthk1rFjxz4h0qdLQwxA+vyvOvsQ0zQvE4kGowGIy3HGaaKySDQIDRAaxosxhqmT5fIWkaj5DBDZXGq3rLcAXn3+EoB+OmrUKMkAaTcOkgzWgBelLgM3KKUWRKZvoj8x40JivvYjpullwnoQ7y/5/q0i0emzymSmyVHvamYiPzUDEGFvjEZQkUFPRrZxmM+VKvLEuAPAHSL7WU6vyGU470+yx4RPB0OuAmYe/fe6ztf/f9KyqfxgH4BREuhMThRlxy58LMn3BBNeDKIQLE8FZXiCeCzpxyQT3xDCzHkVBK+DMVlCnikOsA4nFovFRK/rr+GjUdSrK7k5AA5KzDNDD4G/mlT8mvsA7e2te8D6KgDvS+wbzjHW9KVaPyFfcyPIdd2dOqxMBmMV4l37F+rP06zDKbU8FVxzDXA2SqXSWDLN+WDMZGAsAaMhTwWl0QQ4CPBegvGy1rSuWCy8KWERBEEQBEEQBEEQBEEQBEEQBEEQBOHs/Bd489LiYr5xYgAAAABJRU5ErkJggg==",
	shield = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAANgUlEQVR42u2de5AcRR3Hv7+evQe30z17B8aQiEgUEBBfYCAIytMHigWCoIIJz2AkBHxAkIIqCosC1LIQAkgwiiGKSHjIS0gg8igeQoGlpfIoeYhwnJyX3XnsJrnb6Z9/3GFROcL17O3szu7298+t6dme3+/Tv/51z3Q3YGVlZWVlZWVlZWVlZWVlZWVlZdX+ok586EqlMnu0Wj0OoL3Hf+HHu3O5VX19fa9ZANpUzCz8cvlAoXkhA4cD6NrsEg3GOhZY7rnurURUtQC0gcrl8rZjcTyfIE4FeAfDYoMEuj6Onav7+7f6lwWg/Vq7qdo+KrQVAJVKZfZYHJ8E4CQw3ltnS70CYEWX46xop1yBbGvv7KjQsgDU2LfXWy2fK5Bt7Z0dFci29s6OCpTh1u4EQfA5kFgI4AsAnBaLrjGAu8B6uVLqHiKKLQDZae0+ATdWBV2Z03ojIE5k8EkAtum0qEAZae2N6dsJTzGwvBK6q2bNospmdejxo+hLpLEQhINSsk3mcgXqpNY+4Lp/NSkQBMFOnRIVqBNbe4K6tn1UoE5v7aZq16hAtrV3dlQg29o7OyrUFYBSKTqEBC9Oedz+MJiWK5VfTUQbMzKK6Q2C8lEgXghgvzTnFVjTskLBXZspAJi5JwyjXzNwZEoPvx6ElQJYLqV8JsuzP2EY7qKBhWDMBzCQUti+WUr3WCLalAkA/DC8HIzTO6G1ZyYqEK7wpFzSdACCINiGQa8DyHVaa29yVKgSeFul1H+bCoDvlz8P0nd3cmtvWlRgcajn5f8wnVvkpl8HLYlbN5Nv6KTLONirAKyqxwiChZbTrZNojiXwFBNOLUfuLKXkqZ3g/M2llHpeKfccJd33MOFoMO4DwI2uR66B/9VRrT1BVNgE4CYANzVoXqE5ACjpzmzXvr2eUQHAOcx8QRBGGxrxn6KBpFvnZ9BWwpq7s2UBsABYWQCsLABWFgArC4CVBcCqo5SzJpi+Bge5r09Gh5HGrgAVheB7W+VVtgVgmgqCYF+N6LfEmD3+cp2hGdr3w58p5Z6R9YWiFoBpqBiGBzBwJzH6JnWthG/5YbgBwPdsDtCeLX8/wXQHJjv//yLQknK5vK0FoP2cvw+D7gI4P8WlXWNa72sBaCP5vj+XQXcDMPoahzT1WgDaRKVSeQ+QuBeAZ2xgwX+2ALRDwhdFHyWh1wAoGBcirJFS/s0C0OKKomh3oXktkn3S/YJDtCDrz2YBmDrh2znWvAZJvtEjvKLj6sGu6w5l/fnsPMA7J3w7MmgdgJnGhRj/Zh0f0N/f/3IrPKONAFt2/geYxB8BzDJv+HiVOT6gUCi82CrPaQF4G61fv+G9IGctAbMTFPsPET5TKBReaKVntQBsppFKZTsnFz8A8PsSFHtDEA5sxbWMLQXA8PCwrFQqs5k5l5bzc9X4gYSbWgxPOP8frQh8PQBIfTmT7/tzS0H4YHdPb2msGr8ahNF/giC6hJnrNstWLpdn5arx/QDmJGEmFnSwlPLvTfIfNx0AwWy0SQEz99Ry/1IUHQwSDxHwqbfUd4DBS4Mwun9kZETVYZw/sxrrdQB2TFCsqGNxSBrL3EzBFswbmw6AFqJs2Ir7ajBENzGvALAlePbJdXXfMx0IwjCcEWu+H8DOSYISWHy2vz+fyjRvGIZ5I9sTlZsOAMWxUSXi7u580nv7UbSvwcEP82qFIAiCbeLxVbm7JikG1p/zvPyTacX1arXLyFakdfMBcBzHqBJd1WpiAASz6akfiSHwfX+AmdYSsHuS3oLAh3qe93iaHXtXV9U1so8QUdMBqFarphTOSNy9aDGY4HJjCIrFYgFCrAHho+ahDhVB+KJS6pG0M7uqoa0S2D49ADzPGzTLRsWc5PfOPwRgqJ4QjIyMKOF03QvGHglS7Q0MHCalfLARqb3DbGIrXSgUhpoOwMRS5tcNErodark3gRcB0PWAYHh4WOa6uv8A8NwE99sITYcXpFzXsLEd0w4GVL5Wj2Xk9ZoImnrum3hOLTdWSt1G4ztmJIOgu3tdqVTqf/OHwUHu6+npvR3APgnuM0rgowsFd02DZ2emtBUTXqzPX9WH2SkrQ6CP1Hp3pdR1iSFg7EGOs7ZUKvUz81auG93BwP4J/naMwF9RSt3RhOkdA1tRhgAgemHqZ8Ju0xmvT0BwcmIIhHNXEES3M3BgEudrwleVUrc32vfFYrEAYJepTc4ZAkALkzGx4zg9e03nb5RSv6ylOwDh4ATXx2Ba0C/lLWiChOieZ+IXjumJzADAPPa4iVPI4X2m+181dQfJnH+857k3oGnS84xGyHr0T5kBoFAoFAE8a0DKF+rxfylBwAxe5HnuKjRXX5w6n8LfBgYG/AwlgQADjxokC3sWixu2ryMEJ9cJAk3gUwpKXdtMzxeLxfeZTE4xm9i6wQAQ0wMmlwkRf7le/1ljTjCZXcLpSqkVTW75cJyuI2Gyf7PAg5kDII5H7wQwOjUCOKaeRptmd8BgLPGkvAoZEEOb2GZTdXT07swBMN4n8X0Gj7mX7/tzU4AgeXfA9B3Pk8uy4Hzf9/cG6BMGl9679dZbB5kDYCI5udlw3qDuh0sk7Q4YfK7nuZchMxJnGEJ7c519Vj8FQbD1xOERU50ONuoI2j6NhRNBEBzPoBXvBDcTzitIeVFWXF8ul2dVY/2yid1YxzMnRl3ZiwBKqREQVhtc2h0zn5OGMce7AzoRQHULCd/5WXI+AFSr+lwYHanHv6un8+seASZa4DwGmQxTxsB6V8/z/plSn7oXyDkf4P143LhPEItLp3vCRr1VKpXmkHCeAdA9tf/1Xp7nPZFpAADAD6I/Gb1yZfzW8+TX0MEKgvAmBo4yuPRRT8lP1j3zSGk8c4UhfscEQbBfpzq/GIb7mx61x4TL06hDKhGAmbuCMPo7jD6zppc2bax8eMaMGVEnOX9wkPvybvQXAB8wuPw5Jd0PpbHjWCoRgIjGmHCuIS479PT2XthprT8vo0sNnQ8CL01ru7nUDo9mZgrC8mMAm7wC1ppwUL+UD3SC80tRdBCN7zlg0gAf8ZRMbaOp1NYGEhET9Fmm9RCMG0cqle3a3fkjlcp2pPkGU9sTeGma9Ul1cahS6mEQfmN4+YxcVa+udQlZK4iZe3PV6i0A3mVYYmXan6GnvjqYmJfA+NNunhuE4TXMTG3ofArCcDlAe5rmiaz1mWnXK3UAlFIjBF6YAJkFQRRd1m4A+GH4Q4C+YZ6c8Wn1nvVrCgATENwBgvlnVowlpSA4t42cfz6BEuwZzNcrpW5rRN0atkFEPDa2CMDz5i2ALvL96Nut7vwgiL4LRpJh7rPVsbHFjaofNdYYwc4MegKASgDCpUq557Si80tBsJRAlyQoEgnC3o3ccKKhW8QopZ4j8AIk2NmCwUt9P7yKmVtmOxtmFr4fXp3Q+cyEExq920jDjTq+1AsXJ4xTi/wwWj08PCyz7vyRkREVhNEtIHwzGTW4qCDl6kbXl5rUQigMo2sYOCVh0ecF4fCs7sbl+/6OIHErgN0SuuE6JfMnElHDj49vSlglIpbSXURAUuJ30oxHfb98aPaSveAwkHgysfMZNyqZP7kZzm8aABMQxFK6Xwc46QcaBZC+MwjCa4aGhvLNdjwz9wZBdAmDbkOCbeQn4u9apdwFRBQ3zQ8ZMGCPH0Y3EHBEDcWfYS2OKxTyTzej7lEU7a41r2LgwzWY/k4l80cT0YZm2r/pmTURbfKkewzAtSzJ2oWEfsz3wwvquWegAbRb+X54Yaz5qdqczyuVzB/RbOdnIgK8NTEMwvDHAH2nxlu8AKbFnufek2Y9i2F4gGBcBeCDNVp8mXLdM4hIZ8HumXvpEgTBWQy6GIBTG0m4MY5zZw8MbPVKXR1f3LC941R/xMBXarxFlUBLlXJ/kiV7Z/KtWxiGn9aMm2D82nSSRgm4jgjnSSmHpzm0GyByzmbwGQBq7WZGWNPXCgV3bdZsndnXrqVSaQ6Ec1vCffwmNVwCXxxF8spZs6iSpODgIPe5briYQd9HknOCJhv4L1rHRxQKhZeyaOdMv3cfGhrK9/a5P51Y8jUdvcHgy+KxsSunWle3fv16T+RypxHozGlEoDeNe20UuWcmhc8CMDkvOJxB1yLJuT1bCCxgXCkELpdSvrHZkO7dWvMSBk5LPJ6frGECn6KU+n3WbdsyX95EUTQz1voXAH2+DrfbBPDvwLxsYiy6GKCjseVNqZNkoXc7QpzUCgdGtRQAbw4Vw7A8n8E/mm54TkFvgOkspfLXN2tatxa11IkhRMRKub/ScXUnjK+UycJYmgG+nsC7eZ67spWc33IR4G1yg3lMtAyMjzfJek9B68Vp7x5uAZiiW/Cj6ChiXAzg/Q2y2isMXOS57s+zMqPXsQC8BYQuP4pOIMYPUMPW9IZaz+AfelL+tB4bNVsA0vBQHcfxtcwjWACyExF6/ChaQBrngVDrkrMhBl9WieQVWZ7MsQC8MwjdYRgey0yng/AxQ6s8TcxXSCl/Q0Sj7WyftgfgrSqVynsIoRcyMB+TX+yMEvB7LWh5wXXv6xSbdBQAb6pcLm87FsfzAdp7Ik483uU4K/P5/OuwsrKysrKysrKysrKysrKysrKysmo7/Q/JeWVEI6BlbAAAAABJRU5ErkJggg==",
	gear = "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",
	layers = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAANI0lEQVR42u1dW5AU1Rn+/tPjAjt9mWUDIhWNaLACRkuN91IrZVLlpVbyAFa8JEaNJBZaxkJRWRZZ7jdjxQuWicZLlUhS4kPQKn1AK/FGLFQovKCSBBOUrKzLTPfpYZdlpv887EJGQHZ65vRO98z5Xnf3dO/5vz7nv/+AhoaGhoaGhoaGhoaGhoaGhoaGhoZGnYMa8Z/u6upKjxplTmXCDwGAGH/t7fWfHzduXF4ToI7BzE2u719PjPkAxh30468YfJ9jWQ8SUa8mQH0JXri+P5UYywCcMMSGfB4QFjqm+QQRFTQBki14cn1/GjEWATgp5NZ8xsRLHdP8IxEVNQEShpzv/5iYl4NxRpVLfciE+Y5priUi1gSIOTzPuyAALSbgIsVb9TYLdGRMc70mQAzhuu7ZIGMuwG0RP+pNQWi3LOs1TYAYQEo5mRmdDEwb1v+HsT4IxF0tLelNmgA1QDabPd4wUrMZ+CUAo1Z6JgFrAe6wbftTTYBhQM+ePcceVSjOZeAGAKmYvFaBgCf3pYyFrc3NOzQBojnqxwRAOxg3Axip4F/PE/DgwGmO2wBOK3jNPhAeFcASy7K6NQEUYNeuXWbTyJG3EKgdgK1gyX4CnjIM0ZlOp/87aDl8CxB3Mvg3Csn1cLG4b1lLS0tOE6AC7NzJzel0fjqI2wGMVbBkQMDzQVC8J5PJ/OsI10sHAzcqul52g/FQodB/f2trq6cJUI5WxXyU6/s3EKMTwDEKFbW5tm1/Us4f5HK5CUIY9yhUMPfHGR4goj5NgMMLfr+/fimAE1WZaszi7kwm/V6FesfJzJinzMRk7GCBRXGKM1AMBE9SyjaAFjFwqkJnzRzLsv6mYjHXdc8FxCIQfqTo/T4B0xLbTj9DREHDEmDQX78MjB8ootNGAhbatv1CFO/red4FDFoC4EI1BxQ+AGFBxrKeaygCeJ53PkCLGQMJGQqwlQnzhitgk/P9H1ORV4JwmqIl/86EORnLerWuCeD7/ilBwHMZuFLRF/9vJlpSi5Btic6yGMBEVToLINodJ72xrgggpZzEjPmqlCkGviCmlbadfpSI9tbaavG8/NUgdAI8QRURAoNmtZjm5kQTIJvt/Y5hFNoVmlM9DF4Zx7StIdLNKvZbMAdzHMfZligCSCnHMtNMBt8OYISK24NAqwqF/qWjR492EWN0dXWlRzY330qgewBkFCy5j4AnUyljQXNz8xexJoDnea2AmBWAbyNglIK32wPgcQEstixrFxIE13VHA+I2EGYCsBQs2U/AU0LQvaZpfhkrApT462cDcFSx3jDE/HQ6vRMJhpRyDDPdoS7OMHAaqoozVEUAZh7h+v4viLEAwNGq7r0gKM7OZDL/RB1h9+7e41KpwhyVcQYGr9jjWw+NH097hpUAzNzk+f5NYMwBMF6FDkXA80S417KsrahjDFpECxiYqugE3gnCYts0Hyei/sgJkMvlJkAY6wj4viL9+SUOjI5K/fVJRS6XP4NEcRFAl6mxHPEBguKUTCazPTICMHOTJ/3NACYpeOfXCdxu2/YbaGAodi9vtS3ztDAngQj3svmrqhY+4V0wXebY1kWNLnwAsG37Dce2LgLTZSC8W+VykwZlhEgIwMTVsPQjJkyzTfMsxzFfhsbX4Djmy7ZpnsWEaQA+qlyZCicjEe7jpVQVX/4OFMX2eqyuUWaTEzGKYjsIOyrf5nAyEuFW58qDFIxLSATveJ58Tko5SYv7UOvA8+RzJIJ3wLikchaFk1EoJbC7u9tqGjHyYwWmXxHgZ4JisbOlpeWzRhZ8Nps9XhhGJ0A/Q/Xxkp39e/u+N2bMGBmhGZg/k0TwItQ4fvrBeCyVEov3Z+g2CvL5/DGFQjAHhOkAmhQs+SUHoi2TSb8TqR9g0HRpDYDZAM1Q5fNnpocFghW2bffUudnXGkDcRcS3gtGswP7vBfgRASytZO+q8kQ1ctQvLOIaJVQSDGqkuH/oLzTmeQJKw8H1nPlTgeATkSkUSUJIPeX+VSD4ROUKRpoSlvTs39AWUgKzhWnYNiZB+f8VED2x9QLDlhaehAqgsKiHiqFhLwyJYw1gBcpu3dQM1qw0LA5VwKGvsjqsGq55cWgt+gCEdkrUcd+A2JSHR5BZfEgnkAqUu7rvHBK7BhFR1BYQ00NBUFieyWSy5fxJd3e3ddSIETNUt6URguaZptkVp/2ObYuYnj17vp0qFmeB8WuoiTNIAj2yb9/eJd907Jb46+8G0KLgmQWA13AQzAubrBlrAjDzKCnltQHE+YPX7ob+vr41Y8eO9SMwtb4LIeaDcRXCJrB8w20zaGodcC8z8wjPy9+sUg8B4U8IgnmO4/wjouvyakCcBwACwVuWZa2uJG4SmgBSyskB04uH8W8fsrEq4fv+KcWAFwGYosh03EHECwYIQPeCcKyiV11nCOowTfP9CCynIxCVtgviNsuyPoqMAMw8ypP5D48Y3BjcWMuynorCpnVd9xxALFbofFEkHbwCBHMcx3k7AsGnpJTXD01U2m5b6ZPDnAShCOB53k0MeqzMX98Gpnm2nf5zFF6tnJQXDwZczq2x6CPz1zOz8Lz8T0E8H2UGlgg83bbtx8t9Rqg79f93flmYCOJnpfQ3eZ53herNyVjWq45tnUfgKQRsqYHytIXAUxzbOi8K4Xued4WU/iYQP4sQUcWQMlKiVA1xMuJUBq1zPbkhJ+XFqte3bfsFyzJPB9M1ALYNg+y3gekayzJPjyIYlZPyYteTGxi0TmHMRA0BBIK3qnjWucR4xXXl+oF7XOHXSBQ4jrnGtszJBJ4Oxo4ImLyDwNNty5zsOOYa1dea67rnuK5cT4xXqrnWwspIvRIYe225erMxvtZNeCVQhPzSegVxG0AqnBpTigFvdqVc7bruRMUnwl7HMR/Y29d7IhM6AOQqOY2Z0LG3r/dExzEfUC1813UnulKuLga8WZXwBXFbWF9AxY4g1/dnEuNOqMlwjbTffi6XaxEiNau8tvADbeSDoLCyXNdxGEQw7yDHhPsc07x/WBxBpUiaz3yI4E7VwaNynl3LGIdyApTcY0cXmdsV+u19MH4XBIXfRhE127279zjDKNxYOjq2WEw9MXr0qP+oflY2m80IkboDhNsBmAqW3AvC7w2iJSqaRVEEx1tD9dv/JiQhz0E5AUru3Ibpt38Y/ShRmU6RhoMbod9+ieATmes4LPkA9dxvP+nZzsOaEFJv/fbrod6BarZxCe63X08VT7VMC09cv/16rHmMw8yg2FfR1nPVc5ymhsWujr4R+h7ELis4Dp00GqnzSWzTwmvRb78R5x1URIBsNpsxDGN6ADofAAR4A4AnbNv+SvULRtBNS4Jxf6l7uaenx06lmmaqJFuU3c8GAku4MQANpoXzW8Vi8bFK4iaVtol74TD39CEbqxKK++kBQA+Blw8oZXQ3gFYFa0ba/3AIonZxIK6ItE1cmY0iewi83PetVdUMMhhCI1fZb1+JDhvlvIOdO7nZNOUtZRA1dKPIUBlBTSNH/hxDdwltZdCKtOlvc6WcwcxNKjfDsqyttm1dyYE4E+CXYiD7lzgQZ9q2daVq4TNzkyvljLTpb2PQijJOqfGDMkIkBADTWSF+ezwYqzyZ/9h1/euY2VC5OZlM+j3Hti8n8IUAXq+B5F8n8IWObV+uOljDzIbr+td5Mv8xGKsQpjVvOBmFbBcPriACxxNA/LQn/S05Kacys9JjW3G//XIuzcjmHTAz5aSc6kl/C4ifrsQxFlZG4ZJCmar50iYTY63n+xtd179UtVxU9ds/AiKdd+C6/qWe728kxloAkyvmZ0gZ1eXIGGY2PC9/rRr3Mm0Ho9O206uj8NfXemRMpUOj/kLAKeqUqGiGRlU53ayqaVxlmNOqh0a9j6D4k0iHRpVsbMrz/V8lZWxcCDMqiWbsfqL+oZIsqYYaHDlEHyKlEzkPRl0NjgzpoaoEw+1KTbQruzqjRu3G6uHRB7T6BhoefZh7To+Pb8Tx8QejkQZJxH0wRE0IcJDmW5cpVUkZDFFTAhw4x+soqTKJSa01J0CJspjotOqkp7XXnABf28gEFVbUW2FLzQkweJTGvrSqnkvb4pQWHrviykYobo1dVnAcyqsbqbw9tmnhtWiw0IgNLmJLgP0oCeAo7UNU2guoEQZDJJYAJffxmABoB+NmhUJ6cFAbL6N7WFnoA+FRASyxLKs7CfuaGAIcdEyrbLOmApG2udMEOAyy2ezxhpGarVBRq0bB7LBt+9Mk7mNiCVByNUxmRqcyUy2EiRkE4q6WlvSmJO9f4glQ4qw5G2TMBbgt4ke9KQjtlmW9Vg/7VjcEOGDDRzdIomb+ek2ASogwEGdYDsYZVS71IRPmx3ViuSbAka5pZnJ9fxoxFgE4KeTWfMbES2vZv0cTQB0R9scZlgE4YYgN+TwgLIxjM0pNgOqJcKS0rf3++tilm2kCKMbBgxejHHypoaGhoaGhoaGhoaGhoaGhoaGhoaGhUWP8D5/97C88vy+EAAAAAElFTkSuQmCC",
	sliders = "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",
	moon = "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",
	eye = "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",
	layout = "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",
	globe = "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",
	users = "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",
	toggle = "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",
	bookmark = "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",
	sparkle = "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",
	key = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEaUlEQVR4nO2bzWteRRSHz02sUtsoSFuwSXGXjctW020F7VYptPix9W9wI8WNtbrTbvxYCDVQLEasC8GFuharO4W6MI1tLdgobbXQguZxcwIhJu+ZuTP3nbn3PQ9kk5l3zpnfuXfumXPnijiO4ziOEwwwDywBt/VvCZgv7ddEACwAN/k/f3oQOmaE+OsslfZxsASID3CrtJ+DJFB8D0AXRIjvS1BuIsX3h3BOgIMqagg3gYXSPg8GF78gLn5BXPyCuPgFcfEL4uIXJDLPd/Fz4uIXxMUvSG3iT3U5eG2omF+KyMOlfZk4Iq98X4JykiC+ByGVyDzfCsLh0vPpFRnF9yDE0iLbqSYz6j1tUs3a0tPekiKkv4JMJMdV7C/hW5JzCRnnMZRB7IRz73CbpvlWRI6KiJ/zsehyh+tHEQ3GscP1w7jbkEH8mCD4cfSN+A63IB3ucIssKU2XgwNTIrIgIkdE5KCIzIvIrIjs1i5/i8hvInJJRL4Xka9E5Lumada2GS8m27mlmYxE/ObTpmmOhc+wUoADwGngaovl4Ir+dm7TmOPY4fY77QT2AO8B91oIv5l7wLs65rh2uP0NAPAC8EcG4bcS9E5E35Qdbv/yemAH8H4msVMIqlAOKq8HHgS+KCD2ZqLKw4PI6/XK7534g6FPy87g0AduDL8Ap4Cngf169+wAZvV/bwDLkWPemVTx90ZkO8vAcd2QWeNOASeAy4FjrwK7rXEHh+b5IZwFdrUYfwb4LNDGyW5mWSm6ww3ZZL0FtC5z6N3wQYCd28C+vLOsGC0RWJxNEX+DrSngQoC9U3lmVznAdEBtZ7nNsjPC5gxwzbD5a8gzpvcAhwOuxuMd2H05wO6Tue2Oi5gr5ymjfVlEPkn0Zys+FJEVo4/lW7XEBOCQ0X5uuzp+Ck3T/CMiHxvdLN+qJSYAVq3km0RfRvG10d6vOs4GYgLwqNH+U6Ivo/jRaLd8q5aYAFi7ztVEX0Zxw2if6dB2pww/faucmAD8ZbTvSfRlFHuNdsu3aokJwHWj/fFEX1LGtnyrlpgA/Gy0H0n0ZRRWnn+pQ9udEhOAi0b7812UBIBpETlhdLN86z/6MtvCEqqN3ZcC7D6R2251aHXyiiHEZSBbSgg8pMW2Uaz0uRgX7LiWGRaNbo+JyEc5BNExFkXkgNF1sYsSSJUAc4EvZN5OCYLebe8E2LkLzOadZeXoccEQLrRZjnTZ+TzQxpluZlkxelZzNVCga1rPvy9g3GngxYDnzDq/A4+MZ9aVARwD1gKFQh+Up4FndBm7H3hA3zEfBd7UPqH8CzxbWoeiAK9FCJabV0vPvzhAA5wrIP5Sjpf+gwDYCZwfo/jngZ2l510Veie8outyV6zpM6S3G67OAZ4Drncg/o2Jf+CGAuwCTuqJtVTuAmcmNtVMAdinp6GtOs5WrACvA/tLz2McjOMz1UNaz1//THVu02eqV/Vdw0X9TPWHiantOI7jOI7jOI7jOI7jOI7jOI7jOM7g+Q+d/nW9B3l4sQAAAABJRU5ErkJggg==",
	move = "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",
	plane = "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",
	arrowup = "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",
	ghost = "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",
	camera = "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",
	knife = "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",
	pulse = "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",
	headset = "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",
	code = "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",
	players = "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",
	preset_soft = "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",
	preset_medium = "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",
	preset_high = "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",
	preset_extreme = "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",
	sidebar_atlas = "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",
}
ICON_DATA.fab_sparkles = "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"
ICON_DATA.themes = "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"
ICON_DATA.mascot = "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jkjsY48+5nBrFyxY4LTguKZlYWEhcqHczA903bp1zoDr+uuvd1IFLiBbUFCAe/bswVgshol4AseNG+fo5mSoTFC/34+aplEAoFlZWXTevHnU1g/qSGlaQlhTU+O0JjmJPZVK0erqamxoaMBYLEbj7XFMp9KZRbJj9LfeeiuWlpbyfJoCALWjutO54YUpN2hFUfD666/H+++/Hz0eD06ePJk2Nzc7yhqZBfGFF16I8XgcGxsbceTIkVSSJMoFcDOHYn6/H7OyslCSJHzvvfccB1i7di3KspwkhLQUFxezDz74wEwmk06NxhjDq6++GletWoV2cDB69+7NAGA7XxRy0t4ANstq8+TJkxljzHjhhRec6M/lQEKhEB45cgQppXjs6DHKCztCCN52223O5HXZsmWOBIjX68VAIIBZWVlO+45/4A899BAmEh1k+/r6emxsbMTzzjsPCSEYCAQcI1q8eLEz5KqpqcExY8Y4vFrbkXidQX0+H+VRNxgM4ty5c/GLL75wbi8+qeWpEJ/YZqY1JjWxoaEBN27ciL/61a9w2LBhKMuyM/jj3apvUmrg701VVTz33HPxk08+werqahw/fjz26tULI5EInTdvnqN6wUnsJSUluG/fPozFYphKpfAXv/jFCbcdT/u4GgS/Db788ktEREyn0vThhx9mAFA/evTos1RVPZCVlcW2bdtmMsasaDTaMYxracaysjJsbm5Gxhi99tprLQConTlzZvbJOhUWAABOPfXUngDQtnTpUosxRidNmoQAgNOnT8d4PI5tbW38oeFnn31mlJSUMFEUMSsriwIAnTdvnmNkmzZtooqi0EAgwHPYEyTCAQAvu+wy5CoKoVAIDx48iHv37sVwOIyXX365E+VFUcQBAwY4RssYw2PHjmHPnj3R6/Vijx490OfzUVmWeXpFeafFrhEwKysL586di5WVlU5nJzOtSaVSWFNTg2vXrsWbb74ZzzrzLOzSpQuKosjJ6jSjD+/UKZlDKm74nED/xhtvoGmayBjDF198EfPz87GyspJ3tajf73duCwDIjMoYj8dx8eLFjuqe3+93jD4YDGJOTg4VRZEOGTIEW1tbecvWvOOOOxgA7CwqKlqZm5t73O12f+x2u9l7773nCBuEWkIYCoUwHA7zW8MQRZF17dp14Z133imcjHWAaJM0fqWqKjt06JC+e/duVBQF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"

ICON_DATA.home_nav_atlas = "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u5yF5JB+RERfOAB0cZl5BVRh5s8hVZaPQ3LT5kOKPS5Cprt8DVP57dLS+38CElY/D0miP6fGYI0yAvNrgLpWgr0sA1JJYYkKqK4IjEe5BZZp1AAMyyRNIGkxdQZSNfoFgC+J6HPfFS3ZVx8y82VIPtVlCBu4GUluYNEwTXaNC4aZKaE6J20ISf/XD9RQv+F3e9rylq7LCKRn68II5AXgxClnvlLn/MZ5gI1GbyxgrERn3X4+ZXx+WtuYQopzeE7B329uZ89ID225zGkJIwbDfx30zfr9fwJJUvh6SBPl0Lx9JSRXczoSM3eNhHCC4s5TUXhdPfrTCkJ6DKi4qcDvGIRhPuIVozO6p55WYPEIpAXUenUsrIQWPoTqFjJAMu7zMCQ09ykR/dLvbEvX6D5IKs6PIOHg5aiuiG/bS68DSOO+pTb3dFKdxLOQ9nTvKQA86gDQxcVlLhuEuyA5geuQjHLcBGCL/m45Zm9WZlxdWO+5FyEhwkMKGq5D2KZQOXpDgeFxZ/xmbT/dCykMeRTCMNtZ8T0ZjsItSLj3hK7lHgCfENEHfkdnbJ2+B4nEPIMkHaQbcUlo9bIPwvy9TUR/vN0X5QDQxcWlXRmCdQoAt0BYnJWQFj6DCrBC3l0AWz36u5kYAzaBpAntOCR8dUPB3xEIU7QPwEkiOqDfYSOAAhEd8xW9bfvoW5Cq/wcA3AlJ+ViH6ikSw5CQ3GEIM7MbwB4i+szv4Kys0T2QoryHFQSuRFIlG3CKbfhssUujP2ud8fhnWhFIJeM6gsTRAtb9FfTEFxBG+Z12uPcOAF1cXNrZOGyEjFcL83WXQnKG+iAtVfqRjHccgISR5utzBpGwcPUmuwRFH1ozhHFuNyC5YCOQStAJ/XfoE3lOFfvuAPxc2nIfPa1A8F4FglshBQhjuoZfK/j7goj+4nfstgHBexWgL0Iybi/u7ZcG3CwAA7KLQVDj/FvgV6/vH2cAv5D6ESaYjKmeOArgaLulfjgAdHFx6SQjsUUNQ68BgeHnoBqOhRCmcB4ShtCCQAv4AGH17Gi60M9vCFK4cR0SHhzR544oOBwioq99VTpq/wRG8CEIC3gLEvL9kIje9TvUFmu0Wc9vGgCkDECGDMCXVQxCNQBg2r/rNYAOE41K5hFmhl8hon3teK8dALq4uHSbAblbQWA/qqc4FCPQZ718CwAZwgDeAnBVK5ddumuPPK/OwjCAMz7Jw8XFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXFxcXl9sn/H7Mo03/sytSuAAAAAElFTkSuQmCC"

-- decodifica base64 (para gravar os ícones como arquivo)
local function b64decode(data)
	local map = {}
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, #chars do
		map[string.byte(chars, i)] = i - 1
	end
	local out, buf, bits = {}, 0, 0
	for i = 1, #data do
		local v = map[string.byte(data, i)]
		if v then
			buf = buf * 64 + v
			bits += 6
			if bits >= 8 then
				bits -= 8
				local byte = math.floor(buf / 2 ^ bits) % 256
				out[#out + 1] = string.char(byte)
				buf = buf % 2 ^ bits
			end
		end
	end
	return table.concat(out)
end

-- grava os ícones e devolve o "content id" de cada um (só com executor)
Ext.iconIds = {}
function Ext.loadIcons()
	if not (Env.getcustomasset and Env.writefile) then
		return 0
	end
	pcall(Env.makefolder or function() end, "SillyOptimizer")
	pcall(Env.makefolder or function() end, "SillyOptimizer/icons")
	local cacheBump = { home = true, wifi = true, server = true, shield = true, gear = true, layers = true, sliders = true, moon = true, eye = true, layout = true, globe = true, users = true, toggle = true, bookmark = true, sparkle = true, knife = true, pulse = true, headset = true, code = true, players = true, themes = true, preset_soft = true, preset_medium = true, preset_high = true, preset_extreme = true, sidebar_atlas = true, home_nav_atlas = true, fab_sparkles = true }
	local n = 0
	for name, data in pairs(ICON_DATA) do
		local presetIconNames = { preset_soft = true, preset_medium = true, preset_high = true, preset_extreme = true }
		local assetVersion = name == "mascot" and "v9" or (name == "sidebar_atlas" and "v8" or (name == "themes" and "v6" or (name == "home_nav_atlas" and "v2" or (presetIconNames[name] and "v4" or (cacheBump[name] and "v3" or "v2")))))
		local path = "SillyOptimizer/icons/" .. name .. "_" .. assetVersion .. ".png"
		local okExist, exists = pcall(Env.isfile or function()
			return false
		end, path)
		if not (okExist and exists) then
			pcall(Env.writefile, path, b64decode(data))
		end
		local ok, id = pcall(Env.getcustomasset, path)
		if ok and type(id) == "string" and id ~= "" then
			Ext.iconIds[name] = id
			n += 1
			-- Remove obsolete generated copies only after the replacement asset loads.
			if Env.delfile then
				if name == "mascot" then
					for _, v in ipairs({ "v8", "v7", "v6", "v5", "v4", "v3" }) do
						pcall(Env.delfile, "SillyOptimizer/icons/mascot_" .. v .. ".png")
					end
				elseif name == "themes" then
					for _, v in ipairs({ "v4", "v3", "v2" }) do
						pcall(Env.delfile, "SillyOptimizer/icons/themes_" .. v .. ".png")
					end
				elseif name == "sidebar_atlas" then
					for _, oldVersion in ipairs({ "v7", "v6", "v5" }) do
						pcall(Env.delfile, "SillyOptimizer/icons/sidebar_atlas_" .. oldVersion .. ".png")
					end
				elseif name == "home_nav_atlas" then
					pcall(Env.delfile, "SillyOptimizer/icons/home_nav_atlas_v1.png")
				elseif cacheBump[name] then
					pcall(Env.delfile, "SillyOptimizer/icons/" .. name .. "_v2.png")
				end
			end
		end
	end
	return n
end


-- roda um bloco em função própria (compiladores de executor têm limite de registradores)
function Ext.run(f)
	return f()
end

--------------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------------
local function applyResponsiveTextMetrics(class, props)
	if not Env.touch or not props or (class ~= "TextLabel" and class ~= "TextButton" and class ~= "TextBox") then
		return props
	end
	if type(props.TextSize) ~= "number" then
		return props
	end
	local scaled = table.clone(props)
	local originalSize = scaled.TextSize
	local factor = originalSize <= 16 and 1.25 or (originalSize <= 23 and 1.05 or 1)
	scaled.TextSize = math.max(10, math.floor(originalSize * factor + 0.5))
	-- Reserve line height for the larger touch typography; controls keep their original hitboxes.
	if typeof(scaled.Size) == "UDim2" and scaled.Size.Y.Scale == 0 and scaled.Size.Y.Offset >= 12 and scaled.Size.Y.Offset <= 24 then
		local size = scaled.Size
		scaled.Size = UDim2.new(size.X.Scale, size.X.Offset, size.Y.Scale, math.ceil(size.Y.Offset * 1.18))
	end
	return scaled
end

local function make(class, props, children)
	if class == "CanvasGroup" and Env.lite then
		class = "Frame"
		if props then
			props.GroupTransparency = nil
			props.ClipsDescendants = true
		end
	end
	props = applyResponsiveTextMetrics(class, props)
	local inst = Instance.new(class)
	local parent
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			else
				inst[k] = v
			end
		end
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(r)
	local radius = r == "full" and 0 or math.max(3, math.floor((tonumber(r) or 10) * 1.18 + 1.5))
	return make("UICorner", { CornerRadius = r == "full" and UDim.new(0.5, 0) or UDim.new(0, radius) })
end

local function stroke(color, thickness, transparency)
	return make("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function pad(l, t, r, b)
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r or l),
		PaddingBottom = UDim.new(0, b or t),
	})
end

local function list(dir, gap, halign, valign)
	return make("UIListLayout", {
		FillDirection = dir or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign or Enum.VerticalAlignment.Top,
	})
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	props.Font = props.Font or F.Reg
	props.TextColor3 = props.TextColor3 or C.Text
	props.TextSize = props.TextSize or 14
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.Text = T(props.Text)
	return make("TextLabel", props)
end

-- Atlas único extraído da arte aprovada: ícones sólidos, arredondados e tintáveis pelo tema.
-- Cada célula mede 128x128; o atlas é carregado uma única vez pelo executor.
local UI_ATLAS_INDEX = {
	home = 0, players = 1, themes = 2, brush = 2, gear = 3, config = 3,
	optimize = 4, gauge = 4, visual = 5, eye = 5, audio = 6, speaker = 6,
	server = 7, protect = 8, shield = 8, lock = 8, custom = 9, code = 9,
	pulse = 10, wifi = 11, shieldcheck = 12, layout = 13, panel = 13,
	moon = 14, users = 15, people = 15, friends = 15, group = 15, sparkle = 16, spark = 16, target = 16, wand = 16,
	presets = 25, tweaks = 26, network = 27, farm = 28,
	alert = 17, lightning = 18, headset = 19, globe = 20, knife = 21,
	layers = 22, sliders = 23, bookmark = 24, card = 24, battery = 10, wave = 6, key = 8,
}
local function atlasIcon(parent, index, size, color)
	local id = Ext.iconIds.sidebar_atlas
	if not id or index == nil then return nil, false end
	return make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Image = id,
		ImageColor3 = color,
		ImageRectOffset = Vector2.new((index % 5) * 128, math.floor(index / 5) * 128),
		ImageRectSize = Vector2.new(128, 128),
		ScaleType = Enum.ScaleType.Fit,
		Parent = parent,
	}), true
end
Ext.atlasIcon = atlasIcon

-- Atlas exclusivo dos quatro símbolos da navegação superior da Home.
-- Os desenhos vêm recortados diretamente da referência aprovada pelo usuário.
local function homeNavAtlasIcon(parent, index, size, color)
	local id = Ext.iconIds.home_nav_atlas
	if not id or index == nil then return nil, false end
	return make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Image = id,
		ImageColor3 = color,
		ImageRectOffset = Vector2.new((index % 5) * 128, math.floor(index / 5) * 128),
		ImageRectSize = Vector2.new(128, 128),
		ScaleType = Enum.ScaleType.Fit,
		Parent = parent,
	}), true
end
Ext.homeNavAtlasIcon = homeNavAtlasIcon

-- Símbolos aprovados da navegação Home reaproveitados nos mesmos contextos
-- semânticos: casa, pessoas, pincel/temas e engrenagem/configurações.
local HOME_NAV_REUSE = {
	home = 0,
	players = 1, people = 1, users = 1, friends = 1, group = 1,
	brush = 2, themes = 2,
	gear = 3, config = 3,
}

function Ext.icon(parent, name, size, color)
	local sharedIndex = HOME_NAV_REUSE[name]
	if sharedIndex ~= nil then
		local image, ok = homeNavAtlasIcon(parent, sharedIndex, size, color)
		if ok then return image, true end
	end
	local atlasIndex = UI_ATLAS_INDEX[name]
	if atlasIndex ~= nil then
		local image, ok = atlasIcon(parent, atlasIndex, size, color)
		if ok then return image, true end
	end
	local id = Ext.iconIds[name]
	if id then
		return make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = color,
			ScaleType = Enum.ScaleType.Fit,
			Parent = parent,
		}), true
	end
	return nil, false
end

local SIDE_REFERENCE_INDEX = {
	optimize = 4, visual = 5, audio = 6, server = 7, protect = 8, custom = 9,
}
function Ext.sidebarIcon(parent, groupId, size, color)
	-- Home reutiliza a casa da navegação superior; as outras seis categorias
	-- usam os pictogramas aprovados da referência lateral.
	local index = groupId == "home" and 0 or SIDE_REFERENCE_INDEX[groupId]
	if index ~= nil then
		local image, ok = homeNavAtlasIcon(parent, index, size, color)
		if ok then return image, true end
	end
	-- Fallback legado para ambientes em que o asset local não pôde ser carregado.
	local fallback = ({ optimize = UI_ATLAS_INDEX.optimize, visual = UI_ATLAS_INDEX.visual,
		audio = UI_ATLAS_INDEX.audio, server = UI_ATLAS_INDEX.server,
		protect = UI_ATLAS_INDEX.protect, custom = UI_ATLAS_INDEX.custom })[groupId]
	return atlasIcon(parent, fallback or UI_ATLAS_INDEX.home, size, color)
end

local function tween(inst, t, props, style, dir)
	if props.GroupTransparency ~= nil and not inst:IsA("CanvasGroup") then
		props = table.clone(props)
		props.GroupTransparency = nil
		if next(props) == nil then
			return nil
		end
	end
	if Prefs.reduceMotion then
		t = 0
	end
	if t <= 0 then
		for k, v in pairs(props) do
			inst[k] = v
		end
		return nil
	end
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or EASE.Quint, dir or DIR.Out), props)
	tw:Play()
	return tw
end

local function isPress(input)
	local t = input.UserInputType
	return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function fmtNum(n)
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return out
end

local function formatDuration(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

-- brilho de 4 pontas desenhado com frames (nítido em qualquer tela, sem emoji)
G.SPARKLE_FADE = NumberSequence.new({ NSK(0, 1), NSK(0.5, 0), NSK(1, 1) })
local function sparkleShape(parent, size, color)
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local thick = math.max(2, math.floor(size * 0.16 + 0.5))
	for _, rot in ipairs({ 0, 90 }) do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, thick, 1, 0),
			Rotation = rot,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = holder,
		}, { corner("full"), make("UIGradient", { Rotation = 90, Transparency = G.SPARKLE_FADE }) })
	end
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(thick + 2, thick + 2),
		Rotation = 45,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = holder,
	}, { corner(2) })
	return holder
end

-- brilho que aparece, gira, sobe um pouco e some
local function twinkle(parent, pos, opts)
	if Prefs.reduceMotion or Destroyed or not parent.Parent then
		return
	end
	opts = opts or {}
	local life = opts.life or (0.7 + math.random() * 0.6)
	local s = sparkleShape(parent, opts.size or math.random(8, 18), opts.color or G.PASTELS[math.random(#G.PASTELS)])
	s.Position = pos
	local sc = make("UIScale", { Scale = 0, Parent = s })
	TweenService:Create(sc, TweenInfo.new(life * 0.45, EASE.Back, DIR.Out), { Scale = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(life, EASE.Linear), {
		Rotation = 90,
		Position = pos - UDim2.fromOffset(0, opts.rise or 14),
	}):Play()
	task.delay(life * 0.5, function()
		if s.Parent then
			TweenService:Create(sc, TweenInfo.new(life * 0.5, EASE.Quad, DIR.In), { Scale = 0 }):Play()
		end
	end)
	task.delay(life + 0.05, function()
		s:Destroy()
	end)
end

local function burst(parent, center, count, spread)
	for _ = 1, count do
		local a = math.random() * math.pi * 2
		local r = (spread or 40) * (0.4 + math.random() * 0.6)
		twinkle(parent, center + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r), {
			size = math.random(8, 16),
			life = 0.6 + math.random() * 0.4,
		})
	end
end

local function brandTile(parent, size, radius, markSize)
	local tile = make("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner(radius) })
	local grad = make("UIGradient", { Rotation = 45, Color = G.BRAND, Parent = tile })
	local mark = sparkleShape(tile, markSize, C.Ink)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	-- Segundo brilho menor: mantém a identidade Sparkles sem transformar a marca em uma letra.
	local sideSpark = sparkleShape(tile, math.max(8, math.floor(markSize * 0.42)), C.Ink)
	sideSpark.Position = UDim2.new(0.77, 0, 0.25, 0)
	return tile, mark, grad
end

--------------------------------------------------------------------------
-- GUI RAIZ
--------------------------------------------------------------------------
local function mount(g)
	g:SetAttribute("SillyOptimizer", true)
	local function try(parent)
		if typeof(parent) ~= "Instance" then
			return false
		end
		local ok = pcall(function()
			g.Parent = parent
		end)
		return ok and g.Parent == parent
	end
	if Env.gethui then
		local ok, ui = pcall(Env.gethui)
		if ok and typeof(ui) == "Instance" then
			-- alguns executores devolvem uma ScreenGui: ScreenGui dentro de ScreenGui não aparece
			if ui:IsA("LayerCollector") and ui.Parent then
				ui = ui.Parent
			end
			if try(ui) then
				return
			end
		end
	end
	if not Env.studio then
		local okCore, core = pcall(function()
			return game:GetService("CoreGui")
		end)
		if okCore and try(core) then
			return
		end
	end
	g.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local Gui = make("ScreenGui", {
	Name = "SillyOptimizer",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 1000,
})
mount(Gui)
G.InputShield = make("TextButton", {
	Name = "SillyOptimizerInputShield", Text = "", AutoButtonColor = false,
	Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
	BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Selectable = false,
	Modal = true, Visible = false, ZIndex = 1, Parent = Gui,
})
G.GlassDimmer = make("Frame", {
	Name = "LiquidGlassBackdropTint", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = rgb(3, 3, 4), BackgroundTransparency = 1, BorderSizePixel = 0,
	Active = false, Selectable = false, Visible = false, ZIndex = 1, Parent = Gui,
}, { corner(22) })
G.GlassDimmer:SetAttribute("SillyGlassLayer", true)
G.GlassDimmer:SetAttribute("SillyFx", true)
local function colorDistance(a, b)
	if typeof(a) ~= "Color3" or typeof(b) ~= "Color3" then return math.huge end
	local r, g, bl = a.R - b.R, a.G - b.G, a.B - b.B
	return math.sqrt(r * r + g * g + bl * bl)
end

local function glassRoleTransparency(color)
	if typeof(color) ~= "Color3" then return nil end
	local roles = {
		-- Transparência maior deixa aparecer mais do cenário através do vidro escurecido.
		{ color = C.Bg, alpha = 0.38 },
		{ color = C.Side, alpha = 0.44 },
		{ color = C.Surface, alpha = 0.51 },
		{ color = C.Surface2, alpha = 0.59 },
	}
	local best, alpha = math.huge, nil
	for _, role in ipairs(roles) do
		local distance = colorDistance(color, role.color)
		if distance < best then best, alpha = distance, role.alpha end
	end
	-- Inclui painéis escuros interpolados (ex.: botões levemente coloridos),
	-- mas deixa fundos de acento, avisos e badges intactos.
	return best <= 0.19 and alpha or nil
end

local function applyGlassAppearance(instance)
	if Prefs.theme ~= "glass" or instance:GetAttribute("SillyGlassLayer") then return end
	if instance:IsA("GuiObject") and instance.BackgroundTransparency < 0.99 then
		local alpha = glassRoleTransparency(instance.BackgroundColor3)
		if alpha then
			instance.BackgroundTransparency = alpha
		end
	elseif instance:IsA("UIStroke") then
		-- Filetes estruturais em cinza quente; bordas de seleção/acento continuam coloridas.
		local structural = colorDistance(instance.Color, C.Stroke) <= 0.14
			or colorDistance(instance.Color, C.Off) <= 0.10
		if structural then
			instance.Color = rgb(132, 123, 110)
			instance.Transparency = math.max(instance.Transparency, 0.34)
		else
			instance.Transparency = math.max(instance.Transparency, 0.18)
		end
	end
end

local function registerThemeObject(instance)
	if instance:IsA("GuiObject") or instance:IsA("UIStroke") then
		applyGlassAppearance(instance)
	end
end
for _, descendant in ipairs(Gui:GetDescendants()) do
	registerThemeObject(descendant)
end
track(Gui.DescendantAdded:Connect(registerThemeObject))

-- Vidro fumê localizado na janela. Não ativa BlurEffect global porque o Roblox não oferece
-- blur seletivo para o fundo de ScreenGui; o efeito global desfocaria também o restante da tela.
local function syncLiquidGlass(shouldBeActive)
	local active = Prefs.theme == "glass" and shouldBeActive == true and not Destroyed
	G.LiquidGlassSerial = (G.LiquidGlassSerial or 0) + 1
	local serial = G.LiquidGlassSerial
	if G.LiquidGlassDimmerTween then
		pcall(function() G.LiquidGlassDimmerTween:Cancel() end)
		G.LiquidGlassDimmerTween = nil
	end
	-- Remove uma instância de blur global deixada por versões 8.5/8.6.
	local oldBlur = Lighting:FindFirstChild("SillyOptimizerLiquidGlassBlur")
	if oldBlur then pcall(function() oldBlur:Destroy() end) end
	if active then
		if G.GlassDimmer then
			G.GlassDimmer.Visible = true
			G.GlassDimmer.BackgroundTransparency = 1
			pcall(function()
				G.LiquidGlassDimmerTween = TweenService:Create(G.GlassDimmer, TweenInfo.new(0.30, EASE.Quad, DIR.Out), { BackgroundTransparency = 0.56 })
				G.LiquidGlassDimmerTween:Play()
			end)
		end
		if G.GlassSheen then G.GlassSheen.Visible = true end
	else
		if G.GlassDimmer then
			pcall(function()
				G.LiquidGlassDimmerTween = TweenService:Create(G.GlassDimmer, TweenInfo.new(0.24, EASE.Quad, DIR.Out), { BackgroundTransparency = 1 })
				G.LiquidGlassDimmerTween:Play()
			end)
		end
		if G.GlassSheen then G.GlassSheen.Visible = false end
		task.delay(0.28, function()
			if G.LiquidGlassSerial == serial and G.GlassDimmer and (Prefs.theme ~= "glass" or not G.isOpen or Destroyed) then
				G.GlassDimmer.Visible = false
			end
		end)
	end
end
-- se o lugar escolhido não desenha a interface, usa o PlayerGui
RunService.Heartbeat:Wait()
if Gui.AbsoluteSize.X < 2 and Gui.Parent ~= LocalPlayer:FindFirstChildOfClass("PlayerGui") then
	pcall(function()
		Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end)
end

G.TopInset = 58
pcall(function()
	G.TopInset = math.max(36, (GuiService:GetGuiInset()).Y)
end)

local function viewportSize()
	local s = Gui.AbsoluteSize
	if s.X > 10 and s.Y > 10 then
		return s
	end
	local cam = Workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

-- mantém um objeto (filho direto do Gui) dentro da tela
local function clampInside(obj, keep)
	local gs = viewportSize()
	local rel = obj.AbsolutePosition - Gui.AbsolutePosition
	local size = obj.AbsoluteSize
	local minX, maxX, minY, maxY
	if keep then
		minX, maxX = keep - size.X, gs.X - keep
		minY, maxY = 0, gs.Y - keep
	else
		minX, maxX = 8, gs.X - size.X - 8
		minY, maxY = 8, gs.Y - size.Y - 8
	end
	local nx = math.clamp(rel.X, minX, math.max(minX, maxX))
	local ny = math.clamp(rel.Y, minY, math.max(minY, maxY))
	local dx, dy = nx - rel.X, ny - rel.Y
	if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
		tween(obj, 0.35, { Position = obj.Position + UDim2.fromOffset(dx, dy) })
	end
end

-- arrastar que funciona com mouse e toque (sem vazar conexões)
-- onde cada toque começou (para não "pegar" o HUD quando o dedo passa por cima)
G.TouchStarts = setmetatable({}, { __mode = "k" })
track(UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		G.TouchStarts[input] = Vector2.new(input.Position.X, input.Position.Y)
	end
end))
local function startedInside(gui, input)
	local p = G.TouchStarts[input]
	if not p then
		return input.UserInputState == Enum.UserInputState.Begin
	end
	local a, s = gui.AbsolutePosition, gui.AbsoluteSize
	local x, y = p.X, p.Y
	local pad = 6
	local function inside(yy)
		return x >= a.X - pad and x <= a.X + s.X + pad and yy >= a.Y - pad and yy <= a.Y + s.Y + pad
	end
	-- a posição do toque pode vir com ou sem a barra do topo, aceita as duas
	return inside(y) or inside(y - G.TopInset) or inside(y + G.TopInset)
end
local function makeDraggable(handle, target, onRelease)
	local dragInput, startPos, startInput, moved, checked
	handle.InputBegan:Connect(function(input)
		if dragInput or not isPress(input) then
			return
		end
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		dragInput, moved, checked = input, false, input.UserInputType ~= Enum.UserInputType.Touch
		startInput, startPos = input.Position, target.Position
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragInput then
			return
		end
		local isTouch = dragInput.UserInputType == Enum.UserInputType.Touch
		if (isTouch and input == dragInput) or (not isTouch and input.UserInputType == Enum.UserInputType.MouseMovement) then
			if not checked then
				checked = true
				if not startedInside(handle, dragInput) then
					dragInput = nil -- o dedo veio de fora (câmera): ignora
					return
				end
			end
			local delta = input.Position - startInput
			if not moved and delta.Magnitude > 6 then
				moved = true
			end
			if moved then
				target.Position = startPos + UDim2.fromOffset(delta.X, delta.Y)
			end
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if not dragInput then
			return
		end
		local same
		if dragInput.UserInputType == Enum.UserInputType.Touch then
			same = input == dragInput
		else
			same = input.UserInputType == dragInput.UserInputType
		end
		if same then
			dragInput = nil
			if onRelease then
				onRelease(moved)
			end
		end
	end))
end

local destroyAll -- definido no fim
local setOpen -- definido após os controles do botão flutuante
-- registro provisório: se o script for executado de novo durante o carregamento,
-- esta instância para e se limpa no fim do carregamento
_G.__SillyOptimizer = {
	Destroy = function()
		if destroyAll then
			destroyAll()
		else
			Destroyed = true
		end
	end,
}
-- usado pelo xpcall lá no fim, se algo quebrar no meio do carregamento
SillyAbort = function()
	if destroyAll then
		destroyAll()
	else
		Destroyed = true
		pcall(function()
			Gui:Destroy()
		end)
	end
end

--------------------------------------------------------------------------
-- TELA DE CARREGAMENTO
--------------------------------------------------------------------------
local Splash = {}
Ext.run(function()
	local overlay = make("Frame", {
		Name = "Splash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Black,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 50,
		Parent = Gui,
	})
	local card = make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 270),
		BackgroundColor3 = C.Bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = overlay,
	}, { corner(26), stroke(C.Stroke, 1, 0) })
	local cardScale = make("UIScale", { Scale = 0.9, Parent = card })
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 170),
		BackgroundColor3 = C.Salmon,
		BorderSizePixel = 0,
		Parent = card,
	}, { make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }) })

	local sparkArea = make("Frame", {
		Size = UDim2.new(1, 0, 0, 150),
		BackgroundTransparency = 1,
		Parent = card,
	})
	local logo, logoMark, logoGrad = brandTile(card, 76, 22, 42)
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Position = UDim2.new(0.5, 0, 0, 38)
	local logoScale = make("UIScale", { Scale = 0.5, Parent = logo })

	text({
		Text = "Silly Optimizer",
		Font = F.Heavy,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 132),
		Size = UDim2.new(1, -40, 0, 26),
		Parent = card,
	})
	local status = text({
		Text = "Preparando…",
		TextSize = 13,
		TextColor3 = C.Sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 162),
		Size = UDim2.new(1, -40, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = card,
	})
	local track_ = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 200),
		Size = UDim2.new(1, -64, 0, 6),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner("full") })
	local fill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = track_,
	}, { corner("full"), make("UIGradient", { Color = G.BRAND }) })
	local shine = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Parent = fill,
	}, { corner("full") })
	local shineGrad = make("UIGradient", {
		Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.4, 1), NSK(0.5, 0.45), NSK(0.6, 1), NSK(1, 1) }),
		Offset = Vector2.new(-1, 0),
		Parent = shine,
	})
	local pct = text({
		Text = "0%",
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -32, 0, 214),
		Size = UDim2.fromOffset(60, 14),
		Parent = card,
	})
	text({
		Text = "v" .. VERSION,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = C.Dim,
		Position = UDim2.fromOffset(32, 214),
		Size = UDim2.fromOffset(60, 14),
		Parent = card,
	})

	local alive = true
	local loops = {}

	function Splash.start()
		TweenService:Create(overlay, TweenInfo.new(0.35), { BackgroundTransparency = 0.45 }):Play()
		if card:IsA("CanvasGroup") then
			TweenService:Create(card, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
		end
		TweenService:Create(cardScale, TweenInfo.new(0.5, EASE.Back), { Scale = 1 }):Play()
		TweenService:Create(logoScale, TweenInfo.new(0.7, EASE.Back), { Scale = 1 }):Play()
		local spin = TweenService:Create(logoGrad, TweenInfo.new(2.4, EASE.Linear, DIR.InOut, -1), { Rotation = 405 })
		spin:Play()
		local sweep = TweenService:Create(shineGrad, TweenInfo.new(1.1, EASE.Sine, DIR.InOut, -1), { Offset = Vector2.new(1, 0) })
		sweep:Play()
		local breathe = TweenService:Create(logoMark, TweenInfo.new(1.2, EASE.Sine, DIR.InOut, -1, true), { Rotation = 45 })
		breathe:Play()
		loops = { spin, sweep, breathe }
		task.spawn(function()
			while alive and not Destroyed do
				twinkle(sparkArea, UDim2.fromOffset(math.random(30, 270), math.random(24, 140)), {})
				task.wait(0.08)
			end
		end)
	end

	function Splash.step(msg, p)
		if Destroyed then
			return
		end
		status.Text = T(msg)
		TweenService:Create(fill, TweenInfo.new(0.35, EASE.Quad), { Size = UDim2.fromScale(p, 1) }):Play()
		pct.Text = math.floor(p * 100 + 0.5) .. "%"
		task.wait(0.18)
	end

	function Splash.finish()
		if Destroyed then
			return
		end
		Splash.step("Tudo pronto", 1)
		burst(card, UDim2.fromOffset(150, 76), 10, 60)
		task.wait(0.45)
		alive = false
		TweenService:Create(cardScale, TweenInfo.new(0.35, EASE.Quint), { Scale = 1.06 }):Play()
		if card:IsA("CanvasGroup") then
			TweenService:Create(card, TweenInfo.new(0.3), { GroupTransparency = 1 }):Play()
		end
		TweenService:Create(overlay, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		task.delay(0.45, function()
			for _, tw in ipairs(loops) do
				tw:Cancel()
			end
			overlay:Destroy()
		end)
	end
end)

Splash.start()
Splash.step("Carregando tema e fontes", 0.12)
do
	local n = Ext.loadIcons()
	Splash.step(n > 0 and (T("Ícones carregados") .. " · " .. n) or T("Preparando ícones"), 0.18)
end

--------------------------------------------------------------------------
-- MOTOR DE OTIMIZAÇÃO
-- Cada opção guarda o valor original de cada propriedade alterada e devolve
-- ao desligar. Regras por classe também pegam instâncias novas.
--------------------------------------------------------------------------
G.QualityChoice = 1
G.FpsCap, G.FarmMinutes, G.JumpEvery = 30, 60, 60
-- G.FarmSince fica em G
-- G.BlackGui fica em G
local Hooks = {}

function Ext.inCharacter(inst)
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

-- FFlags (executor): aplicação por flag, restauração real e relatório de compatibilidade.
-- Não presume que false seja ausência de valor. Sem leitura do valor original,
-- a flag pode ser aplicada, mas a restauração exata só é possível reiniciando o cliente.
Ext.FF = {
    orig = {}, owners = {}, ok = {},
    unknownOriginal = {}, lastReport = nil,
}
local function ffRead(name)
    if not Env.getfflag then
        return false, nil, "getfflag indisponível"
    end
    local ok, value = pcall(Env.getfflag, name)
    if not ok or value == nil then
        return false, nil, tostring(value or "leitura recusada")
    end
    return true, tostring(value), nil
end
local function ffSame(a, b)
    return tostring(a):lower() == tostring(b):lower()
end
function Ext.FF.valid(name)
    if not Env.setfflag then
        return false
    end
    -- A leitura serve para verificar, não para impedir a tentativa.
    -- Alguns executores permitem setfflag mesmo sem getfflag confiável.
    return Ext.FF.ok[name] ~= false
end
function Ext.FF.count(flags)
    local n = 0
    for name in pairs(flags) do
        if Ext.FF.valid(name) then n += 1 end
    end
    return n
end
function Ext.FF.set(owner, flags)
    if not Env.setfflag then
        Ext.FF.lastReport = { applied = 0, failed = 0, unverified = 0, message = "Executor sem setfflag" }
        return false, Ext.FF.lastReport.message
    end
    local report = { applied = 0, failed = 0, unverified = 0, unavailable = {}, errors = {} }
    for name, value in pairs(flags) do
        if not Ext.FF.valid(name) then
            report.failed += 1
            report.unavailable[#report.unavailable + 1] = name
            continue
        end
        if Ext.FF.orig[name] == nil and not Ext.FF.unknownOriginal[name] then
            local readable, original = ffRead(name)
            if readable then
                Ext.FF.orig[name] = original -- string "false" é um valor válido
            else
                Ext.FF.unknownOriginal[name] = true
            end
        end
        local okCall, result = pcall(Env.setfflag, name, tostring(value))
        local accepted = okCall and result ~= false
        if accepted and Env.getfflag then
            local readable, current = ffRead(name)
            if readable then
                accepted = ffSame(current, value)
                if not accepted then
                    report.errors[#report.errors + 1] = name .. ": valor não confirmado"
                end
            else
                report.unverified += 1
            end
        elseif accepted then
            report.unverified += 1
        end
        if accepted then
            report.applied += 1
            Ext.FF.owners[name] = owner
            Ext.FF.ok[name] = true
        else
            report.failed += 1
            Ext.FF.ok[name] = false
            if not okCall then
                report.errors[#report.errors + 1] = name .. ": " .. tostring(result)
            end
        end
    end
    local total = report.applied + report.failed
    report.partial = report.applied > 0 and report.failed > 0
    if report.applied == 0 then
        report.message = "Nenhuma flag pôde ser ativada"
    elseif report.partial then
        report.message = "Aplicação parcial: " .. report.applied .. "/" .. total .. " flags"
    elseif report.unverified > 0 then
        report.message = "Aplicadas, mas sem confirmação de leitura"
    else
        report.message = "Todas as flags foram aplicadas e verificadas"
    end
    Ext.FF.lastReport = report
    if (report.partial or report.unverified > 0 or report.applied == 0) and Hooks.toast then
        task.defer(function()
            if not Destroyed and Hooks.toast then Hooks.toast(report.message, C.Warn) end
        end)
    end
    return report.applied > 0, report.message
end
function Ext.FF.reset(owner, flags)
    local report = { restored = 0, restart = 0, failed = 0, skipped = 0, errors = {} }
    if not Env.setfflag then
        report.failed = 1
        report.message = "Executor sem setfflag; não foi possível restaurar"
        Ext.FF.lastReport = report
        return false, report.message
    end
    for name in pairs(flags) do
        if Ext.FF.owners[name] ~= owner then
            report.skipped += 1
            continue
        end
        local original = Ext.FF.orig[name]
        if original == nil then
            -- Não inventa valor padrão: a flag pode permanecer até reiniciar o cliente.
            report.restart += 1
            Ext.FF.owners[name] = nil
            Ext.FF.unknownOriginal[name] = nil
            continue
        end
        local okCall, result = pcall(Env.setfflag, name, original)
        local restored = okCall and result ~= false
        if restored and Env.getfflag then
            local readable, current = ffRead(name)
            restored = readable and ffSame(current, original)
        elseif restored then
            -- Sem getter, só sabemos que o executor aceitou o pedido.
            report.restart += 1
        end
        if restored then
            report.restored += 1
            Ext.FF.owners[name] = nil
            Ext.FF.orig[name] = nil
            Ext.FF.unknownOriginal[name] = nil
        else
            report.failed += 1
            report.errors[#report.errors + 1] = name .. ": restauração não confirmada"
        end
    end
    if report.restart > 0 or report.failed > 0 then
        report.message = "Restauração incompleta: " .. report.restored .. " restauradas; " .. report.restart .. " exigem reiniciar o Roblox"
        if report.failed > 0 then report.message ..= "; " .. report.failed .. " falharam" end
    else
        report.message = report.restored > 0 and (report.restored .. " flags restauradas") or "Nenhuma flag precisava ser restaurada"
    end
    Ext.FF.lastReport = report
    if (report.restart > 0 or report.failed > 0) and Hooks.toast then
        task.defer(function()
            if not Destroyed and Hooks.toast then Hooks.toast(report.message, C.Warn) end
        end)
    end
    return report.failed == 0 and report.restart == 0, report.message
end

-- limite de FPS central: o "Limitar FPS" do Farm tem prioridade sobre o "FPS desbloqueado"
local Fps = { original = nil, unlock = 240 }
function Fps.apply(Active_)
	if not Env.setfpscap and not Env.setfflag then
		return false
	end
	if Fps.original == nil then
		Fps.original = 60 -- sem getfpscap não dá para saber o anterior; 60 é o padrão do Roblox
		if Env.getfpscap then
			local ok, v = pcall(Env.getfpscap)
			if ok and type(v) == "number" and v > 0 then
				Fps.original = v
			end
		end
	end
	local target = Fps.original
	if Active_.fpscap then
		target = G.FpsCap
	elseif Active_.fps_unlock then
		target = Fps.unlock
	end
	-- FPS por FFlag (executor), junto com o setfpscap
	local flags = { DFIntTaskSchedulerTargetFps = target, FFlagTaskSchedulerLimitTargetFpsTo2402 = "false" }
	local okFlag = false
	if Active_.fps_unlock or Active_.fpscap then
		okFlag = Ext.FF.set("fps", flags)
	else
		Ext.FF.reset("fps", flags)
	end
	local okCap = false
	if Env.setfpscap then
		okCap = (pcall(Env.setfpscap, target))
	end
	return okCap or okFlag
end

local function getProp(inst, prop)
	return inst[prop]
end
local function setProp(inst, prop, v)
	inst[prop] = v
end
local function same(a, b)
	if type(a) == "number" and type(b) == "number" then
		-- propriedades são float32: tolera arredondamento (ex.: 9e9)
		return math.abs(a - b) <= math.max(1e-3, math.abs(b) * 1e-4)
	end
	return a == b
end

local Active = {}
G.Saved, G.Stat, G.Scanning, G.Watchers = {}, {}, {}, {}
G.ById, G.ClassOptions, G.FarmIds = {}, {}, {}

local OPTIONS
do -- definição das opções em escopo próprio (economiza variáveis locais)
local function isTerrain(inst)
	return inst:IsA("Terrain")
end
local function inCharacter(inst)
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function lightingT()
	return Lighting
end
local function terrainT()
	return Workspace:FindFirstChildOfClass("Terrain")
end
local function soundT()
	return SoundService
end
local function renderT()
	return settings().Rendering
end

-- animações de outros jogadores
local animConns, animChars = {}, 0
local function animOff()
	for _, c in ipairs(animConns) do
		c:Disconnect()
	end
	table.clear(animConns)
	animChars = 0
end
local function animHookChar(char)
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not Active.anim_others then
			return
		end
		local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 10)
		if not animator or not Active.anim_others then
			return
		end
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			pcall(function()
				t:Stop(0)
			end)
		end
		animChars += 1
		table.insert(animConns, animator.AnimationPlayed:Connect(function(t)
			pcall(function()
				t:Stop(0)
			end)
		end))
	end)
end
local function animHookPlayer(plr)
	if plr == LocalPlayer then
		return
	end
	if plr.Character then
		animHookChar(plr.Character)
	end
	table.insert(animConns, plr.CharacterAdded:Connect(animHookChar))
end
local function animOn()
	for _, plr in ipairs(Players:GetPlayers()) do
		animHookPlayer(plr)
	end
	table.insert(animConns, Players.PlayerAdded:Connect(animHookPlayer))
	return true
end

local function qualityFmt(v)
	return T("Nível") .. " " .. v
end

OPTIONS = {
	-- Iluminação
	{ id = "shadows", cat = "ILUMINAÇÃO", title = "Remover sombras globais",
	  desc = "Desliga as sombras do sol em todo o mapa",
	  targets = { { lightingT, { GlobalShadows = false } } } },
	{ id = "fog", cat = "ILUMINAÇÃO", title = "Remover neblina",
	  desc = "Deixa a distância limpa, sem névoa",
	  targets = { { lightingT, { FogEnd = 9e9 } } } },
	{ id = "reflections", cat = "ILUMINAÇÃO", title = "Remover reflexo do céu",
	  desc = "Zera o brilho do ambiente refletido nas superfícies",
	  targets = { { lightingT, { EnvironmentSpecularScale = 0 } } } },
	{ id = "lights", cat = "ILUMINAÇÃO", title = "Desligar luzes dinâmicas",
	  desc = "Point, Spot e Surface lights", unit = { "luz", "luzes" },
	  classes = { { "Light", { Enabled = false } } } },
	{ id = "atmosphere", cat = "ILUMINAÇÃO", title = "Limpar atmosfera",
	  desc = "Zera densidade, névoa e brilho da atmosfera",
	  classes = { { "Atmosphere", { Density = 0, Haze = 0, Glare = 0 } } } },

	-- Efeitos
	{ id = "post_fx", cat = "EFEITOS", title = "Desligar pós-processamento",
	  desc = "Bloom, blur, raios de sol, cor e profundidade", unit = { "efeito", "efeitos" },
	  classes = { { "PostEffect", { Enabled = false } } } },
	{ id = "particles", cat = "EFEITOS", title = "Desligar partículas",
	  desc = "Emissores de partícula, trilhas e feixes", unit = { "efeito", "efeitos" },
	  classes = {
		  { "ParticleEmitter", { Enabled = false } },
		  { "Trail", { Enabled = false } },
		  { "Beam", { Enabled = false } },
	  } },
	{ id = "fire_smoke", cat = "EFEITOS", title = "Desligar fogo e fumaça",
	  desc = "Fire, Smoke, Sparkles, explosões e escudos", unit = { "efeito", "efeitos" },
	  classes = {
		  { "Fire", { Enabled = false } },
		  { "Smoke", { Enabled = false } },
		  { "Sparkles", { Enabled = false } },
		  { "Explosion", { Visible = false } },
		  { "ForceField", { Visible = false } },
	  } },
	{ id = "sky", cat = "EFEITOS", title = "Esconder sol, lua e estrelas",
	  desc = "Remove os corpos celestes do céu",
	  classes = { { "Sky", { StarCount = 0, CelestialBodiesShown = false } } } },

	-- Água e terreno
	{ id = "water_waves", cat = "ÁGUA E TERRENO", title = "Parar ondas da água",
	  desc = "Zera tamanho e velocidade das ondas",
	  targets = { { terrainT, { WaterWaveSize = 0, WaterWaveSpeed = 0 } } } },
	{ id = "water_reflect", cat = "ÁGUA E TERRENO", title = "Remover reflexo da água",
	  desc = "A água para de refletir o mundo",
	  targets = { { terrainT, { WaterReflectance = 0 } } } },
	{ id = "grass", cat = "ÁGUA E TERRENO", title = "Remover grama do terreno",
	  desc = "Tira a grama animada e detalhes do chão",
	  targets = { { terrainT, { Decoration = false } } } },

	-- Objetos
	{ id = "part_shadows", cat = "OBJETOS", title = "Tirar sombra dos objetos",
	  desc = "Cada parte para de projetar sombra",
	  classes = { { "BasePart", { CastShadow = false }, skip = isTerrain } } },
	{ id = "materials", cat = "OBJETOS", title = "Materiais lisos",
	  desc = "Troca todos os materiais por plástico liso",
	  classes = { { "BasePart", { Material = Enum.Material.SmoothPlastic }, skip = isTerrain } } },
	{ id = "textures", cat = "OBJETOS", title = "Esconder texturas e decals",
	  desc = "Preserva o rosto dos personagens", unit = { "textura", "texturas" },
	  classes = { { "Decal", { Transparency = 1 }, skip = inCharacter } } },
	{ id = "mesh_fidelity", cat = "OBJETOS", title = "Simplificar malhas",
	  desc = "MeshParts em modo de desempenho", unit = { "malha", "malhas" },
	  classes = { { "MeshPart", { RenderFidelity = Enum.RenderFidelity.Performance } } } },
	{ id = "reflectance", cat = "OBJETOS", title = "Tirar brilho dos objetos",
	  desc = "Zera o reflexo de todas as partes",
	  classes = { { "BasePart", { Reflectance = 0 }, skip = isTerrain } } },

	-- Sistema
	{ id = "quality", cat = "SISTEMA", title = "Reduzir qualidade gráfica",
	  desc = "Nível 1 é o mais leve. O preset escolhe o nível",
	  blockedText = "Sem permissão neste ambiente",
	  choices = { 1, 3, 5, 7 }, choiceIndex = 1, fmt = qualityFmt,
	  targets = { { renderT, function()
		  return { QualityLevel = Enum.QualityLevel["Level" .. string.format("%02d", G.QualityChoice)] }
	  end } } },
	{ id = "anim_others", cat = "SISTEMA", title = "Pausar animações dos outros",
	  desc = "Personagens alheios ficam parados (volta ao se mexerem)", noPreset = true, manualOnly = true,
	  statusText = function()
		  return T("Ativo") .. " · " .. animChars .. " " .. T(animChars == 1 and "personagem" or "personagens")
	  end,
	  custom = { on = animOn, off = animOff } },
	{ id = "reverb", cat = "SISTEMA", title = "Remover eco do som",
	  desc = "Desliga o reverb global do ambiente",
	  targets = { { soundT, { AmbientReverb = Enum.ReverbType.NoReverb } } } },
}
end -- fim das opções

-- Desempenho extra: distância de renderização, acessórios e FPS desbloqueado
Ext.run(function()
	-- esconde (só para você) objetos longe da câmera; varre o mapa aos poucos para não travar
	local RD = { dist = 500, hidden = {}, count = 0, token = 0 }
	local function rdOn()
		RD.token += 1
		local my = RD.token
		task.spawn(function()
			local parts, idx, refreshAt = {}, 1, 0
			while Active.render_dist and RD.token == my and not Destroyed do
				if os.clock() >= refreshAt then
					parts = {}
					for _, d in ipairs(Workspace:GetDescendants()) do
						if d:IsA("BasePart") and not d:IsA("Terrain") then
							parts[#parts + 1] = d
						end
					end
					refreshAt = os.clock() + 12
					idx = 1
				end
				if idx > #parts then
					idx = 1
				end
				local cam = Workspace.CurrentCamera
				if cam then
					local origin = cam.CFrame.Position
					local stop = math.min(#parts, idx + 1500)
					for i = idx, stop do
						local p = parts[i]
						if p.Parent then
							local far = (p.Position - origin).Magnitude - p.Size.Magnitude * 0.5 > RD.dist
							if far then
								if RD.hidden[p] == nil and not Ext.inCharacter(p) then
									RD.hidden[p] = p.LocalTransparencyModifier
									RD.count += 1
									p.LocalTransparencyModifier = 1
								end
							elseif RD.hidden[p] ~= nil then
								p.LocalTransparencyModifier = RD.hidden[p]
								RD.hidden[p] = nil
								RD.count -= 1
							end
						end
					end
					idx = stop + 1
				end
				task.wait()
			end
		end)
		return true
	end
	local function rdOff()
		RD.token += 1
		for p, v in pairs(RD.hidden) do
			pcall(function()
				p.LocalTransparencyModifier = v
			end)
		end
		table.clear(RD.hidden)
		RD.count = 0
	end

	-- acessórios dos outros jogadores (chapéus, cabelos, asas…)
	local ACC = { store = {}, conns = {}, n = 0 }
	local function accHide(inst)
		if inst:IsA("BasePart") and inst:FindFirstAncestorOfClass("Accessory") then
			if ACC.store[inst] == nil then
				ACC.store[inst] = inst.LocalTransparencyModifier
				ACC.n += 1
			end
			inst.LocalTransparencyModifier = 1
		end
	end
	local function accChar(char)
		for _, d in ipairs(char:GetDescendants()) do
			pcall(accHide, d)
		end
		table.insert(ACC.conns, char.DescendantAdded:Connect(function(d)
			pcall(accHide, d)
		end))
	end
	local function accPlr(plr)
		if plr == LocalPlayer then
			return
		end
		if plr.Character then
			accChar(plr.Character)
		end
		table.insert(ACC.conns, plr.CharacterAdded:Connect(accChar))
	end
	local function accOn()
		for _, plr in ipairs(Players:GetPlayers()) do
			accPlr(plr)
		end
		table.insert(ACC.conns, Players.PlayerAdded:Connect(accPlr))
		return true
	end
	local function accOff()
		for _, c in ipairs(ACC.conns) do
			c:Disconnect()
		end
		table.clear(ACC.conns)
		for p, v in pairs(ACC.store) do
			pcall(function()
				p.LocalTransparencyModifier = v
			end)
		end
		table.clear(ACC.store)
		ACC.n = 0
	end

	local extra = {
		{ id = "render_dist", cat = "DESEMPENHO", title = "Distância de renderização",
		  desc = "Esconde o que está longe da câmera (só para você)",
		  choices = { 300, 500, 800, 1200 }, choiceIndex = 2,
		  fmt = function(v)
			  return v .. " studs"
		  end,
		  onChoice = function(v)
			  RD.dist = v
		  end,
		  statusText = function()
			  return T("Ativo") .. " · " .. fmtNum(RD.count) .. " " .. T("objetos escondidos")
		  end,
		  custom = { on = rdOn, off = rdOff } },
		{ id = "accessories", cat = "DESEMPENHO", title = "Esconder acessórios dos outros",
		  desc = "Chapéus, cabelos e asas pesados somem (só para você)", noPreset = true, manualOnly = true,
		  statusText = function()
			  return T("Ativo") .. " · " .. fmtNum(ACC.n) .. " " .. T("peças escondidas")
		  end,
		  custom = { on = accOn, off = accOff } },
		{ id = "fps_unlock", cat = "DESEMPENHO", title = "FPS desbloqueado",
		  desc = "Libera mais de 60 FPS",
		  locked = not (Env.setfpscap or Ext.FF.valid("DFIntTaskSchedulerTargetFps")), noPreset = true,
		  choices = { 120, 144, 240, 999 }, choiceIndex = 3,
		  fmt = function(v)
			  return v >= 999 and T("Sem limite") or (v .. " FPS")
		  end,
		  onChoice = function(v)
			  Fps.unlock = v
			  if Active.fps_unlock then
				  Fps.apply(Active)
			  end
		  end,
		  statusText = function()
			  if Active.fpscap then
				  return T("Pausado: o Limitar FPS do Farm está ligado")
			  end
			  return T("Ativo") .. " · " .. (Fps.unlock >= 999 and T("sem limite") or (Fps.unlock .. " FPS"))
		  end,
		  custom = {
			  on = function()
				  return Fps.apply(Active)
			  end,
			  off = function()
				  Fps.apply(Active)
			  end,
		  } },
	}
	-- AVANÇADO · EXECUTOR: coisas que o Roblox não deixa mudar por script comum
	local function ffOption(id, title, desc, flags, category, noPreset)
		return {
			id = id, cat = category or "AVANÇADO · EXECUTOR", title = title, exec = true,
			desc = desc, ffFlags = flags, noPreset = noPreset == true,
			locked = Ext.FF.count(flags) == 0,
			custom = {
				on = function()
					return Ext.FF.set(id, flags)
				end,
				off = function()
					Ext.FF.reset(id, flags)
				end,
			},
		}
	end
	local TECH = { orig = nil }
	table.insert(extra, {
		id = "tech_compat", cat = "AVANÇADO · EXECUTOR", title = "Iluminação leve forçada", exec = true,
		desc = Env.sethiddenproperty and "Troca a tecnologia de luz do jogo pela mais leve (Compatibility)"
			or "Indisponível: precisa de executor (sethiddenproperty)",
		locked = not Env.sethiddenproperty,
		custom = {
			on = function()
				if TECH.orig == nil and Env.gethiddenproperty then
					local ok, v = pcall(Env.gethiddenproperty, Lighting, "Technology")
					TECH.orig = ok and v or false
				end
				return (pcall(Env.sethiddenproperty, Lighting, "Technology", Enum.Technology.Compatibility))
			end,
			off = function()
				if TECH.orig then
					pcall(Env.sethiddenproperty, Lighting, "Technology", TECH.orig)
				end
			end,
		},
	})
	table.insert(extra, ffOption("ff_textures", "Texturas em baixa resolução", "Força todas as texturas na qualidade mínima",
		{ DFFlagTextureQualityOverrideEnabled = "true", DFIntTextureQualityOverride = 0 }))
	table.insert(extra, ffOption("ff_lod", "Menos detalhe de longe", "Objetos distantes usam a versão mais simples",
		{ DFIntCSGLevelOfDetailSwitchingDistance = 0, DFIntCSGLevelOfDetailSwitchingDistanceL12 = 0,
		  DFIntCSGLevelOfDetailSwitchingDistanceL23 = 0, DFIntCSGLevelOfDetailSwitchingDistanceL34 = 0 }))
	table.insert(extra, ffOption("ff_grass", "Sem grama (forçado)", "Desliga a grama até em jogos que travam essa opção",
		{ FIntFRMMinGrassDistance = 0, FIntFRMMaxGrassDistance = 0, FIntRenderGrassDetailStrands = 0 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS"))
	table.insert(extra, ffOption("ff_shadows", "Sem sombras (forçado)", "Zera a intensidade de todas as sombras",
		{ FIntRenderShadowIntensity = 0 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS"))
	table.insert(extra, ffOption("ff_voxel", "Congelar luz de voxel", "Para de recalcular a iluminação do mapa",
		{ DFFlagDebugPauseVoxelizer = "true" }))
	table.insert(extra, ffOption("ff_postfx", "Sem pós-processamento (forçado)", "Desliga bloom, blur e cor no motor",
		{ FFlagDisablePostFx = "true" }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS"))
	table.insert(extra, ffOption("ff_lights", "Atualizar menos as luzes", "Luzes locais atualizam bem menos vezes",
		{ FIntRenderLocalLightUpdatesMax = 1, FIntRenderLocalLightUpdatesMin = 1, FIntRenderLocalLightFadeInMs = 0 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS"))
	table.insert(extra, ffOption("ff_msaa", "Sem antisserrilhado", "Bordas um pouco serrilhadas, mais FPS",
		{ FIntDebugForceMSAASamples = 1 }))
	-- Flags experimentais fora da lista oficial publicada. Não entram em presets.
	-- O efeito depende da versão do cliente; nomes aceitos pelo executor não garantem suporte do Roblox.
	table.insert(extra, ffOption("ff_exp_prerender", "Pipeline de pré-renderização (teste)",
		"Experimental: testa mudanças no agendamento de pré-renderização usadas em listas comunitárias. Pode não ter efeito ou causar instabilidade.",
		{ FFlagMovePrerender = "true", FFlagMovePrerenderV2 = "true" }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_render_threads", "Renderização em múltiplas threads (teste)",
		"Ativa verificações de renderização paralela compartilhadas pela comunidade. Pode não melhorar todos os processadores.",
		{ FFlagDebugCheckRenderThreading = "true", FFlagRenderDebugCheckThreading2 = "true" }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_runtime_concurrency", "Concorrência de tarefas (teste)",
		"Usa um valor comunitário fixo de concorrência. O valor ideal depende do processador; compare ligado e desligado.",
		{ DFIntRuntimeConcurrency = 4 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_thread_limits", "Limites de threads (teste)",
		"Aplica limites compartilhados em listas comunitárias. Não significa que o Roblox abrirá milhares de threads; pode não produzir ganho.",
		{ FIntRuntimeMaxNumOfThreads = 2400, FIntTaskSchedulerThreadMin = 3 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_preload_assets", "Pré-carregar mais recursos (teste)",
		"Tenta antecipar o carregamento de mais assets. Pode reduzir esperas em jogos revisitados, mas aumenta uso de memória e não aumenta FPS diretamente.",
		{ DFIntNumAssetsMaxToPreload = 9999999 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_frame_buffer", "Buffer de quadros (teste)",
		"Testa o valor 4 citado em listas comunitárias. Valores baixos podem deixar o movimento de outros jogadores irregular.",
		{ DFIntMaxFrameBufferSize = 4 }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_gpu_culling", "Culling de luz pela GPU (teste)",
		"Experimental: tenta transferir parte da seleção de luzes para a GPU. Pode causar artefatos ou piorar o desempenho.",
		{ FFlagFastGPULightCulling3 = "true" }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	table.insert(extra, ffOption("ff_exp_lowmem_mips", "Texturas reduzidas em pouca memória (teste)",
		"Experimental: tenta evitar mipmaps de alta resolução em dispositivos com pouca memória. O ganho em PC não é garantido.",
		{ DFFlagSkipHighResolutiontextureMipsOnLowMemoryDevices = "true" }, "FFLAGS EXPERIMENTAIS · FPS E GRÁFICOS", true))
	for _, opt in ipairs(extra) do
		table.insert(OPTIONS, opt)
	end
end)

local function register(opt)
	G.ById[opt.id] = opt
	Active[opt.id] = false
	G.Saved[opt.id] = setmetatable({}, { __mode = "k" })
	G.Stat[opt.id] = { items = 0, failed = 0, ok = nil }
	G.Watchers[opt.id] = {}
	if opt.classes then
		table.insert(G.ClassOptions, opt)
	end
end
for _, opt in ipairs(OPTIONS) do
	register(opt)
end

--------------------------------------------------------------------------
-- ÁUDIO: mixer por categoria, realces, limitador, equalizador e voice
-- O Roblox não diz o que é passo ou tiro: a categoria vem do nome e do lugar do som.
--------------------------------------------------------------------------
local Audio = {
	mult = { music = 1, effects = 1, ambient = 1, ui = 1, voice = 1, steps = 1, combat = 1 },
	muted = false,
	limiter = false,
	eq = 1,
	recs = setmetatable({}, { __mode = "k" }),
	voices = setmetatable({}, { __mode = "k" }),
	conns = {},
	eqFx = {},
	running = false,
	guard = false,
	voiceCount = 0,
	EQ = {
		{ name = "Desligado" },
		{ name = "Competitivo", low = -6, mid = 2, high = 6, bars = { 0.3, 0.6, 0.95 } },
		{ name = "Cinema", low = 6, mid = 0, high = 2, bars = { 0.95, 0.5, 0.65 } },
		{ name = "Voz clara", low = -4, mid = 5, high = 2, bars = { 0.35, 0.95, 0.6 } },
		{ name = "Graves", low = 8, mid = 0, high = -2, bars = { 1, 0.5, 0.35 } },
	},
}
Ext.run(function()
	local KW = {
		steps = { "footstep", "step", "running", "walk", "landing", "climb" },
		combat = { "shot", "shoot", "gun", "fire", "hit", "punch", "slash", "sword", "reload", "bullet",
			"impact", "swing", "explos", "blast", "attack", "damage", "kick" },
		music = { "music", "song", "theme", "bgm", "soundtrack", "musica" },
		ambient = { "ambient", "ambience", "rain", "wind", "bird", "water", "ocean", "forest", "crowd", "cricket" },
		ui = { "click", "button", "hover", "menu", "notif", "select", "purchase", "coin" },
	}
	local function has(n, list)
		for _, k in ipairs(list) do
			if string.find(n, k, 1, true) then
				return true
			end
		end
		return false
	end

	function Audio.classify(s)
		local n = string.lower(s.Name)
		if s:FindFirstAncestorOfClass("PlayerGui") or string.find(n, "%f[%a]ui%f[%A]") then
			return "ui"
		end
		if has(n, KW.steps) then
			return "steps"
		end
		if has(n, KW.combat) then
			return "combat"
		end
		if Ext.inCharacter(s) then
			return "effects"
		end
		if has(n, KW.music) then
			return "music"
		end
		local parent = s.Parent
		local inPart = parent ~= nil and (parent:IsA("BasePart") or parent:IsA("Attachment"))
		if s.Looped and not inPart and (s.TimeLength == 0 or s.TimeLength > 25) then
			return "music"
		end
		if has(n, KW.ambient) or (s.Looped and inPart) then
			return "ambient"
		end
		if has(n, KW.ui) then
			return "ui"
		end
		return "effects"
	end

	local function ensureGroup()
		if not Audio.group or not Audio.group.Parent then
			local g = Instance.new("SoundGroup")
			g.Name = "SillyOptimizerAudio"
			g:SetAttribute("SillyFx", true)
			g.Parent = SoundService
			Audio.group = g
		end
		return Audio.group
	end

	function Audio.needed()
		if Audio.muted or Audio.limiter or Audio.eq > 1 then
			return true
		end
		for k, v in pairs(Audio.mult) do
			if k ~= "voice" and v ~= 1 then
				return true
			end
		end
		return false
	end

	function Audio.applySound(s, rec)
		local v = Audio.muted and 0 or rec.orig * (Audio.mult[rec.cat] or 1)
		if Audio.limiter then
			v = math.min(v, 1.5)
		end
		v = math.clamp(v, 0, 10)
		rec.set = v
		Audio.guard = true
		pcall(function()
			s.Volume = v
		end)
		Audio.guard = false
		if Audio.eq > 1 then
			if not rec.routed and s.SoundGroup == nil then
				rec.routed = true
				pcall(function()
					s.SoundGroup = ensureGroup()
				end)
			end
		elseif rec.routed then
			rec.routed = false
			pcall(function()
				s.SoundGroup = nil
			end)
		end
	end

	function Audio.track(s)
		if not s:IsA("Sound") or s:GetAttribute("SillyFx") then
			return
		end
		local rec = Audio.recs[s]
		if not rec then
			rec = { orig = s.Volume, cat = Audio.classify(s) }
			Audio.recs[s] = rec
			rec.conn = s:GetPropertyChangedSignal("Volume"):Connect(function()
				if Audio.guard or not Audio.running then
					return
				end
				if rec.set and same(s.Volume, rec.set) then
					return
				end
				rec.orig = s.Volume -- o jogo mudou o volume: esse vira o novo original
				Audio.applySound(s, rec)
			end)
		end
		Audio.applySound(s, rec)
	end

	local function roots()
		local r = { Workspace, SoundService }
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			r[#r + 1] = pg
		end
		return r
	end

	function Audio.start()
		Audio.running = true
		for _, root in ipairs(roots()) do
			table.insert(Audio.conns, root.DescendantAdded:Connect(function(d)
				if d:IsA("Sound") then
					task.defer(function()
						if Audio.running then
							pcall(Audio.track, d)
						end
					end)
				end
			end))
			task.spawn(function()
				local ok, desc = pcall(root.GetDescendants, root)
				if not ok then
					return
				end
				for i, d in ipairs(desc) do
					if not Audio.running then
						return
					end
					if d:IsA("Sound") then
						pcall(Audio.track, d)
					end
					if i % 2000 == 0 then
						task.wait()
					end
				end
			end)
		end
	end

	function Audio.stop()
		Audio.running = false
		for _, c in ipairs(Audio.conns) do
			c:Disconnect()
		end
		table.clear(Audio.conns)
		for s, rec in pairs(Audio.recs) do
			if rec.conn then
				rec.conn:Disconnect()
			end
			Audio.guard = true
			pcall(function()
				s.Volume = rec.orig
				if rec.routed then
					s.SoundGroup = nil
				end
			end)
			Audio.guard = false
		end
		table.clear(Audio.recs)
	end

	function Audio.applyEq()
		for _, fx in ipairs(Audio.eqFx) do
			pcall(function()
				fx:Destroy()
			end)
		end
		table.clear(Audio.eqFx)
		local preset = Audio.EQ[Audio.eq]
		if not preset or not preset.low then
			return
		end
		local groups = { ensureGroup() }
		for _, d in ipairs(SoundService:GetDescendants()) do
			if d:IsA("SoundGroup") and d ~= Audio.group then
				groups[#groups + 1] = d
			end
		end
		for _, g in ipairs(groups) do
			local ok, fx = pcall(function()
				local e = Instance.new("EqualizerSoundEffect")
				e.LowGain, e.MidGain, e.HighGain = preset.low, preset.mid, preset.high
				e:SetAttribute("SillyFx", true)
				e.Parent = g
				return e
			end)
			if ok then
				table.insert(Audio.eqFx, fx)
			end
		end
	end

	-- voice do sistema de áudio novo (AudioDeviceInput dos outros jogadores)
	function Audio.applyVoice()
		local m = Audio.mult.voice
		local found = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				for _, d in ipairs(plr:GetDescendants()) do
					if d.ClassName == "AudioDeviceInput" then
						found += 1
						if Audio.voices[d] == nil then
							local ok, v = pcall(function()
								return d.Volume
							end)
							Audio.voices[d] = ok and v or 1
						end
						pcall(function()
							d.Volume = Audio.voices[d] * m
						end)
					end
				end
			end
		end
		Audio.voiceCount = found
	end

	function Audio.refresh()
		Audio.applyEq()
		if Audio.needed() then
			if not Audio.running then
				Audio.start()
			else
				for s, rec in pairs(Audio.recs) do
					pcall(Audio.applySound, s, rec)
				end
			end
		elseif Audio.running then
			Audio.stop()
		end
		Audio.applyVoice()
	end

	function Audio.count()
		local n = 0
		for _ in pairs(Audio.recs) do
			n += 1
		end
		return n
	end

	function Audio.capture()
		return { mult = table.clone(Audio.mult), limiter = Audio.limiter, eq = Audio.eq }
	end

	function Audio.load(cap)
		if type(cap) ~= "table" then
			return
		end
		if type(cap.mult) == "table" then
			for k, v in pairs(cap.mult) do
				if Audio.mult[k] ~= nil and type(v) == "number" then
					Audio.mult[k] = v
				end
			end
		end
		Audio.limiter = cap.limiter == true
		if type(cap.eq) == "number" and Audio.EQ[cap.eq] then
			Audio.eq = cap.eq
		end
		Audio.refresh()
	end

	-- voice de quem entra depois
	track(Players.DescendantAdded:Connect(function(d)
		if d.ClassName == "AudioDeviceInput" and Audio.mult.voice ~= 1 then
			task.defer(Audio.applyVoice)
		end
	end))
end)

--------------------------------------------------------------------------
-- MODO FARM
--------------------------------------------------------------------------
-- G.FARM_OPTIONS fica em G
Ext.run(function()
	-- Anti-AFK (evento Idled do Roblox, ~20 min sem input)
	local afkConn
	local function afkOn()
		local okVU, vu = pcall(function()
			return game:GetService("VirtualUser")
		end)
		afkConn = LocalPlayer.Idled:Connect(function()
			if okVU then
				pcall(function()
					vu:CaptureController()
					vu:ClickButton2(Vector2.new())
				end)
			end
		end)
		return okVU
	end
	local function afkOff()
		if afkConn then
			afkConn:Disconnect()
			afkConn = nil
		end
	end

	-- Pulinho periódico
	local jumpToken, nextJump = 0, 0
	local function jumpOn()
		jumpToken += 1
		local my = jumpToken
		task.spawn(function()
			while Active.afk_jump and jumpToken == my and not Destroyed do
				nextJump = os.clock() + G.JumpEvery
				while os.clock() < nextJump do
					task.wait(1)
					if not (Active.afk_jump and jumpToken == my) or Destroyed then
						return
					end
				end
				local char = LocalPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					pcall(function()
						hum.Jump = true
					end)
				end
			end
		end)
		return true
	end
	local function jumpOff()
		jumpToken += 1
	end

	-- Reconectar sozinho
	local reconnConns = {}
	local rejoining = false
	local function tryRejoin()
		if rejoining or Destroyed or not Active.reconnect then
			return
		end
		rejoining = true
		task.spawn(function()
			for attempt = 1, 10 do
				if Destroyed or not Active.reconnect then
					break
				end
				pcall(function()
					TeleportService:Teleport(game.PlaceId, LocalPlayer)
				end)
				task.wait(8 + attempt * 2)
			end
			rejoining = false
		end)
	end
	local function reconnOn()
		local linked = 0
		if pcall(function()
			table.insert(reconnConns, GuiService.ErrorMessageChanged:Connect(function()
				local okm, msg = pcall(function()
					return GuiService:GetErrorMessage()
				end)
				if okm and msg ~= "" then
					tryRejoin()
				end
			end))
		end) then
			linked += 1
		end
		if pcall(function()
			table.insert(reconnConns, game:GetService("NetworkClient").ChildRemoved:Connect(tryRejoin))
		end) then
			linked += 1
		end
		return linked > 0
	end
	local function reconnOff()
		for _, c in ipairs(reconnConns) do
			c:Disconnect()
		end
		table.clear(reconnConns)
	end

	-- Parar renderização 3D
	local function render3dOn()
		return (pcall(function()
			RunService:Set3dRenderingEnabled(false)
		end))
	end
	local function render3dOff()
		pcall(function()
			RunService:Set3dRenderingEnabled(true)
		end)
	end

	-- Tela preta (fica abaixo do menu e do botão flutuante)
	local function blackOn()
		if G.BlackGui then
			return true
		end
		local g = make("ScreenGui", {
			Name = "SillyOptimizerBlackout",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 999,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		})
		G.BlackGui = g
		make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.Black,
			BorderSizePixel = 0,
			Active = true,
			Parent = g,
		})
		local box = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(360, 120),
			BackgroundTransparency = 1,
			Parent = g,
		})
		local mark = sparkleShape(box, 16, C.Salmon:Lerp(C.Black, 0.55))
		mark.Position = UDim2.new(0.5, 0, 0, 10)
		local clock = text({
			Text = "00:00:00",
			Font = F.Heavy,
			TextSize = 46,
			TextColor3 = rgb(74, 70, 70),
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 24),
			Size = UDim2.new(1, 0, 0, 50),
			Parent = box,
		})
		text({
			Text = "Modo farm ativo · toque no botão flutuante para abrir o menu",
			TextSize = 13,
			TextColor3 = rgb(70, 66, 66),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			Position = UDim2.fromOffset(0, 80),
			Size = UDim2.new(1, 0, 0, 34),
			Parent = box,
		})
		g:SetAttribute("SillyOptimizer", true)
		g.Parent = Gui.Parent
		task.spawn(function()
			local n = 0
			while G.BlackGui == g and not Destroyed do
				clock.Text = formatDuration(G.FarmSince and (os.clock() - G.FarmSince) or 0)
				n += 1
				if n % 45 == 0 then
					-- move um pouco para não marcar tela OLED
					box.Position = UDim2.new(0.5, math.random(-60, 60), 0.5, math.random(-60, 60))
				end
				task.wait(1)
			end
		end)
		return true
	end
	local function blackOff()
		if G.BlackGui then
			G.BlackGui:Destroy()
			G.BlackGui = nil
		end
	end

	-- Limitar FPS (precisa de setfpscap)
	local function capOn()
		return Fps.apply(Active)
	end
	local function capOff()
		Fps.apply(Active)
	end

	-- Esconder outros jogadores (só no seu cliente)
	local hideStore, hideConns, hideChars = {}, {}, {}
	local function hideOne(inst)
		local prop, value
		if inst:IsA("BasePart") then
			prop, value = "LocalTransparencyModifier", 1
		elseif inst:IsA("Decal") then
			prop, value = "Transparency", 1
		elseif inst:IsA("BillboardGui") or inst:IsA("SurfaceGui") then
			prop, value = "Enabled", false
		elseif inst:IsA("Humanoid") then
			prop, value = "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None
		else
			return
		end
		if hideStore[inst] == nil then
			hideStore[inst] = { prop, inst[prop] }
		end
		inst[prop] = value
	end
	local function hideChar(char)
		hideChars[char] = true
		for _, d in ipairs(char:GetDescendants()) do
			pcall(hideOne, d)
		end
		table.insert(hideConns, char.DescendantAdded:Connect(function(d)
			pcall(hideOne, d)
		end))
		table.insert(hideConns, char.AncestryChanged:Connect(function(_, parent)
			if not parent then
				hideChars[char] = nil
			end
		end))
	end
	local function hidePlr(plr)
		if plr == LocalPlayer then
			return
		end
		if plr.Character then
			hideChar(plr.Character)
		end
		table.insert(hideConns, plr.CharacterAdded:Connect(hideChar))
	end
	local function hidePlayersOn()
		for _, plr in ipairs(Players:GetPlayers()) do
			hidePlr(plr)
		end
		table.insert(hideConns, Players.PlayerAdded:Connect(hidePlr))
		return true
	end
	local function hidePlayersOff()
		for _, c in ipairs(hideConns) do
			c:Disconnect()
		end
		table.clear(hideConns)
		table.clear(hideChars)
		for inst, rec in pairs(hideStore) do
			pcall(function()
				inst[rec[1]] = rec[2]
			end)
		end
		table.clear(hideStore)
	end

	-- Esconder telas do jogo (ScreenGuis do PlayerGui, menos as nossas)
	local guiStore, guiConns, guiCount = {}, {}, 0
	local function hideScreenGui(g)
		if not g:IsA("ScreenGui") or g:GetAttribute("SillyOptimizer") then
			return
		end
		if guiStore[g] == nil then
			guiStore[g] = g.Enabled
			guiCount += 1
			-- se o jogo religar a tela, ela volta a ser escondida
			table.insert(guiConns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if Active.hide_game_gui and g.Enabled then
					guiStore[g] = true
					g.Enabled = false
				end
			end))
		end
		g.Enabled = false
	end
	local function gameGuiOn()
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return false
		end
		for _, g in ipairs(pg:GetChildren()) do
			pcall(hideScreenGui, g)
		end
		table.insert(guiConns, pg.ChildAdded:Connect(function(g)
			pcall(hideScreenGui, g)
		end))
		return true
	end
	local function gameGuiOff()
		for _, c in ipairs(guiConns) do
			c:Disconnect()
		end
		table.clear(guiConns)
		for g, v in pairs(guiStore) do
			pcall(function()
				g.Enabled = v
			end)
		end
		table.clear(guiStore)
		guiCount = 0
	end

	-- Esconder menus do Roblox
	local CORE_TYPES = {
		Enum.CoreGuiType.PlayerList,
		Enum.CoreGuiType.Chat,
		Enum.CoreGuiType.Backpack,
		Enum.CoreGuiType.EmotesMenu,
		Enum.CoreGuiType.Health,
	}
	local coreStore = {}
	local function coreOn()
		local any = false
		for _, t in ipairs(CORE_TYPES) do
			local okGet, cur = pcall(function()
				return StarterGui:GetCoreGuiEnabled(t)
			end)
			if okGet and coreStore[t] == nil then
				coreStore[t] = cur
			end
			if pcall(function()
				StarterGui:SetCoreGuiEnabled(t, false)
			end) then
				any = true
			end
		end
		return any
	end
	local function coreOff()
		for t, v in pairs(coreStore) do
			pcall(function()
				StarterGui:SetCoreGuiEnabled(t, v)
			end)
		end
		table.clear(coreStore)
	end

	-- Desligar tudo após N minutos
	local timerToken, timerEnds = 0, 0
	local function timerOn()
		timerToken += 1
		local my = timerToken
		timerEnds = os.clock() + G.FarmMinutes * 60
		task.spawn(function()
			while Active.farm_timer and timerToken == my and not Destroyed do
				task.wait(2)
				if os.clock() >= timerEnds and Active.farm_timer and timerToken == my then
					if Hooks.farmStopAll then
						Hooks.farmStopAll("Tempo de farm encerrado")
					end
					return
				end
			end
		end)
		return true
	end
	local function timerOff()
		timerToken += 1
	end

	local function countKeys(t)
		local n = 0
		for _ in pairs(t) do
			n += 1
		end
		return n
	end

	G.FARM_OPTIONS = {
		{ id = "antiafk", cat = "PROTEÇÃO", tab = "protect", title = "Anti-AFK",
		  desc = "Evita o kick do Roblox depois de ~20 min parado",
		  statusText = function()
			  return T("Ativo · protegido contra kick por inatividade")
		  end,
		  custom = { on = afkOn, off = afkOff } },
		{ id = "afk_jump", cat = "ATIVIDADE", title = "Pulinho periódico",
		  desc = "Para jogos com AFK próprio",
		  choices = { 30, 60, 120 }, choiceIndex = 2,
		  fmt = function(v)
			  return v < 60 and (v .. " s") or ((v // 60) .. " min")
		  end,
		  onChoice = function(v)
			  G.JumpEvery = v
			  if Active.afk_jump then
				  jumpOn()
			  end
		  end,
		  statusText = function()
			  return T("Ativo · próximo pulo em") .. " " .. math.max(0, math.ceil(nextJump - os.clock())) .. " s"
		  end,
		  custom = { on = jumpOn, off = jumpOff } },
		{ id = "reconnect", cat = "PROTEÇÃO", tab = "protect", title = "Reconectar sozinho",
		  desc = "Volta ao jogo (servidor novo) se cair ou for kickado",
		  statusText = function()
			  return T(rejoining and "Reconectando…" or "Ativo · vigiando a conexão")
		  end,
		  custom = { on = reconnOn, off = reconnOff } },

		{ id = "render3d", cat = "BATERIA E CALOR", title = "Parar renderização 3D",
		  desc = "Para de desenhar o mundo: menos GPU e calor",
		  statusText = function()
			  return T("Ativo · mundo pausado")
		  end,
		  custom = { on = render3dOn, off = render3dOff } },
		{ id = "blackout", cat = "BATERIA E CALOR", title = "Tela preta",
		  desc = "Cobre tudo de preto (economiza em tela OLED)",
		  custom = { on = blackOn, off = blackOff } },
		{ id = "fpscap", cat = "BATERIA E CALOR", title = "Limitar FPS",
		  desc = Env.setfpscap and "Menos quadros = menos esforço do aparelho" or "Indisponível: precisa de executor (setfpscap)",
		  locked = not Env.setfpscap,
		  choices = { 10, 15, 20, 30, 45, 60 }, choiceIndex = 4,
		  fmt = function(v)
			  return v .. " FPS"
		  end,
		  onChoice = function(v)
			  G.FpsCap = v
			  if Active.fpscap then
				  G.Stat.fpscap.ok = capOn()
			  end
		  end,
		  statusText = function()
			  return T("Ativo · limite de") .. " " .. G.FpsCap .. " FPS"
		  end,
		  custom = { on = capOn, off = capOff } },
		{ id = "mute", cat = "BATERIA E CALOR", title = "Silenciar sons",
		  desc = "Zera o volume dos sons do jogo",
		  statusText = function()
			  return T("Ativo") .. " · " .. fmtNum(Audio.count()) .. " " .. T("sons")
		  end,
		  custom = {
			  on = function()
				  Audio.muted = true
				  Audio.refresh()
				  return true
			  end,
			  off = function()
				  Audio.muted = false
				  Audio.refresh()
			  end,
		  } },
		{ id = "hide_players", cat = "BATERIA E CALOR", title = "Esconder outros jogadores",
		  desc = "Personagens e nomes somem (só para você)",
		  statusText = function()
			  local n = countKeys(hideChars)
			  return T("Ativo") .. " · " .. n .. " " .. T(n == 1 and "jogador oculto" or "jogadores ocultos")
		  end,
		  custom = { on = hidePlayersOn, off = hidePlayersOff } },
		{ id = "hide_game_gui", cat = "BATERIA E CALOR", title = "Esconder telas do jogo",
		  desc = "Desliga as interfaces do próprio jogo",
		  statusText = function()
			  return T("Ativo") .. " · " .. guiCount .. " " .. T(guiCount == 1 and "tela oculta" or "telas ocultas")
		  end,
		  custom = { on = gameGuiOn, off = gameGuiOff } },
		{ id = "hide_core_gui", cat = "BATERIA E CALOR", title = "Esconder menus do Roblox",
		  desc = "Chat, lista de jogadores, mochila, emotes e vida",
		  custom = { on = coreOn, off = coreOff } },

		{ id = "farm_timer", cat = "AUTOMÁTICO", title = "Desligar tudo depois de",
		  desc = "Encerra o modo farm sozinho",
		  choices = { 15, 30, 60, 120, 240, 480 }, choiceIndex = 3,
		  fmt = function(v)
			  return v >= 60 and ((v // 60) .. " h") or (v .. " min")
		  end,
		  onChoice = function(v)
			  G.FarmMinutes = v
			  if Active.farm_timer then
				  timerOn()
			  end
		  end,
		  statusText = function()
			  return T("Ativo · desliga em") .. " " .. formatDuration(timerEnds - os.clock())
		  end,
		  custom = { on = timerOn, off = timerOff } },
	}

	for _, opt in ipairs(G.FARM_OPTIONS) do
		register(opt)
		if opt.tab ~= "protect" then
			G.FarmIds[opt.id] = true
		end
	end
end)

--------------------------------------------------------------------------
-- VISUAL e PROTEÇÃO (opções do motor, mas fora dos presets)
--------------------------------------------------------------------------
-- G.VISUAL_OPTIONS, G.PROTECT_LIST fica em G
Ext.run(function()
	Ext.time, Ext.sky, Ext.shader, Ext.zoom = 2, 2, 1, 400
	local function lightingT()
		return Lighting
	end
	local TIMES = {
		{ name = "Manhã", v = 7 },
		{ name = "Dia", v = 13 },
		{ name = "Tarde", v = 16.5 },
		{ name = "Pôr do sol", v = 17.9 },
		{ name = "Noite", v = 0 },
	}
	-- céus completos (6 faces). Os IDs vêm de skyboxes públicos do Roblox.
	local function ids(bk, dn, ft, lf, rt, up)
		local function u(x)
			return type(x) == "number" and ("rbxassetid://" .. x) or x
		end
		return { SkyboxBk = u(bk), SkyboxDn = u(dn), SkyboxFt = u(ft), SkyboxLf = u(lf), SkyboxRt = u(rt), SkyboxUp = u(up) }
	end
	local SKIES = {
		{ name = "Padrão do Roblox", faces = ids("rbxasset://textures/sky/sky512_bk.tex", "rbxasset://textures/sky/sky512_dn.tex",
			"rbxasset://textures/sky/sky512_ft.tex", "rbxasset://textures/sky/sky512_lf.tex",
			"rbxasset://textures/sky/sky512_rt.tex", "rbxasset://textures/sky/sky512_up.tex") },
		{ name = "Pôr do sol", faces = ids(323494035, 323494368, 323494130, 323494252, 323494067, 323493360), sun = 14 },
		{ name = "Tropical", faces = ids(169210090, 169210108, 169210121, 169210133, 169210143, 169210149) },
		{ name = "Céu limpo", faces = ids(196263721, 196263643, 196263721, 196263721, 196263721, 196263782) },
		{ name = "Espaço", faces = ids(159454299, 159454296, 159454293, 159454286, 159454300, 159454288), noBodies = true },
	}
	local SHADERS = {
		{ name = "Suave", swatch = { C.Apricot, C.Peach },
		  cc = { Brightness = 0.03, Contrast = 0.06, Saturation = 0.08, TintColor = rgb(255, 248, 242) },
		  bloom = { Intensity = 0.4, Size = 24, Threshold = 1.6 }, rays = { Intensity = 0.04, Spread = 0.6 } },
		{ name = "Vibrante", swatch = { C.Gold, C.Salmon },
		  cc = { Brightness = 0.02, Contrast = 0.14, Saturation = 0.35, TintColor = rgb(255, 255, 255) },
		  bloom = { Intensity = 0.6, Size = 28, Threshold = 1.4 }, rays = { Intensity = 0.08, Spread = 0.8 } },
		{ name = "Cinema", swatch = { C.Terra, rgb(60, 50, 48) },
		  cc = { Brightness = -0.02, Contrast = 0.2, Saturation = -0.05, TintColor = rgb(255, 238, 222) },
		  bloom = { Intensity = 0.8, Size = 32, Threshold = 1.2 }, rays = { Intensity = 0.12, Spread = 1 },
		  dof = { FarIntensity = 0.22, FocusDistance = 60, InFocusRadius = 45, NearIntensity = 0 } },
		{ name = "Neon", swatch = { C.Pink, rgb(150, 120, 230) },
		  cc = { Brightness = 0, Contrast = 0.18, Saturation = 0.45, TintColor = rgb(242, 228, 255) },
		  bloom = { Intensity = 1.2, Size = 40, Threshold = 0.9 } },
		{ name = "Retrô", swatch = { C.Butter, rgb(150, 120, 90) },
		  cc = { Brightness = 0.01, Contrast = 0.1, Saturation = -0.35, TintColor = rgb(255, 226, 192) },
		  bloom = { Intensity = 0.3, Size = 20, Threshold = 1.8 } },
	}
	Ext.TIMES, Ext.SKIES, Ext.SHADERS = TIMES, SKIES, SHADERS

	local function idxFmt(tbl)
		return function(i)
			return T(tbl[i].name)
		end
	end

	-- céu: tira o céu/atmosfera do jogo e coloca um estilo próprio
	local SKY = { moved = {}, atmo = nil }
	local function skyOff()
		if SKY.atmo then
			SKY.atmo:Destroy()
			SKY.atmo = nil
		end
		for inst, parent in pairs(SKY.moved) do
			pcall(function()
				inst.Parent = parent
			end)
		end
		table.clear(SKY.moved)
	end
	local function skyOn()
		skyOff()
		for _, d in ipairs(Lighting:GetChildren()) do
			if (d:IsA("Sky") or d:IsA("Atmosphere")) and not d:GetAttribute("SillyFx") then
				SKY.moved[d] = d.Parent
				d.Parent = nil
			end
		end
		local style = SKIES[Ext.sky]
		if style then
			local sky = Instance.new("Sky")
			for k, v in pairs(style.faces) do
				sky[k] = v
			end
			if style.sun then
				sky.SunAngularSize = style.sun
			end
			if style.noBodies then
				sky.CelestialBodiesShown = false
				sky.StarCount = 3000
			end
			sky:SetAttribute("SillyFx", true)
			sky.Parent = Lighting
			SKY.atmo = sky
		end
		return true
	end

	-- "shaders": efeitos de pós-processamento próprios
	local SH = { fx = {} }
	function Ext.makeShader(style, store)
		local function add(class, props)
			local ok, e = pcall(function()
				local x = Instance.new(class)
				for k, v in pairs(props) do
					x[k] = v
				end
				x:SetAttribute("SillyFx", true)
				x.Parent = Lighting
				return x
			end)
			if ok then
				table.insert(store, e)
			end
		end
		if style.cc then
			add("ColorCorrectionEffect", style.cc)
		end
		if style.bloom then
			add("BloomEffect", style.bloom)
		end
		if style.rays then
			add("SunRaysEffect", style.rays)
		end
		if style.dof then
			add("DepthOfFieldEffect", style.dof)
		end
	end
	local function shaderOff()
		for _, e in ipairs(SH.fx) do
			pcall(function()
				e:Destroy()
			end)
		end
		table.clear(SH.fx)
	end
	local function shaderOn()
		shaderOff()
		Ext.makeShader(SHADERS[Ext.shader], SH.fx)
		return #SH.fx > 0
	end

	-- FOV: reaplica se o jogo mudar, e acompanha troca de câmera
	local FOV = { conns = {}, cam = nil, orig = nil, guard = false }
	local function fovSet()
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		if FOV.cam ~= cam then
			if FOV.camConn then
				FOV.camConn:Disconnect()
			end
			FOV.cam, FOV.orig = cam, cam.FieldOfView
			FOV.camConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
				if FOV.guard or not Active.vis_fov then
					return
				end
				if math.abs(cam.FieldOfView - Ext.fov) > 0.05 then
					FOV.orig = cam.FieldOfView
					FOV.guard = true
					cam.FieldOfView = Ext.fov
					FOV.guard = false
				end
			end)
		end
		FOV.guard = true
		cam.FieldOfView = Ext.fov
		FOV.guard = false
	end
	local function fovOn()
		fovSet()
		table.insert(FOV.conns, Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			task.defer(fovSet)
		end))
		return Workspace.CurrentCamera ~= nil
	end
	local function fovOff()
		for _, c in ipairs(FOV.conns) do
			c:Disconnect()
		end
		table.clear(FOV.conns)
		if FOV.camConn then
			FOV.camConn:Disconnect()
			FOV.camConn = nil
		end
		if FOV.cam and FOV.orig then
			pcall(function()
				FOV.cam.FieldOfView = FOV.orig
			end)
		end
		FOV.cam, FOV.orig = nil, nil
	end

	-- ESP: Outline e Highlight (mesmo Highlight), Box, Nametag e Lines, cada um com cor e opacidade próprias
	local HL_COLORS = {
		{ "Salmão", C.Salmon }, { "Pêssego", C.Peach }, { "Amarelo", C.Gold }, { "Rosa", C.Pink },
		{ "Branco", C.White }, { "Verde", C.Good }, { "Azul", rgb(140, 190, 255) }, { "Roxo", rgb(196, 160, 255) },
	}
	local HL_ALPHA = { 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1 }
	Ext.HL_COLORS, Ext.HL_ALPHA = HL_COLORS, HL_ALPHA
	local ESP = { items = {}, conns = {}, rconn = nil, gui = nil, acc = 0 }
	local ESP_PARTS = { "hl", "tag", "box", "line" }
	local BOX_TOP, BOX_BOTTOM = Vector3.new(0, 2.8, 0), Vector3.new(0, -3.2, 0)

	-- Team check: só vale em jogos com times (Team definido); sem time, ninguém é aliado
	function ESP.mate(plr)
		local mine = LocalPlayer.Team
		return Active.vis_team == true and mine ~= nil and plr.Team == mine
	end

	local function espCol(k)
		local c = HL_COLORS[Ext.hl[k .. "Color"]] or HL_COLORS[1]
		return c[2]
	end
	local function espTr(k)
		return 1 - (HL_ALPHA[Ext.hl[k .. "Alpha"]] or 1)
	end
	local function espAny()
		return Active.vis_outline or Active.vis_highlight or Active.vis_box or Active.vis_name or Active.vis_lines
	end
	local function drop(it, k)
		if it[k] then
			it[k]:Destroy()
			it[k] = nil
		end
	end

	local function hlStyle(h)
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillColor = espCol("f")
		h.FillTransparency = Active.vis_highlight and espTr("f") or 1
		h.OutlineColor = espCol("o")
		h.OutlineTransparency = Active.vis_outline and espTr("o") or 1
	end

	-- cria, atualiza ou remove cada parte do jogador conforme os recursos ligados
	local function espSync(it)
		local char = it.char
		local mate = ESP.mate(it.plr)
		local alive = char ~= nil and char.Parent ~= nil and not mate
		local root = alive and char:FindFirstChild("HumanoidRootPart") or nil

		if alive and (Active.vis_outline or Active.vis_highlight) then
			if not (it.hl and it.hl.Parent) then
				drop(it, "hl")
				local h = Instance.new("Highlight")
				h.Name = "SillyHighlight"
				h:SetAttribute("SillyFx", true)
				h.Adornee = char
				h.Parent = char
				it.hl = h
			end
			hlStyle(it.hl)
		else
			drop(it, "hl")
		end

		if root and Active.vis_name then
			if not (it.tag and it.tag.Parent and it.tag.Adornee == root) then
				drop(it, "tag")
				local label = make("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Font = F.Bold,
					TextSize = 13,
					Text = it.name,
					TextStrokeColor3 = C.Black,
				})
				it.tag = make("BillboardGui", {
					Name = "SillyNametag",
					Adornee = root,
					AlwaysOnTop = true,
					LightInfluence = 0,
					ResetOnSpawn = false,
					MaxDistance = math.huge,
					Size = UDim2.fromOffset(180, 18),
					StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
					Parent = char,
				}, { label })
				it.tag:SetAttribute("SillyFx", true)
				it.label = label
			end
			it.label.TextColor3 = espCol("n")
			it.label.TextTransparency = espTr("n")
			it.label.TextStrokeTransparency = 0.4 + espTr("n") * 0.6
		else
			drop(it, "tag")
			it.label = nil
		end

		if Active.vis_box and ESP.gui and not mate then
			if not (it.box and it.box.Parent) then
				drop(it, "box")
				local st = make("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
				it.box = make("Frame", { Name = "Box", BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = ESP.gui }, { st })
				it.boxStroke = st
			end
			it.boxStroke.Color = espCol("b")
			it.boxStroke.Transparency = espTr("b")
		else
			drop(it, "box")
			it.boxStroke = nil
		end

		if Active.vis_lines and ESP.gui and not mate then
			if not (it.line and it.line.Parent) then
				drop(it, "line")
				it.line = make("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false, Parent = ESP.gui })
			end
			it.line.BackgroundColor3 = espCol("l")
			it.line.BackgroundTransparency = espTr("l")
		else
			drop(it, "line")
		end
	end

	-- Box e Lines seguem a câmera todo frame; o texto da Nametag atualiza 5 vezes por segundo
	local function espStep(dt)
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local vp, camPos = cam.ViewportSize, cam.CFrame.Position
		ESP.acc += dt
		local doName = ESP.acc >= 0.2
		if doName then
			ESP.acc = 0
		end
		for _, it in pairs(ESP.items) do
			local char = it.char
			local root = char and char.Parent and char:FindFirstChild("HumanoidRootPart")
			local rp = root and root.Position
			local c = rp and cam:WorldToViewportPoint(rp)
			local show = c ~= nil and c.Z > 0 and math.abs(c.X) < 1e4 and math.abs(c.Y) < 1e4
			if it.box then
				if show then
					local t = cam:WorldToViewportPoint(rp + BOX_TOP).Y
					local b = cam:WorldToViewportPoint(rp + BOX_BOTTOM).Y
					local h = math.abs(b - t)
					local w = h * 0.55
					it.box.Position = UDim2.fromOffset(c.X - w / 2, math.min(t, b))
					it.box.Size = UDim2.fromOffset(w, h)
				end
				it.box.Visible = show
			end
			if it.line then
				if show then
					local fx, fy = vp.X / 2, vp.Y
					local dx, dy = c.X - fx, c.Y - fy
					it.line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
					it.line.Position = UDim2.fromOffset(fx + dx / 2, fy + dy / 2)
					it.line.Rotation = math.deg(math.atan2(dy, dx))
				end
				it.line.Visible = show
			end
			if doName and it.label and rp then
				it.label.Text = it.name .. " · " .. math.floor((camPos - rp).Magnitude) .. "m"
			end
		end
	end

	local function espChar(plr, char)
		local it = ESP.items[plr]
		if not it then
			return
		end
		drop(it, "hl")
		drop(it, "tag")
		it.char = char
		espSync(it)
		task.spawn(function()
			char:WaitForChild("HumanoidRootPart", 10)
			if ESP.items[plr] == it and it.char == char then
				espSync(it)
			end
		end)
	end
	local function espTrack(plr)
		if plr == LocalPlayer or ESP.items[plr] then
			return
		end
		local it = { plr = plr, name = plr.DisplayName ~= "" and plr.DisplayName or plr.Name }
		ESP.items[plr] = it
		it.conn = plr.CharacterAdded:Connect(function(ch)
			espChar(plr, ch)
		end)
		it.tconn = plr:GetPropertyChangedSignal("Team"):Connect(function()
			espSync(it)
		end)
		if plr.Character then
			espChar(plr, plr.Character)
		end
	end
	local function espUntrack(plr)
		local it = ESP.items[plr]
		if not it then
			return
		end
		ESP.items[plr] = nil
		if it.conn then
			it.conn:Disconnect()
		end
		if it.tconn then
			it.tconn:Disconnect()
		end
		for _, k in ipairs(ESP_PARTS) do
			drop(it, k)
		end
	end
	local function espStop()
		if ESP.rconn then
			ESP.rconn:Disconnect()
			ESP.rconn = nil
		end
		for _, c in ipairs(ESP.conns) do
			c:Disconnect()
		end
		table.clear(ESP.conns)
		for plr in pairs(ESP.items) do
			espUntrack(plr)
		end
		if ESP.gui then
			ESP.gui:Destroy()
			ESP.gui = nil
		end
	end
	-- chamado ao ligar ou desligar qualquer recurso do ESP
	local function espUse()
		if not espAny() then
			espStop()
			return true
		end
		if not ESP.gui then
			ESP.gui = make("ScreenGui", {
				Name = "SillyEsp",
				ResetOnSpawn = false,
				IgnoreGuiInset = true,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				DisplayOrder = 900,
			})
			mount(ESP.gui)
		end
		if #ESP.conns == 0 then
			for _, plr in ipairs(Players:GetPlayers()) do
				espTrack(plr)
			end
			table.insert(ESP.conns, Players.PlayerAdded:Connect(espTrack))
			table.insert(ESP.conns, Players.PlayerRemoving:Connect(espUntrack))
			table.insert(ESP.conns, LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
				Ext.hlRestyle()
			end))
		end
		for _, it in pairs(ESP.items) do
			espSync(it)
		end
		local needLoop = Active.vis_box or Active.vis_lines or Active.vis_name
		if needLoop and not ESP.rconn then
			ESP.acc = 1
			ESP.rconn = RunService.RenderStepped:Connect(espStep)
		elseif not needLoop and ESP.rconn then
			ESP.rconn:Disconnect()
			ESP.rconn = nil
		end
		return true
	end
	local ESP_CUSTOM = { on = espUse, off = espUse }
	function Ext.hlRestyle()
		for _, it in pairs(ESP.items) do
			espSync(it)
		end
	end
	Ext.teamCustom = {
		on = function()
			Ext.hlRestyle()
			return true
		end,
		off = function()
			Ext.hlRestyle()
		end,
	}

	-- XRAY: paredes semi transparentes só para você. Usa LocalTransparencyModifier (não replica e não mexe no
	-- Transparency do jogo). "Parede" = peça ancorada, com colisão, visível, com alguma dimensão >= XR_MIN_SIZE,
	-- fora de Terrain e de modelos com Humanoid (jogadores e NPCs).
	do
		local XR = { parts = setmetatable({}, { __mode = "k" }), conn = nil, token = 0 }
		local XR_ALPHA, XR_MIN_SIZE = 0.6, 8
		local function xrWall(p)
			if not p:IsA("BasePart") or p:IsA("Terrain") then
				return false
			end
			if not (p.Anchored and p.CanCollide) or p.Transparency >= 0.95 then
				return false
			end
			local sz = p.Size
			if math.max(sz.X, sz.Y, sz.Z) < XR_MIN_SIZE then
				return false
			end
			local m = p:FindFirstAncestorOfClass("Model")
			return not (m and m:FindFirstChildOfClass("Humanoid"))
		end
		local function xrApply(p)
			if XR.parts[p] ~= nil then
				return
			end
			pcall(function()
				local orig = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = XR_ALPHA
				XR.parts[p] = orig
			end)
		end
		local function xrOff()
			XR.token += 1
			if XR.conn then
				XR.conn:Disconnect()
				XR.conn = nil
			end
			for p, orig in pairs(XR.parts) do
				pcall(function()
					p.LocalTransparencyModifier = orig
				end)
			end
			table.clear(XR.parts)
		end
		local function xrOn()
			local probe = Instance.new("Part")
			local okProbe = pcall(function()
				probe.LocalTransparencyModifier = XR_ALPHA
			end)
			probe:Destroy()
			if not okProbe then
				return false, "LocalTransparencyModifier indisponível"
			end
			XR.token += 1
			local token = XR.token
			XR.conn = Workspace.DescendantAdded:Connect(function(d)
				if XR.token == token and xrWall(d) then
					xrApply(d)
				end
			end)
			task.spawn(function()
				local n = 0
				for _, d in ipairs(Workspace:GetDescendants()) do
					if XR.token ~= token or Destroyed then
						return
					end
					if xrWall(d) then
						xrApply(d)
					end
					n += 1
					if n % 400 == 0 then
						task.wait()
					end
				end
			end)
			return true
		end
		Ext.xrayCustom = { on = xrOn, off = xrOff }
	end

	-- SKIN CHANGER (só no seu cliente): Headless e Korblox
	-- KORBLOX.asset: ID de catálogo do "Korblox Deathspeaker Right Leg" (rolimons.com/item/139607718; DevForum usa
	-- HumanoidDescription.RightLeg = 139607718). Os IDs dos meshes não ficam fixos: são lidos em tempo de execução
	-- de um rig montado com esse item.
	local KORBLOX = { asset = 139607718 }
	local KORBLOX_PARTS = { "RightUpperLeg", "RightLowerLeg", "RightFoot" }
	local SK = {
		rec = { headless = {}, korblox = {} },
		conns = { headless = {}, korblox = {} },
		hooked = setmetatable({}, { __mode = "k" }),
		charConn = nil, desc = nil, kmesh = nil, measuring = false, clones = {},
	}

	local function skTail(v)
		return tostring(v):match("(%d+)%s*$")
	end
	local function skWrite(inst, prop, val, loose)
		local function good()
			local cur = inst[prop]
			if cur == val then
				return true
			end
			if loose then
				local a = skTail(cur)
				return a ~= nil and a == skTail(val)
			end
			return false
		end
		pcall(function()
			inst[prop] = val
		end)
		if not good() and Env.sethiddenproperty then
			pcall(Env.sethiddenproperty, inst, prop, val)
		end
		return good()
	end
	local function skRemember(feature, inst, prop)
		local list = SK.rec[feature]
		for _, r in ipairs(list) do
			if r.inst == inst and r.prop == prop then
				return
			end
		end
		table.insert(list, { inst = inst, prop = prop, orig = inst[prop] })
	end
	local function skRestore(feature)
		for _, c in ipairs(SK.conns[feature]) do
			c:Disconnect()
		end
		table.clear(SK.conns[feature])
		for _, r in ipairs(SK.rec[feature]) do
			if r.inst.Parent then
				skWrite(r.inst, r.prop, r.orig, type(r.orig) == "string")
			end
		end
		table.clear(SK.rec[feature])
		if feature == "korblox" then
			for _, c in pairs(SK.clones) do
				c:Destroy()
			end
			table.clear(SK.clones)
		end
	end
	local function skFail(id, why)
		local st = G.Stat[id]
		if st then
			st.ok, st.err = false, why
		end
		if Hooks.toast then
			Hooks.toast(T(why), C.Warn)
		end
		if Hooks.changed then
			Hooks.changed()
		end
	end

	-- avatar real da conta (roupas, corpo, acessórios), independente do personagem vivo
	local function skBaseDesc()
		if not SK.desc then
			local ok, d = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(LocalPlayer.UserId)
			end)
			if ok and d then
				SK.desc = d
			end
		end
		return SK.desc
	end
	local function skBuildRig(desc)
		local ok, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		return ok and rig or nil
	end
	-- rig do preview: Korblox entra pela descrição; Headless esconde a cabeça do rig
	function Ext.skinRig()
		local base = skBaseDesc()
		if not base then
			return nil
		end
		local desc = base
		if Active.sk_korblox then
			desc = base:Clone()
			desc.RightLeg = KORBLOX.asset
		end
		local rig = skBuildRig(desc)
		if rig and Active.sk_headless then
			local head = rig:FindFirstChild("Head")
			if head then
				head.Transparency = 1
				for _, d in ipairs(head:GetChildren()) do
					if d:IsA("Decal") then
						d.Transparency = 1
					end
				end
			end
		end
		return rig
	end

	-- monta um rig só com a perna Korblox e guarda uma cópia de cada peça (RightUpperLeg, RightLowerLeg, RightFoot),
	-- já com mesh e textura carregados pelo próprio Roblox. Trocar o MeshId de uma peça viva não é suportado: o mesh
	-- novo é desenhado com a escala interna do antigo e a perna some. Por isso a Korblox entra como peças novas
	local function korbloxMeasure()
		if SK.kmesh then
			return SK.kmesh
		end
		if SK.measuring then
			for _ = 1, 100 do
				task.wait(0.1)
				if not SK.measuring then
					break
				end
			end
			return SK.kmesh
		end
		SK.measuring = true
		local d = Instance.new("HumanoidDescription")
		d.RightLeg = KORBLOX.asset
		local rig = skBuildRig(d)
		local data
		if rig then
			data = {}
			for _, name in ipairs(KORBLOX_PARTS) do
				local part = rig:FindFirstChild(name)
				local tpl = part and part:IsA("MeshPart") and part.MeshId ~= "" and part:Clone() or nil
				if not tpl then
					for _, t in pairs(data) do
						t:Destroy()
					end
					data = nil
					break
				end
				-- a junta do rig não serve: a peça vai ser colada ao esqueleto do seu personagem
				for _, c in ipairs(tpl:GetChildren()) do
					if c:IsA("Motor6D") then
						c:Destroy()
					end
				end
				data[name] = tpl
			end
			rig:Destroy()
		end
		d:Destroy()
		if data then
			local list = {}
			for _, tpl in pairs(data) do
				table.insert(list, tpl)
			end
			local done = false
			task.spawn(function()
				pcall(function()
					game:GetService("ContentProvider"):PreloadAsync(list)
				end)
				done = true
			end)
			local t0 = os.clock()
			while not done and os.clock() - t0 < 8 do
				task.wait(0.1)
			end
		end
		SK.kmesh = data
		SK.measuring = false
		return data
	end

	local function headlessApply(char)
		local head = char:FindFirstChild("Head")
		if not (head and head:IsA("BasePart")) then
			return false, "cabeça não encontrada"
		end
		local targets = { head }
		for _, d in ipairs(head:GetChildren()) do
			if d:IsA("Decal") then
				table.insert(targets, d)
			end
		end
		for _, t in ipairs(targets) do
			skRemember("headless", t, "Transparency")
			skWrite(t, "Transparency", 1, false)
			if not SK.hooked[t] then
				SK.hooked[t] = true
				table.insert(SK.conns.headless, t:GetPropertyChangedSignal("Transparency"):Connect(function()
					if Active.sk_headless and t.Transparency ~= 1 then
						skWrite(t, "Transparency", 1, false)
					end
				end))
			end
		end
		return true
	end

	-- usa só as peças já montadas (SK.kmesh); não yielda
	local function korbloxApply(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not (hum and hum.RigType == Enum.HumanoidRigType.R15) then
			return false, "Korblox precisa de avatar R15"
		end
		local data = SK.kmesh
		if not data then
			return false, "Korblox ainda não carregou"
		end
		local parts = {}
		for _, name in ipairs(KORBLOX_PARTS) do
			local part = char:FindFirstChild(name)
			if not (part and part:IsA("MeshPart")) then
				return false, "perna direita não encontrada"
			end
			parts[name] = part
		end
		for _, name in ipairs(KORBLOX_PARTS) do
			local part = parts[name]
			local old = SK.clones[name]
			if not (old and old.Parent == char) then
				if old then
					old:Destroy()
				end
				local clone = data[name]:Clone()
				if not clone then
					skRestore("korblox")
					return false, "não foi possível montar o Korblox (API de avatar indisponível)"
				end
				-- nome próprio: o personagem continua com uma única peça chamada RightUpperLeg etc.
				clone.Name = "Korblox_" .. name
				clone.Anchored = false
				clone.CanCollide = false
				clone.CanTouch = false
				clone.CanQuery = false
				clone.Massless = true
				clone.Color = part.Color
				clone.CFrame = part.CFrame
				local weld = Instance.new("Weld")
				weld.Part0 = part
				weld.Part1 = clone
				weld.Parent = clone
				clone.Parent = char
				SK.clones[name] = clone
				-- esconde a perna original (só no seu cliente) e impede o jogo de mostrá-la de volta
				skRemember("korblox", part, "Transparency")
				skWrite(part, "Transparency", 1, false)
				table.insert(SK.conns.korblox, part:GetPropertyChangedSignal("Transparency"):Connect(function()
					if Active.sk_korblox and part.Transparency ~= 1 then
						skWrite(part, "Transparency", 1, false)
					end
				end))
			end
		end
		return true
	end

	local function skApplyAll(char)
		if Active.sk_headless then
			headlessApply(char)
		end
		if Active.sk_korblox then
			if not SK.kmesh then
				korbloxMeasure()
			end
			if SK.kmesh then
				korbloxApply(char)
			end
		end
	end
	local function skCharAdded(char)
		char:WaitForChild("Humanoid", 10)
		char:WaitForChild("Head", 10)
		skRestore("headless")
		skRestore("korblox")
		task.wait(0.5)
		if LocalPlayer.Character ~= char or not (Active.sk_headless or Active.sk_korblox) then
			return
		end
		skApplyAll(char)
		task.wait(1.5) -- rosto e acessórios carregam depois
		if LocalPlayer.Character == char then
			skApplyAll(char)
		end
	end
	local function skConn()
		local any = Active.sk_headless or Active.sk_korblox
		if any and not SK.charConn then
			SK.charConn = LocalPlayer.CharacterAdded:Connect(function(ch)
				task.spawn(skCharAdded, ch)
			end)
		elseif not any and SK.charConn then
			SK.charConn:Disconnect()
			SK.charConn = nil
		end
	end
	local function skRefresh()
		if Ext.skinRefresh then
			Ext.skinRefresh()
		end
	end
	local function headlessOn()
		skConn()
		local ok, why = true, nil
		local char = LocalPlayer.Character
		if char then
			ok, why = headlessApply(char)
		end
		skRefresh()
		return ok, why
	end
	local function korbloxOn()
		skConn()
		if SK.kmesh then
			local ok, why = true, nil
			local char = LocalPlayer.Character
			if char then
				ok, why = korbloxApply(char)
			end
			skRefresh()
			return ok, why
		end
		task.spawn(function()
			local data = korbloxMeasure()
			if not Active.sk_korblox then
				return
			end
			if not data then
				skFail("sk_korblox", "não foi possível montar o Korblox (API de avatar indisponível)")
				return
			end
			local char = LocalPlayer.Character
			if char then
				local ok, why = korbloxApply(char)
				if not ok then
					skFail("sk_korblox", why)
				end
			end
			skRefresh()
		end)
		return true
	end
	local function skOff(feature)
		return function()
			skRestore(feature)
			skConn()
			skRefresh()
			return true
		end
	end
	local SK_HEADLESS = { on = headlessOn, off = skOff("headless") }
	local SK_KORBLOX = { on = korbloxOn, off = skOff("korblox") }

	local function playerT()
		return LocalPlayer
	end

	G.VISUAL_OPTIONS = {
		{ id = "vis_time", cat = "AMBIENTE", title = "Horário do dia",
		  desc = "Troca o horário só para você",
		  choices = { 1, 2, 3, 4, 5 }, choiceIndex = 2, fmt = idxFmt(TIMES),
		  onChoice = function(v)
			  Ext.time = v
			  Hooks.reapply(G.ById.vis_time)
		  end,
		  targets = { { lightingT, function()
			  return { ClockTime = TIMES[Ext.time].v }
		  end } } },
		{ id = "vis_fullbright", cat = "AMBIENTE", title = "Fullbright",
		  desc = "Tudo iluminado, sem cantos escuros",
		  targets = { { lightingT, {
			  Brightness = 2,
			  Ambient = rgb(178, 178, 178),
			  OutdoorAmbient = rgb(178, 178, 178),
			  ExposureCompensation = 0,
		  } } } },
		{ id = "vis_sky", cat = "AMBIENTE", title = "Trocar o céu",
		  desc = "Tira o céu do jogo e aplica um estilo",
		  choices = { 1, 2, 3, 4, 5 }, choiceIndex = 2, fmt = idxFmt(SKIES),
		  onChoice = function(v)
			  Ext.sky = v
			  if Active.vis_sky then
				  skyOn()
			  end
		  end,
		  custom = { on = skyOn, off = skyOff } },
		{ id = "vis_shader", cat = "AMBIENTE", title = "Shaders",
		  desc = "Cor, brilho e raios de sol mais bonitos (pesa no FPS)",
		  choices = { 1, 2, 3, 4, 5 }, choiceIndex = 1, fmt = idxFmt(SHADERS),
		  onChoice = function(v)
			  Ext.shader = v
			  if Active.vis_shader then
				  shaderOn()
			  end
		  end,
		  custom = { on = shaderOn, off = shaderOff } },

		{ id = "vis_fov", cat = "CÂMERA", title = "Campo de visão (FOV)",
		  desc = "Pode atrapalhar a mira com zoom de alguns jogos",
		  choices = { 70, 80, 90, 100, 110, 120 }, choiceIndex = 3,
		  fmt = function(v)
			  return v .. "°"
		  end,
		  onChoice = function(v)
			  Ext.fov = v
			  if Active.vis_fov then
				  fovSet()
			  end
		  end,
		  custom = { on = fovOn, off = fovOff } },
		{ id = "vis_nocollide", cat = "CÂMERA", title = "Câmera sem colisão",
		  desc = "Paredes ficam transparentes em vez de empurrar a câmera",
		  blockedText = "Este jogo controla a câmera",
		  targets = { { playerT, { DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam } } } },
		{ id = "vis_zoom", cat = "CÂMERA", title = "Zoom máximo maior",
		  desc = "Deixa afastar mais a câmera",
		  blockedText = "Este jogo controla a câmera",
		  choices = { 200, 400, 1000 }, choiceIndex = 2,
		  fmt = function(v)
			  return v .. " studs"
		  end,
		  onChoice = function(v)
			  Ext.zoom = v
			  Hooks.reapply(G.ById.vis_zoom)
		  end,
		  targets = { { playerT, function()
			  return { CameraMaxZoomDistance = Ext.zoom }
		  end } } },

		{ id = "vis_team", cat = "JOGADORES", title = "Team check",
		  desc = "O ESP ignora quem está no seu time", custom = Ext.teamCustom },
		{ id = "vis_xray", cat = "JOGADORES", title = "Xray",
		  desc = "Deixa as paredes semi transparentes · só você vê", custom = Ext.xrayCustom },
		{ id = "vis_outline", cat = "JOGADORES", title = "Outline",
		  desc = "Contorno dos jogadores através das paredes", custom = ESP_CUSTOM },
		{ id = "vis_highlight", cat = "JOGADORES", title = "Highlight",
		  desc = "Preenchimento dos jogadores através das paredes", custom = ESP_CUSTOM },
		{ id = "vis_box", cat = "JOGADORES", title = "Box",
		  desc = "Caixa 2D ao redor de cada jogador", custom = ESP_CUSTOM },
		{ id = "vis_name", cat = "JOGADORES", title = "Nametag",
		  desc = "Nome e distância acima de cada jogador", custom = ESP_CUSTOM },
		{ id = "vis_lines", cat = "JOGADORES", title = "Lines",
		  desc = "Linhas da parte de baixo da tela até cada jogador", custom = ESP_CUSTOM },
		{ id = "sk_headless", cat = "SKIN", title = "Headless",
		  desc = "Esconde cabeça e rosto · só você vê", custom = SK_HEADLESS },
		{ id = "sk_korblox", cat = "SKIN", title = "Korblox",
		  desc = "Perna direita Korblox · só você vê", custom = SK_KORBLOX },
	}
	for _, opt in ipairs(G.VISUAL_OPTIONS) do
		register(opt)
	end

	-- PROTEÇÃO ---------------------------------------------------------------
	-- anti-fling: outros jogadores não te empurram, e giros absurdos são cancelados
	local FL = { conns = {}, safe = nil, saves = 0, coll = setmetatable({}, { __mode = "k" }) }
	local function flOn()
		table.insert(FL.conns, RunService.Stepped:Connect(function()
			for _, plr in ipairs(Players:GetPlayers()) do
				local ch = plr ~= LocalPlayer and plr.Character
				if ch then
					for _, p in ipairs(ch:GetChildren()) do
						if p:IsA("BasePart") and p.CanCollide then
							if FL.coll[p] == nil then
								FL.coll[p] = true
							end
							p.CanCollide = false
						end
					end
				end
			end
		end))
		table.insert(FL.conns, RunService.Heartbeat:Connect(function()
			local ch = LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			local av, lv = root.AssemblyAngularVelocity, root.AssemblyLinearVelocity
			if av.Magnitude > 60 or lv.Magnitude > 600 then
				root.AssemblyAngularVelocity = Vector3.zero
				root.AssemblyLinearVelocity = Vector3.zero
				if FL.safe then
					root.CFrame = FL.safe
				end
				FL.saves += 1
			elseif av.Magnitude < 15 and lv.Magnitude < 150 then
				FL.safe = root.CFrame
			end
		end))
		return true
	end
	local function flOff()
		for _, c in ipairs(FL.conns) do
			c:Disconnect()
		end
		table.clear(FL.conns)
		for p in pairs(FL.coll) do
			pcall(function()
				p.CanCollide = true
			end)
		end
		table.clear(FL.coll)
		FL.safe = nil
	end

	-- modo streamer: esconde nomes acima das cabeças e a lista de jogadores
	local STR = { store = {}, conns = {}, list = nil }
	local function strHum(h)
		if h:IsA("Humanoid") then
			if STR.store[h] == nil then
				STR.store[h] = h.DisplayDistanceType
			end
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	local function strChar(char)
		for _, d in ipairs(char:GetDescendants()) do
			pcall(strHum, d)
		end
		table.insert(STR.conns, char.DescendantAdded:Connect(function(d)
			pcall(strHum, d)
		end))
	end
	local function strPlr(plr)
		if plr.Character then
			strChar(plr.Character)
		end
		table.insert(STR.conns, plr.CharacterAdded:Connect(strChar))
	end
	local function strOn()
		Ext.streamer = true
		for _, plr in ipairs(Players:GetPlayers()) do
			strPlr(plr)
		end
		table.insert(STR.conns, Players.PlayerAdded:Connect(strPlr))
		pcall(function()
			STR.list = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		return true
	end
	local function strOff()
		Ext.streamer = false
		for _, c in ipairs(STR.conns) do
			c:Disconnect()
		end
		table.clear(STR.conns)
		for h, v in pairs(STR.store) do
			pcall(function()
				h.DisplayDistanceType = v
			end)
		end
		table.clear(STR.store)
		if STR.list ~= nil then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, STR.list)
			end)
			STR.list = nil
		end
	end

	local protect = {
		{ id = "antifling", cat = "PROTEÇÃO", tab = "protect", title = "Anti-fling",
		  desc = "Ninguém consegue te arremessar encostando em você",
		  statusText = function()
			  return T("Ativo") .. " · " .. FL.saves .. " " .. T("arremessos bloqueados")
		  end,
		  custom = { on = flOn, off = flOff } },
		{ id = "antilag", cat = "PROTEÇÃO", tab = "protect", title = "Anti-lag de efeitos",
		  desc = "Limita partículas e feixes exagerados (inclusive dos outros)",
		  unit = { "efeito limitado", "efeitos limitados" },
		  classes = {
			  { "ParticleEmitter", function(inst)
				  if inst.Rate > 25 then
					  return { Rate = 25 }
				  end
			  end },
			  { "Beam", function(inst)
				  if inst.Segments > 10 then
					  return { Segments = 10 }
				  end
			  end },
		  } },
		{ id = "anticrash", cat = "PROTEÇÃO", tab = "protect", title = "Anti-crash",
		  desc = "Bloqueia spam de efeitos, sons e explosões que travam o jogo",
		  statusText = function()
			  return T("Ativo") .. " · " .. Ext.ac.blocked .. " " .. T("bloqueados")
		  end,
		  custom = { on = function()
			  return Ext.acOn()
		  end, off = function()
			  Ext.acOff()
		  end } },
		{ id = "streamer", cat = "PRIVACIDADE", tab = "protect", title = "Modo streamer",
		  desc = "Esconde nomes, a lista de jogadores e o ID do servidor",
		  custom = { on = strOn, off = strOff } },
	}
	for _, opt in ipairs(protect) do
		register(opt)
	end
	G.PROTECT_LIST = { G.ById.antifling, G.ById.antiafk, G.ById.reconnect, G.ById.antilag, G.ById.anticrash, G.ById.streamer }
end)

--------------------------------------------------------------------------
-- ANTI-CRASH: segura spam de efeitos, sons e explosões criados em massa (travamento por sobrecarga)
--------------------------------------------------------------------------
Ext.ac = { blocked = 0, conns = {}, st = { win = {}, hold = {} } }
-- limite de instâncias novas por segundo, por classe; passou disso, a classe fica bloqueada por 3 segundos
Ext.AC_LIMITS = {
	ParticleEmitter = 80, Sound = 40, Explosion = 20, Fire = 80, Smoke = 80, Sparkles = 80,
	Beam = 100, Trail = 100, PointLight = 150, SpotLight = 150, SurfaceLight = 150,
	Decal = 1500, Texture = 1500, BillboardGui = 300, SurfaceGui = 300, ForceField = 60,
}

-- true quando a instância nova deve ser bloqueada (janela de 1 s por classe)
function Ext.acCheck(st, class, now, limits)
	local limit = limits[class]
	if not limit then
		return false
	end
	local w = st.win[class]
	if not w or now - w.t0 >= 1 then
		w = { t0 = now, n = 0 }
		st.win[class] = w
	end
	w.n += 1
	if w.n > limit then
		st.hold[class] = now + 3
	end
	local h = st.hold[class]
	return h ~= nil and now < h
end

Ext.run(function()
	local function onAdded(inst)
		if not Ext.AC_LIMITS[inst.ClassName] or inst:GetAttribute("SillyFx") then
			return
		end
		local ch = LocalPlayer.Character
		if ch and inst:IsDescendantOf(ch) then
			return
		end
		if Ext.acCheck(Ext.ac.st, inst.ClassName, os.clock(), Ext.AC_LIMITS) then
			Ext.ac.blocked += 1
			pcall(inst.Destroy, inst)
		end
	end
	function Ext.acOn()
		Ext.ac.blocked = 0
		table.clear(Ext.ac.st.win)
		table.clear(Ext.ac.st.hold)
		for _, root in ipairs({ Workspace, game:GetService("SoundService"), game:GetService("Lighting") }) do
			table.insert(Ext.ac.conns, root.DescendantAdded:Connect(onAdded))
		end
		return true
	end
	function Ext.acOff()
		for _, c in ipairs(Ext.ac.conns) do
			c:Disconnect()
		end
		table.clear(Ext.ac.conns)
	end
end)

--------------------------------------------------------------------------
-- REDE: FFlags de rede, aliviar o aparelho à distância e servidor
--------------------------------------------------------------------------
Ext.run(function()
	local function ffNet(id, title, desc, flags)
		return {
			id = id, cat = "FFLAGS EXPERIMENTAIS · REDE", tab = "network", title = title, exec = true,
			desc = desc, ffFlags = flags, noPreset = true,
			locked = Ext.FF.count(flags) == 0,
			custom = {
				on = function()
					return Ext.FF.set(id, flags)
				end,
				off = function()
					Ext.FF.reset(id, flags)
				end,
			},
		}
	end

	local function myRoot()
		local ch = LocalPlayer.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end
	local function camPos()
		local cam = Workspace.CurrentCamera
		return cam and cam.CFrame.Position
	end

	-- animações só de perto: congela (velocidade 0) quem está longe e solta quando chega perto
	local FA = { dist = 80, frozen = setmetatable({}, { __mode = "k" }), token = 0, count = 0 }
	local function faOn()
		FA.token += 1
		local my = FA.token
		task.spawn(function()
			while G.ById and Active.far_anim and FA.token == my and not Destroyed do
				local origin = camPos()
				local n = 0
				if origin then
					for _, plr in ipairs(Players:GetPlayers()) do
						local ch = plr ~= LocalPlayer and plr.Character
						local root = ch and ch:FindFirstChild("HumanoidRootPart")
						local hum = ch and ch:FindFirstChildOfClass("Humanoid")
						local animator = hum and hum:FindFirstChildOfClass("Animator")
						if root and animator then
							local far = (root.Position - origin).Magnitude > FA.dist
							if far then
								n += 1
							end
							for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
								if far and FA.frozen[t] == nil then
									FA.frozen[t] = t.Speed
									pcall(function()
										t:AdjustSpeed(0)
									end)
								elseif not far and FA.frozen[t] ~= nil then
									local sp = FA.frozen[t]
									FA.frozen[t] = nil
									pcall(function()
										t:AdjustSpeed(sp)
									end)
								end
							end
						end
					end
				end
				FA.count = n
				task.wait(0.5)
			end
		end)
		return true
	end
	local function faOff()
		FA.token += 1
		for t, sp in pairs(FA.frozen) do
			pcall(function()
				t:AdjustSpeed(sp)
			end)
		end
		table.clear(FA.frozen)
		FA.count = 0
	end

	-- jogadores distantes somem (só para você)
	local FC = { dist = 150, store = {}, token = 0, count = 0 }
	local function fcHide(ch, hide)
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then
				if hide then
					if FC.store[d] == nil then
						FC.store[d] = d.LocalTransparencyModifier
					end
					d.LocalTransparencyModifier = 1
				elseif FC.store[d] ~= nil then
					d.LocalTransparencyModifier = FC.store[d]
					FC.store[d] = nil
				end
			end
		end
	end
	local function fcOn()
		FC.token += 1
		local my = FC.token
		task.spawn(function()
			while Active.far_chars and FC.token == my and not Destroyed do
				local origin = camPos()
				local n = 0
				if origin then
					for _, plr in ipairs(Players:GetPlayers()) do
						local ch = plr ~= LocalPlayer and plr.Character
						local root = ch and ch:FindFirstChild("HumanoidRootPart")
						if root then
							local far = (root.Position - origin).Magnitude > FC.dist
							if far then
								n += 1
							end
							pcall(fcHide, ch, far)
						end
					end
				end
				FC.count = n
				task.wait(0.6)
			end
		end)
		return true
	end
	local function fcOff()
		FC.token += 1
		for p, v in pairs(FC.store) do
			pcall(function()
				p.LocalTransparencyModifier = v
			end)
		end
		table.clear(FC.store)
		FC.count = 0
	end

	-- efeitos só de perto: partículas, trilhas, feixes, fogo e fumaça longe ficam desligados
	local FX = { dist = 120, store = {}, token = 0, count = 0 }
	local FX_CLASSES = { "ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles" }
	local function fxPos(e)
		local p = e.Parent
		if p and p:IsA("Attachment") then
			return p.WorldPosition
		elseif p and p:IsA("BasePart") then
			return p.Position
		end
		return nil
	end
	local function fxOn()
		FX.token += 1
		local my = FX.token
		task.spawn(function()
			local list, refreshAt, idx = {}, 0, 1
			while Active.far_fx and FX.token == my and not Destroyed do
				if os.clock() >= refreshAt then
					list = {}
					for _, d in ipairs(Workspace:GetDescendants()) do
						for _, c in ipairs(FX_CLASSES) do
							if d:IsA(c) and not d:GetAttribute("SillyFx") then
								list[#list + 1] = d
								break
							end
						end
					end
					refreshAt, idx = os.clock() + 10, 1
				end
				local origin = camPos()
				if origin then
					local stop = math.min(#list, idx + 400)
					for i = idx, stop do
						local e = list[i]
						local pos = e.Parent and fxPos(e)
						if pos then
							local far = (pos - origin).Magnitude > FX.dist
							if far and FX.store[e] == nil then
								FX.store[e] = e.Enabled
								FX.count += 1
								pcall(function()
									e.Enabled = false
								end)
							elseif not far and FX.store[e] ~= nil then
								local v = FX.store[e]
								FX.store[e] = nil
								FX.count -= 1
								pcall(function()
									e.Enabled = v
								end)
							end
						end
					end
					idx = stop + 1
					if idx > #list then
						idx = 1
					end
				end
				task.wait(0.2)
			end
		end)
		return true
	end
	local function fxOff()
		FX.token += 1
		for e, v in pairs(FX.store) do
			pcall(function()
				e.Enabled = v
			end)
		end
		table.clear(FX.store)
		FX.count = 0
	end

	-- trocar de servidor sozinho quando o ping ficar alto
	local AS = { limit = 200, token = 0, highSince = nil }
	local function asOn()
		AS.token += 1
		local my = AS.token
		task.spawn(function()
			while Active.auto_server and AS.token == my and not Destroyed do
				task.wait(5)
				local p = Ext.pings
				local avg = 0
				for _, v in ipairs(p) do
					avg += v
				end
				avg = #p > 0 and avg / #p or 0
				if #p >= 8 and avg > AS.limit then
					AS.highSince = AS.highSince or os.clock()
					if os.clock() - AS.highSince > 30 and Ext.searchServers then
						AS.highSince = nil
						Hooks.toast(T("Ping alto há 30 s · procurando servidor melhor"), C.Warn)
						Ext.searchServers("ping")
						task.wait(60)
					end
				else
					AS.highSince = nil
				end
			end
		end)
		return true
	end
	local function asOff()
		AS.token += 1
		AS.highSince = nil
	end

	-- alerta de lag
	local LA = { token = 0, last = 0 }
	local function laOn()
		LA.token += 1
		local my = LA.token
		task.spawn(function()
			local wasLag = false
			while Active.lag_alert and LA.token == my and not Destroyed do
				task.wait(2)
				local label, color = Ext.stability()
				local lag = color == C.Warn
				if lag and not wasLag and os.clock() - LA.last > 20 then
					LA.last = os.clock()
					Hooks.toast(T("Conexão com lag agora") .. " · " .. label, C.Warn)
				end
				wasLag = lag
			end
		end)
		return true
	end
	local function laOff()
		LA.token += 1
	end

	local function distFmt(v)
		return v .. " studs"
	end
	G.NETWORK_OPTIONS = {
		ffNet("net_route", "Roteamento e atualização do servidor", "Combina flags comunitárias de transporte, roteamento e frequência de atualização. Não encurta a rota física até o servidor.",
			{ FFlagOptimizeNetwork = "true", FFlagOptimizeNetworkRouting = "true", FFlagOptimizeNetworkTransport = "true", FFlagOptimizeServerTickRate = "true", DFIntServerPhysicsUpdateRate = 60, DFIntServerTickRate = 60 }),
		ffNet("net_mtu", "Tamanho dos pacotes (MTU 900)", "Testa MTU menor. Um valor inadequado pode aumentar fragmentação, perda de pacotes ou falhas de conexão.",
			{ DFIntConnectionMTUSize = 900 }),
		ffNet("net_resend", "Buffer e reenvio de pacotes", "Altera buffer e ciclo de reenvio RakNet. Pode aumentar uso de CPU ou piorar a conexão.",
			{ FIntRakNetResendBufferArrayLength = 128, DFIntRakNetLoopMs = 1, DFIntRakNetResendRttMultiple = 1 }),
		ffNet("net_ping", "Medição e limite de ping", "Altera parâmetros internos de medição. Não reduz a latência física da sua rota.",
			{ DFIntRaknetBandwidthPingSendEveryXSeconds = 1, DFIntOptimizePingThreshold = 50, DFIntRaknetBandwidthInfluxHundredthsPercentageV2 = 10000 }),
		ffNet("net_update", "Atualização de jogadores", "Altera frequência e fila de atualização dos personagens. Pode aumentar tráfego ou carga do cliente.",
			{ DFIntPlayerNetworkUpdateRate = 60, DFIntPlayerNetworkUpdateQueueSize = 20 }),
		ffNet("net_prediction", "Previsão e tolerância de rede", "Parâmetros comunitários de previsão. O efeito e os valores ideais não são confirmados pela Roblox.",
			{ DFIntNetworkPrediction = 120, DFIntNetworkLatencyTolerance = 1, DFIntMinimalNetworkPrediction = 0.1 }),
		ffNet("net_packet_queue", "Fila e processamento de pacotes", "Mexe nos limites internos de processamento e na fila de replicação. Pode aumentar carga de CPU ou causar instabilidade.",
			{ DFIntLargePacketQueueSizeCutoffMB = 1000, DFIntMaxProcessPacketsJobScaling = 10000, DFIntMaxProcessPacketsStepsAccumulated = 0, DFIntMaxProcessPacketsStepsPerCyclic = 5000, DFIntMegaReplicatorNetworkQualityProcessorUnit = 10 }),
		ffNet("net_packet_codec", "Limites de pacotes do codec", "Altera limites internos de pacotes recebidos e quadros enviados. Valores excessivos podem aumentar consumo de recursos.",
			{ DFIntCodecMaxIncomingPackets = 100, DFIntCodecMaxOutgoingFrames = 10000 }),
		ffNet("net_loop_wait", "Espera dos ciclos de rede", "Altera tempos de espera dos ciclos de recebimento e atualização. Pode não ter efeito ou piorar a resposta.",
			{ DFIntWaitOnRecvFromLoopEndedMS = 100, DFIntWaitOnUpdateNetworkLoopEndedMS = 100 }),

		{ id = "far_anim", cat = "ALIVIAR O APARELHO", tab = "network", title = "Animações só de perto",
		  desc = "Quem está longe fica parado até chegar perto",
		  choices = { 40, 80, 150 }, choiceIndex = 2, fmt = distFmt,
		  onChoice = function(v)
			  FA.dist = v
		  end,
		  statusText = function()
			  return T("Ativo") .. " · " .. FA.count .. " " .. T(FA.count == 1 and "jogador parado" or "jogadores parados")
		  end,
		  custom = { on = faOn, off = faOff } },
		{ id = "far_chars", cat = "ALIVIAR O APARELHO", tab = "network", title = "Esconder jogadores distantes",
		  desc = "Personagens longe somem (só para você)",
		  choices = { 80, 150, 300 }, choiceIndex = 2, fmt = distFmt,
		  onChoice = function(v)
			  FC.dist = v
		  end,
		  statusText = function()
			  return T("Ativo") .. " · " .. FC.count .. " " .. T(FC.count == 1 and "jogador escondido" or "jogadores escondidos")
		  end,
		  custom = { on = fcOn, off = fcOff } },
		{ id = "far_fx", cat = "ALIVIAR O APARELHO", tab = "network", title = "Efeitos só de perto",
		  desc = "Partículas, fogo e fumaça longe ficam desligados",
		  choices = { 60, 120, 250 }, choiceIndex = 2, fmt = distFmt,
		  onChoice = function(v)
			  FX.dist = v
		  end,
		  statusText = function()
			  return T("Ativo") .. " · " .. fmtNum(FX.count) .. " " .. T("efeitos desligados")
		  end,
		  custom = { on = fxOn, off = fxOff } },

		{ id = "auto_server", cat = "SERVIDOR", tab = "network", title = "Trocar de servidor se o ping passar de",
		  desc = Env.studio and "Indisponível no Studio" or "Após 30 s de ping alto, tenta entrar em servidor com ping estimado menor; não garante melhora",
		  choices = { 150, 200, 300 }, choiceIndex = 2,
		  fmt = function(v)
			  return v .. " ms"
		  end,
		  onChoice = function(v)
			  AS.limit = v
		  end,
		  statusText = function()
			  return T("Ativo · vigiando o ping")
		  end,
		  custom = { on = asOn, off = asOff } },
		{ id = "lag_alert", cat = "SERVIDOR", tab = "network", title = "Alerta de lag",
		  desc = "Avisa quando a conexão começar a oscilar",
		  custom = { on = laOn, off = laOff } },
	}
	for _, opt in ipairs(G.NETWORK_OPTIONS) do
		register(opt)
	end
end)

--------------------------------------------------------------------------
-- APLICAR / RESTAURAR
--------------------------------------------------------------------------
-- verify = lê de volta depois de escrever (alvos únicos: Lighting, Terrain, qualidade)
local function applyProps(id, inst, props, verify)
	local store, stat = G.Saved[id], G.Stat[id]
	local rec = store[inst]
	if not rec then
		rec = {}
		store[inst] = rec
		stat.items += 1
	end
	for prop, value in pairs(props) do
		if rec[prop] == nil then
			local ok, cur = pcall(getProp, inst, prop)
			if not ok and Env.gethiddenproperty then
				ok, cur = pcall(Env.gethiddenproperty, inst, prop)
			end
			if ok then
				rec[prop] = cur
			end
		end
		local ok, err = pcall(setProp, inst, prop, value)
		if not ok and Env.sethiddenproperty then
			-- executor: força propriedades que o Roblox não deixa mudar por script
			local ok2, err2 = pcall(Env.sethiddenproperty, inst, prop, value)
			ok, err = ok2, ok2 and nil or (tostring(err) .. " | hidden: " .. tostring(err2))
		end
		if ok and verify then
			local okGet, now = pcall(getProp, inst, prop)
			ok = okGet and same(now, value)
			if not ok then
				err = "não fixou (" .. tostring(now) .. ")"
			end
		end
		if not ok then
			stat.failed += 1
			stat.why = tostring(inst.Name) .. "." .. tostring(prop) .. ": " .. tostring(err):gsub("^.-:%d+: ", "")
		end
	end
end

local function clearWatchers(id)
	for _, c in ipairs(G.Watchers[id]) do
		c:Disconnect()
	end
	table.clear(G.Watchers[id])
end

-- se o jogo mudar de volta (ex.: ciclo dia/noite mexendo na neblina),
-- o novo valor vira o "original" e a otimização é reaplicada
G.Guard = false
local function watchTarget(id, inst, props)
	for prop, value in pairs(props) do
		local ok, sig = pcall(function()
			return inst:GetPropertyChangedSignal(prop)
		end)
		if ok then
			table.insert(G.Watchers[id], sig:Connect(function()
				if G.Guard or not Active[id] then
					return
				end
				local okv, cur = pcall(getProp, inst, prop)
				if not okv or same(cur, value) then
					return
				end
				local rec = G.Saved[id][inst]
				if rec then
					rec[prop] = cur
				end
				G.Guard = true
				pcall(setProp, inst, prop, value)
				G.Guard = false
			end))
		end
	end
end

local function applyTargets(opt)
	clearWatchers(opt.id)
	G.Stat[opt.id].failed = 0
	for _, t in ipairs(opt.targets) do
		local okI, inst = pcall(t[1])
		if okI and inst then
			local props = t[2]
			if type(props) == "function" then
				props = props()
			end
			applyProps(opt.id, inst, props, true)
			watchTarget(opt.id, inst, props)
		else
			G.Stat[opt.id].failed += 1
		end
	end
end

-- reaplica alvos quando uma escolha muda (horário, zoom, qualidade…)
Hooks.reapply = function(opt)
	if Active[opt.id] then
		applyTargets(opt)
	end
	if Hooks.changed then
		Hooks.changed()
	end
end

local function applyClassRules(inst, opt)
	for _, r in ipairs(opt.classes) do
		if inst:IsA(r[1]) and not (r.skip and r.skip(inst)) and not inst:GetAttribute("SillyFx") then
			local props = r[2]
			if type(props) == "function" then
				local ok, res = pcall(props, inst)
				props = ok and res or nil
			end
			if props then
				applyProps(opt.id, inst, props)
			end
		end
	end
end

local function restore(opt, sync)
	local store = G.Saved[opt.id]
	local items = {}
	for inst, rec in pairs(store) do
		items[#items + 1] = { inst, rec }
	end
	local function run()
		G.Guard = true
		for i, item in ipairs(items) do
			if not sync and (Active[opt.id] or Destroyed) then
				break
			end
			for prop, orig in pairs(item[2]) do
				if not pcall(setProp, item[1], prop, orig) and Env.sethiddenproperty then
					pcall(Env.sethiddenproperty, item[1], prop, orig)
				end
			end
			store[item[1]] = nil
			if not sync and i % 800 == 0 then
				G.Guard = false
				task.wait()
				G.Guard = true
			end
		end
		G.Guard = false
	end
	if sync then
		run()
	else
		task.spawn(run)
	end
end

local function scanRoots()
	local roots = { Workspace, Lighting, SoundService }
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		roots[#roots + 1] = pg
	end
	return roots
end

G.scanSerial = 0
local function scan(optList)
	if #optList == 0 then
		return
	end
	G.scanSerial += 1
	local my = G.scanSerial
	for _, opt in ipairs(optList) do
		G.Scanning[opt.id] = my
	end
	task.spawn(function()
		local n = 0
		for _, root in ipairs(scanRoots()) do
			local ok, desc = pcall(root.GetDescendants, root)
			if ok then
				for _, inst in ipairs(desc) do
					if Destroyed then
						return
					end
					for _, opt in ipairs(optList) do
						if Active[opt.id] then
							applyClassRules(inst, opt)
						end
					end
					n += 1
					if n % 1200 == 0 then
						task.wait()
					end
				end
			end
		end
		for _, opt in ipairs(optList) do
			if G.Scanning[opt.id] == my then
				G.Scanning[opt.id] = nil
			end
		end
	end)
end

local function handleNew(inst)
	for _, opt in ipairs(G.ClassOptions) do
		if Active[opt.id] then
			applyClassRules(inst, opt)
		end
	end
end
track(Workspace.DescendantAdded:Connect(handleNew))
track(Lighting.DescendantAdded:Connect(handleNew))
track(SoundService.DescendantAdded:Connect(handleNew))
task.spawn(function()
	local pg = LocalPlayer:WaitForChild("PlayerGui", 30)
	if pg and not Destroyed then
		track(pg.DescendantAdded:Connect(handleNew))
	end
end)

local function setOptions(map)
	local toScan = {}
	for id, v in pairs(map) do
		local opt = G.ById[id]
		if opt and v and opt.locked then
			opt = nil -- opção sem suporte neste executor nunca liga
		end
		if opt and Active[id] ~= v then
			Active[id] = v
			local s = G.Stat[id]
			s.failed, s.ok = 0, nil
			if v then
				local n = 0
				for _ in pairs(G.Saved[id]) do
					n += 1
				end
				s.items = n
				if opt.targets then
					applyTargets(opt)
				end
				if opt.classes then
					table.insert(toScan, opt)
				end
				if opt.custom then
					local ok, res, why = pcall(opt.custom.on)
					s.ok = ok and res ~= false
					s.err = nil
					if not s.ok then
						s.err = tostring(not ok and res or why or "")
						s.err = s.err:gsub("^.-:%d+: ", "")
						warn("[Silly Optimizer] " .. tostring(opt.id) .. ": " .. s.err)
						Ext.errLog = Ext.errLog or {}
						Ext.errLog[opt.id] = s.err
						-- FFlag incompatível: a opção permanece visível, mas fica bloqueada
						if opt.ffFlags and Ext.FF.count(opt.ffFlags) == 0 then
							opt.locked = true
							Active[id] = false
							task.defer(function()
								-- Mantém a opção visível, mas desabilitada e identificada como incompatível.
								local row = G.OptionRows[id]
								if row and row.SetLocked then row.SetLocked(true) end
								if Hooks.changed then Hooks.changed() end
								if Hooks.toast then
									Hooks.toast(T("Esse ajuste não é compatível com esta versão e ficou desabilitado"), C.Warn)
								end
							end)
						end
					end
				end
			else
				s.items = 0
				G.Scanning[id] = nil
				clearWatchers(id)
				restore(opt, false)
				if opt.custom then
					pcall(opt.custom.off)
				end
			end
		end
	end
	scan(toScan)
	local anyFarm = false
	for id in pairs(G.FarmIds) do
		if Active[id] then
			anyFarm = true
			break
		end
	end
	G.FarmSince = anyFarm and (G.FarmSince or os.clock()) or nil
	if Hooks.changed then
		Hooks.changed()
	end
end

-- texto e tipo do estado de cada opção (o que aparece embaixo do título)
local function statusOf(id)
	local opt, s = G.ById[id], G.Stat[id]
	if opt and opt.locked then
		return T("Indisponível neste executor/versão do Roblox"), "warn"
	end
	if not Active[id] then
		return T("Desligado"), "off"
	end
	if opt.custom then
		if s.ok == false then
			local e = s.err and s.err ~= "" and string.sub(s.err, 1, 48) or nil
			return T("Não funcionou aqui") .. (e and (" · " .. e) or ""), "warn"
		end
		if opt.statusText then
			local ok, t = pcall(opt.statusText)
			if ok and t then
				return t, "on"
			end
		end
		return T("Ativo"), "on"
	end
	if G.Scanning[id] then
		return T("Aplicando…"), "busy"
	end
	if opt.targets then
		if s.failed > 0 then
			return T(opt.blockedText or "Sem efeito neste jogo"), "warn"
		end
		return T("Ativo"), "on"
	end
	if s.items == 0 then
		return T("Ativo · nada disso neste mapa"), "on"
	end
	local unit = opt.unit or { "objeto", "objetos" }
	local t = T("Ativo") .. " · " .. fmtNum(s.items) .. " " .. T(s.items == 1 and unit[1] or unit[2])
	if s.failed > 0 then
		t = t .. " · " .. fmtNum(s.failed) .. " " .. T("bloqueados")
	end
	return t, "on"
end

local function countActive(idList)
	local n = 0
	for _, opt in ipairs(idList) do
		if Active[opt.id] then
			n += 1
		end
	end
	return n
end

-- Opções bloqueadas continuam visíveis na lista, mas não entram no total que pode ser ativado.
local function countAvailable(idList)
	local n = 0
	for _, opt in ipairs(idList) do
		if not opt.locked then
			n += 1
		end
	end
	return n
end

local function countAvailableActive(idList)
	local n = 0
	for _, opt in ipairs(idList) do
		if not opt.locked and Active[opt.id] then
			n += 1
		end
	end
	return n
end

--------------------------------------------------------------------------
-- PRESETS
--------------------------------------------------------------------------
-- G.PRESETS fica em G
do
local softList = { "fog", "post_fx", "water_waves", "water_reflect", "reflections", "reverb", "shadows", "quality" }
local mediumList = table.clone(softList)
for _, id in ipairs({ "particles", "fire_smoke", "part_shadows", "grass", "reflectance" }) do
	table.insert(mediumList, id)
end
local extremeList = table.clone(mediumList)
for _, id in ipairs({ "atmosphere", "lights", "sky", "materials", "mesh_fidelity" }) do
	table.insert(extremeList, id)
end
local potatoList = {}
for _, opt in ipairs(OPTIONS) do
	if not opt.noPreset then
		potatoList[#potatoList + 1] = opt.id
	end
end

G.PRESETS = {
	{ id = "soft", name = "Soft", icon = "preset_soft", level = 1, quality = 5, list = softList, accent = C.Salmon,
	  desc = "Mantém o visual bonito. Tira neblina, pós-processamento, água animada e sombras globais." },
	{ id = "medium", name = "Medium", icon = "preset_medium", level = 2, quality = 3, list = mediumList, accent = C.Salmon,
	  desc = "Equilíbrio entre visual e FPS. Soma partículas, fogo, grama e sombra dos objetos." },
	{ id = "high", name = "High", icon = "preset_high", level = 3, quality = 1, list = extremeList, accent = C.Salmon,
	  desc = "FPS alto. Remove luzes, atmosfera e céu, deixa materiais lisos e malhas simples." },
	{ id = "extreme", name = "Extreme", icon = "preset_extreme", level = 4, quality = 1, list = potatoList, accent = C.Salmon,
	  desc = Env.setfflag and "Tudo no mínimo + ajustes de executor (FFlags e iluminação forçada). Máximo de FPS."
		  or "Tudo no mínimo. No executor também força FFlags e iluminação leve." },
}
end

local State = { preset = nil }

local function setChoice(opt, value, silent)
	for i, v in ipairs(opt.choices) do
		if v == value then
			opt.choiceIndex = i
			if opt.stepper then
				opt.stepper.Set(i, true)
			end
			if opt.onChoice and not silent then
				opt.onChoice(v)
			end
			return true
		end
	end
	return false
end

G.ById.quality.onChoice = function(v)
	G.QualityChoice = v
	if Active.quality then
		G.Stat.quality.failed = 0
		applyTargets(G.ById.quality)
	end
	if Hooks.changed then
		Hooks.changed()
	end
end

local applyPreset
applyPreset = function(p)
	local inList = {}
	if p then
		for _, id in ipairs(p.list) do
			inList[id] = true
		end
		setChoice(G.ById.quality, p.quality)
	end
	local map = {}
	for _, opt in ipairs(OPTIONS) do
		if opt.manualOnly then
			-- Acessórios e animações são decisões manuais do jogador; presets gráficos não os alteram.
			map[opt.id] = Active[opt.id] == true
		else
			map[opt.id] = inList[opt.id] == true and not opt.locked
		end
	end
	State.preset = p
	setOptions(map)
end

-- captura e aplica o estado de uma lista de opções (perfis, presets por jogo, galeria)
G.FarmList = {}
for _, opt in ipairs(G.FARM_OPTIONS) do
	if opt.tab ~= "protect" then
		G.FarmList[#G.FarmList + 1] = opt
	end
end

function Ext.captureList(lst, includeManualOnly)
	local cap = { on = {}, choices = {} }
	for _, opt in ipairs(lst) do
		if includeManualOnly or not opt.manualOnly then
			if Active[opt.id] then
				table.insert(cap.on, opt.id)
			end
			if opt.choices then
				cap.choices[opt.id] = opt.choices[opt.choiceIndex]
			end
		end
	end
	return cap
end

function Ext.applyList(lst, cap, applyManualOnly)
	if type(cap) ~= "table" then
		return
	end
	local on = {}
	for _, id in ipairs(type(cap.on) == "table" and cap.on or {}) do
		on[id] = true
	end
	if type(cap.choices) == "table" then
		for _, opt in ipairs(lst) do
			if applyManualOnly or not opt.manualOnly then
				local v = opt.choices and cap.choices[opt.id]
				if v ~= nil then
					setChoice(opt, v)
				end
			end
		end
	end
	local map = {}
	for _, opt in ipairs(lst) do
		if opt.manualOnly and not applyManualOnly then
			map[opt.id] = Active[opt.id] == true
		else
			map[opt.id] = on[opt.id] == true and not opt.locked
		end
	end
	setOptions(map)
end

function Ext.captureTweaks(includeManualOnly)
	local cap = Ext.captureList(OPTIONS, includeManualOnly == true)
	cap.preset = State.preset and State.preset.id or nil
	return cap
end

function Ext.applyTweaks(cap, applyManualOnly)
	if type(cap) ~= "table" then
		return
	end
	Ext.applyList(OPTIONS, cap, applyManualOnly == true)
	local found
	for _, p in ipairs(G.PRESETS) do
		if p.id == cap.preset then
			found = p
		end
	end
	State.preset = found
	if Hooks.changed then
		Hooks.changed()
	end
end

Splash.step("Lendo iluminação e terreno", 0.3)
Ext.run(function()
	local ok, n = pcall(function()
		return #Workspace:GetDescendants()
	end)
	Splash.step(ok and (T("Mapeando o mundo") .. " · " .. fmtNum(n) .. " " .. T("objetos")) or "Mapeando o mundo", 0.46)
end)

--------------------------------------------------------------------------
-- COMPONENTES DE INTERFACE
--------------------------------------------------------------------------
-- switch estilo iOS: trilho colorido + bolinha que "estica" ao mudar
local function Switch(parent, accent, initial)
	local api = { value = initial }
	local trackF = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = Env.touch and UDim2.fromOffset(52, 32) or UDim2.fromOffset(46, 28),
		BackgroundColor3 = initial and accent or C.Off,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner("full") })
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, initial and (Env.touch and 36 or 32) or (Env.touch and 16 or 14), 0.5, 0),
		Size = Env.touch and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		Parent = trackF,
	}, { corner("full") })
	make("UIStroke", { Color = C.Black, Transparency = 0.85, Thickness = 1, Parent = knob })
	function api.Set(v, silent)
		if v == api.value then
			return
		end
		api.value = v
		tween(trackF, 0.25, { BackgroundColor3 = v and accent or C.Off }, EASE.Quad)
		tween(knob, 0.1, { Size = Env.touch and UDim2.fromOffset(31, 26) or UDim2.fromOffset(28, 22) }, EASE.Quad)
		tween(knob, 0.38, { Position = UDim2.new(0, v and (Env.touch and 36 or 32) or (Env.touch and 16 or 14), 0.5, 0) }, EASE.Back)
		task.delay(0.1, function()
			tween(knob, 0.25, { Size = Env.touch and UDim2.fromOffset(26, 26) or UDim2.fromOffset(22, 22) }, EASE.Back)
		end)
		if not silent and api.onChange then
			api.onChange(v)
		end
	end
	function api.Toggle()
		api.Set(not api.value)
	end
	api.frame = trackF
	function api.SetLocked(locked)
		trackF.BackgroundTransparency = locked and 0.5 or 0
		knob.BackgroundTransparency = locked and 0.5 or 0
	end
	return api
end

-- seletor com setas: ‹ valor ›
local function Stepper(parent, cfg, accent, rightOffset)
	local f = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(rightOffset or 16), 0.5, 0),
		Size = UDim2.fromOffset(cfg.width or 140, Env.touch and 40 or 34),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
		Parent = parent,
	}, { corner(12), stroke(C.Stroke:Lerp(accent, 0.22), 1, 0.30) })
	local value = text({
		Text = "",
		Font = F.Bold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(36, 0),
		Size = UDim2.new(1, -72, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = f,
	})
	local function arrow(glyph, xScale, anchorX)
		return make("TextButton", {
			Text = glyph,
			Font = F.Bold,
			TextSize = 20,
			TextColor3 = accent,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(anchorX, 0),
			Position = UDim2.new(xScale, 0, 0, -1),
			Size = UDim2.new(0, Env.touch and 42 or 36, 1, 0),
			Parent = f,
		})
	end
	local minus = arrow("‹", 0, 0)
	local plus = arrow("›", 1, 1)
	local api = { index = cfg.index or 1, frame = f, locked = false }
	local function paint(dir)
		value.Text = cfg.fmt(cfg.choices[api.index])
		minus.TextColor3 = api.locked and C.Off or (api.index > 1 and accent or C.Sub)
		plus.TextColor3 = api.locked and C.Off or (api.index < #cfg.choices and accent or C.Sub)
		if dir then
			value.Position = UDim2.fromOffset(36 + dir * 10, 0)
			value.TextTransparency = 1
			tween(value, 0.28, { Position = UDim2.fromOffset(36, 0), TextTransparency = 0 })
		end
	end
	function api.Set(i, silent)
		i = math.clamp(i, 1, #cfg.choices)
		if i == api.index then
			paint()
			return
		end
		local dir = i > api.index and 1 or -1
		api.index = i
		paint(dir)
		if not silent and cfg.onChange then
			cfg.onChange(cfg.choices[i], i)
		end
	end
	function api.SetLocked(locked)
		api.locked = locked == true
		minus.Active = not api.locked
		plus.Active = not api.locked
		minus.TextTransparency = api.locked and 0.55 or 0
		plus.TextTransparency = api.locked and 0.55 or 0
		f.BackgroundTransparency = api.locked and 0.4 or 0
		paint()
	end
	minus.Activated:Connect(function()
		if not api.locked then api.Set(api.index - 1) end
	end)
	plus.Activated:Connect(function()
		if not api.locked then api.Set(api.index + 1) end
	end)
	paint()
	return api
end

-- controle segmentado com pílula deslizante
local function Segmented(parent, cfg)
	local accent = cfg.accent
	local n = #cfg.items
	local f = make("Frame", {
		Size = cfg.size,
		Position = cfg.position or UDim2.new(),
		AnchorPoint = cfg.anchor or Vector2.zero,
		LayoutOrder = cfg.order or 0,
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Active = true,
		Parent = parent,
	}, { corner(10), stroke(C.Stroke, 1, 0) })
	local pill = make("Frame", {
		BackgroundColor3 = C.Surface2:Lerp(accent, 0.22),
		BorderSizePixel = 0,
		Parent = f,
	}, { corner(8), stroke(accent, 1, 0.48) })
	local function pillGeom(i)
		return UDim2.new((i - 1) / n, 3 - 6 * (i - 1) / n, 0, 3), UDim2.new(1 / n, -6 / n, 1, -6)
	end
	local api = { index = cfg.index or 1 }
	local labels = {}
	local function paint(instant)
		local pos, size = pillGeom(api.index)
		pill.Size = size
		tween(pill, instant and 0 or 0.35, { Position = pos })
		for i, b in ipairs(labels) do
			tween(b, instant and 0 or 0.2, { TextColor3 = i == api.index and C.Text or C.Sub })
		end
	end
	for i, label in ipairs(cfg.items) do
		local b = make("TextButton", {
			Text = T(label),
			Font = F.Bold,
			TextSize = 12,
			TextColor3 = C.Sub,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Position = UDim2.fromScale((i - 1) / n, 0),
			Size = UDim2.fromScale(1 / n, 1),
			Parent = f,
		})
		labels[i] = b
		b.Activated:Connect(function()
			api.Set(i)
		end)
	end
	function api.Set(i, silent)
		if i == api.index then
			return
		end
		api.index = i
		paint(false)
		if not silent and cfg.onChange then
			cfg.onChange(i)
		end
	end
	paint(true)
	api.frame = f
	return api
end

-- botão: filled (cor cheia), tinted (fundo suave), ghost (neutro), danger
local function Button(parent, cfg)
	local accent = cfg.accent or C.Salmon
	local function colors(style)
		if style == "filled" then
			return accent, C.Ink
		elseif style == "tinted" then
			-- Superfície elevada legível em todos os temas, sem depender do gradiente
			-- do TextButton para dar contraste ao fundo ou ao rótulo.
			return C.Surface2:Lerp(accent, 0.27), C.Text
		elseif style == "danger" then
			return C.Surface2:Lerp(C.Warn, 0.13), C.Warn
		elseif style == "dangerFilled" then
			return C.Warn, C.Ink
		end
		return C.Surface2:Lerp(C.White, 0.10), C.Text
	end
	local function edgeStyle(style)
		if style == "filled" then return accent:Lerp(C.White, 0.16), 0.16 end
		if style == "dangerFilled" then return C.Warn:Lerp(C.White, 0.10), 0.14 end
		if style == "danger" then return C.Warn, 0.12 end
		if style == "tinted" then return accent, 0.14 end
		return C.Stroke:Lerp(accent, 0.38), 0.14
	end
	local style = cfg.style or "filled"
	local bg, fg = colors(style)
	local edgeColor, edgeTransparency = edgeStyle(style)
	local edge = stroke(edgeColor, 1.15, edgeTransparency)
	local b = make("TextButton", {
		Text = T(cfg.text),
		Font = F.Bold,
		TextSize = cfg.textSize or 13,
		TextColor3 = fg,
		TextTransparency = 0,
		TextStrokeTransparency = 1,
		BackgroundColor3 = bg,
		BackgroundTransparency = 0,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Size = cfg.size,
		Position = cfg.position or UDim2.new(),
		AnchorPoint = cfg.anchor or Vector2.zero,
		LayoutOrder = cfg.order or 0,
		Parent = parent,
	}, { corner(cfg.radius or 14), edge })
	local sc = make("UIScale", { Parent = b })
	local api = { inst = b, base = bg, edge = edge, Activated = b.Activated, style = style }
	b.MouseEnter:Connect(function()
		tween(b, 0.15, { BackgroundColor3 = api.base:Lerp(C.White, 0.10) })
	end)
	b.MouseLeave:Connect(function()
		tween(b, 0.2, { BackgroundColor3 = api.base })
		tween(sc, 0.2, { Scale = 1 })
	end)
	b.InputBegan:Connect(function(i)
		if isPress(i) then
			tween(sc, 0.1, { Scale = 0.95 }, EASE.Quad)
		end
	end)
	b.InputEnded:Connect(function(i)
		if isPress(i) then
			tween(sc, 0.4, { Scale = 1 }, EASE.Back)
		end
	end)
	function api.SetStyle(nextStyle, label, newAccent)
		style = nextStyle or style
		accent = newAccent or accent
		local bg2, fg2 = colors(style)
		local edgeColor2, edgeTransparency2 = edgeStyle(style)
		api.base = bg2
		api.style = style
		tween(b, 0.25, { BackgroundColor3 = bg2, TextColor3 = fg2 })
		tween(edge, 0.25, { Color = edgeColor2, Transparency = edgeTransparency2 })
		if label then
			b.Text = T(label)
		end
	end
	return api
end

local function Section(parent, order, title, accent)
	local f = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, Env.touch and 38 or 32),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	make("Frame", { Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(4, 18), BackgroundColor3 = C.Pink, BorderSizePixel = 0, Parent = f }, { corner("full") })
	text({
		Text = title,
		Font = F.Bold,
		TextSize = 12,
		TextColor3 = C.Pink,
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.new(1, -30, 0, 14),
		Parent = f,
	})
	make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 1, -1), Size = UDim2.new(1, -26, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.42, BorderSizePixel = 0, Parent = f })
	return f
end

-- linha base: título, descrição e (opcional) linha de estado
local function Row(parent, order, cfg)
	local accent = cfg.accent
	local hasStatus = cfg.status == true
	local h = Env.touch and (cfg.tall and 124 or (hasStatus and 90 or 74)) or (cfg.tall and 108 or (hasStatus and 78 or 64))
	local row = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner(16) })
	local st = stroke(C.Stroke, 1, 0.08)
	st.Parent = row
	local scale = make("UIScale", { Parent = row })
	local hit = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = row,
	})
	local bar = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(0, 3, 0, h - 32),
		BackgroundColor3 = accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = row,
	}, { corner("full") })
	local right = cfg.rightWidth or 80
	local y0 = Env.touch and (hasStatus and 16 or 15) or (hasStatus and 14 or 13)
	local title = text({
		Text = cfg.title,
		Font = F.Bold,
		TextSize = 15,
		Position = UDim2.fromOffset(20, y0),
		Size = UDim2.new(1, -(20 + right), 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local tallExtra = cfg.tall and (Env.touch and 20 or 16) or 0
	local desc = text({
		Text = cfg.desc or "",
		TextSize = 12,
		TextColor3 = C.Dim,
		Position = UDim2.fromOffset(20, y0 + (Env.touch and 22 or 20)),
		Size = UDim2.new(1, -(20 + (cfg.tall and 176 or right)), 0, Env.touch and (cfg.tall and 38 or 19) or (cfg.tall and 32 or 16)),
		TextWrapped = cfg.tall == true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = cfg.tall and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local api = { frame = row, hit = hit, title = title, desc = desc, accent = accent }
	if hasStatus then
		local dot = make("Frame", {
			Position = UDim2.fromOffset(18, y0 + 45 + tallExtra),
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = C.Dim,
			BorderSizePixel = 0,
			Parent = row,
		}, { corner("full") })
		local sl = text({
			Text = "Desligado",
			Font = F.Bold,
			TextSize = 11,
			TextColor3 = C.Dim,
			Position = UDim2.fromOffset(30, y0 + 40 + tallExtra),
			Size = UDim2.new(1, -(30 + (cfg.statusRight or right)), 0, 16),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = row,
		})
		local lastColor = C.Dim
		function api.SetStatus(t, color)
			if sl.Text ~= t then
				sl.Text = t
			end
			if lastColor ~= color then
				lastColor = color
				tween(sl, 0.25, { TextColor3 = color })
				tween(dot, 0.25, { BackgroundColor3 = color })
			end
		end
	end
	local on = false
	local function baseColor()
		return on and C.Surface:Lerp(accent, 0.07) or C.Surface
	end
	function api.SetOn(v)
		on = v
		tween(row, 0.3, { BackgroundColor3 = baseColor() })
		tween(st, 0.3, { Color = v and C.Stroke:Lerp(accent, 0.5) or C.Stroke })
		tween(bar, 0.3, { BackgroundTransparency = v and 0 or 1 })
	end
	hit.MouseEnter:Connect(function()
		tween(row, 0.15, { BackgroundColor3 = baseColor():Lerp(C.Surface2, 0.5) })
	end)
	hit.MouseLeave:Connect(function()
		tween(row, 0.2, { BackgroundColor3 = baseColor() })
		tween(scale, 0.2, { Scale = 1 })
	end)
	if cfg.pressable ~= false then
		hit.InputBegan:Connect(function(i)
			if isPress(i) then
				tween(scale, 0.12, { Scale = 0.985 }, EASE.Quad)
			end
		end)
		hit.InputEnded:Connect(function(i)
			if isPress(i) then
				tween(scale, 0.35, { Scale = 1 }, EASE.Back)
			end
		end)
	end
	return api
end

-- linha com switch (a linha inteira é clicável)
local function SwitchRow(parent, order, cfg)
	cfg.rightWidth = cfg.rightWidth or 80
	if cfg.stepper then
		cfg.tall = true
		cfg.statusRight = 176
	end
	local r = Row(parent, order, cfg)
	local sw = Switch(r.frame, cfg.accent, cfg.initial == true)
	r.switch = sw
	if cfg.initial then
		r.SetOn(true)
	end
	if cfg.locked then
		sw.SetLocked(true)
		r.title.TextColor3 = C.Sub
	end
	sw.onChange = function(v)
		r.SetOn(v)
		if cfg.onToggle then
			cfg.onToggle(v)
		end
	end
	r.hit.Activated:Connect(function()
		if cfg.locked then
			if cfg.onLocked then
				cfg.onLocked()
			end
			return
		end
		sw.Toggle()
	end)
	if cfg.stepper then
		-- switch em cima, seletor embaixo, com margem que absorve toques errados
		sw.frame.AnchorPoint = Vector2.new(1, 0)
		sw.frame.Position = UDim2.new(1, -16, 0, 16)
		make("Frame", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -6, 1, -4),
			Size = UDim2.fromOffset(164, 52),
			BackgroundTransparency = 1,
			Active = true,
			Parent = r.frame,
		})
		r.stepper = Stepper(r.frame, cfg.stepper, cfg.accent, 16)
		r.stepper.frame.AnchorPoint = Vector2.new(1, 1)
		r.stepper.frame.Position = UDim2.new(1, -16, 1, -14)
		if cfg.locked and r.stepper.SetLocked then r.stepper.SetLocked(true) end
	end
	function r.Set(v)
		if sw.value ~= v then
			sw.Set(v, true)
			r.SetOn(v)
		end
	end
	function r.SetLocked(locked)
		cfg.locked = locked == true
		sw.SetLocked(cfg.locked)
		if r.stepper and r.stepper.SetLocked then r.stepper.SetLocked(cfg.locked) end
		r.title.TextColor3 = cfg.locked and C.Sub or C.Text
	end
	return r
end

local function Pill(parent, txt, color, rightOffset)
	local p = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(rightOffset or 16), 0.5, 0),
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Surface:Lerp(color, 0.16),
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner("full"), pad(10, 0, 10, 0) })
	local l = text({
		Text = txt,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = color,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = p,
	})
	return p, l
end

--------------------------------------------------------------------------
-- TOASTS (avisos rápidos no topo)
--------------------------------------------------------------------------
G.ToastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, G.TopInset + 6),
	Size = UDim2.new(0, 460, 0, 200),
	BackgroundTransparency = 1,
	ZIndex = 48,
	Parent = Gui,
}, { list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center) })

G.toastSerial = 0
local function toast(msg, color)
	-- avisos de erro sempre aparecem; os demais respeitam "Notificações"
	if Destroyed or (not Prefs.notify and color ~= C.Warn) then
		return
	end
	G.toastSerial += 1
	local kids = {}
	for _, c in ipairs(G.ToastHolder:GetChildren()) do
		if c:GetAttribute("Toast") then
			kids[#kids + 1] = c
		end
	end
	if #kids >= 3 then
		kids[1]:Destroy()
	end
	local cg = make("CanvasGroup", {
		LayoutOrder = G.toastSerial,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = G.ToastHolder,
	}, {
		corner("full"),
		stroke(C.Stroke, 1, 0),
		pad(16, 0, 18, 0),
		list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
	})
	make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = color or C.Salmon,
		BorderSizePixel = 0,
		Parent = cg,
	}, { corner("full") })
	text({
		LayoutOrder = 2,
		Text = msg,
		Font = F.Semi,
		TextSize = 13,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = cg,
	})
	cg:SetAttribute("Toast", true)
	local sc = make("UIScale", { Scale = 0.85, Parent = cg })
	tween(sc, 0.45, { Scale = 1 }, EASE.Back)
	tween(cg, 0.25, { GroupTransparency = 0 })
	task.delay(2.6, function()
		if cg.Parent then
			tween(sc, 0.25, { Scale = 0.9 }, EASE.Quad, DIR.In)
			tween(cg, 0.25, { GroupTransparency = 1 })
			task.delay(0.27, function()
				cg:Destroy()
			end)
		end
	end)
end
Hooks.toast = toast

--------------------------------------------------------------------------
-- JANELA
--------------------------------------------------------------------------
G.WIN_W, G.WIN_H = 1060, (Env.touch and 580 or 640)
G.SIDE_W, G.HEAD_H = 236, 100
G.TAB_H, G.TAB_GAP = (Env.touch and 58 or 56), (Env.touch and 6 or 6)
-- Medidas compartilhadas da navegação horizontal.
-- O topo das páginas começa depois da barra + respiro, evitando que a faixa
-- do cabeçalho fique por baixo dos botões animados.
G.SUBBAR_TOP = 14
G.SUBBAR_H = Env.touch and 64 or 60
G.SUBBAR_GAP = 10
G.SUB_Y = G.SUBBAR_TOP + G.SUBBAR_H + G.SUBBAR_GAP

-- ABA PERSONALIZADA: edite aqui o nome da aba, os textos e o link do script
G.Custom = {
	tabName = "EXPLOITS", -- nome da aba na lateral
	title = "Algumas Vantagens :3", -- título grande da página
	sub = "Nada demais OwO", -- linha pequena abaixo do título
	section = "SCRIPTS", -- título da seção dentro da página
	optName = "Murder Mystery 2", -- nome da opção
	optDesc = "Super Visão UwU", -- descrição da opção
	btnText = "Executar", -- texto do botão
	url = "https://raw.githubusercontent.com/sillybuu/SillyOptimizer/refs/heads/main/Silly_MM2.lua",
}

-- cada aba usa a mesma identidade neutra, com acento discreto por contexto
local TABS = {
	{ id = "home", name = "Home", kicker = "HOME", accent = C.Coral,
	  title = "Olá!", sub = Env.touch and "Seu celular, a conta e o que está ligado" or "Seu PC, a conta e o que está ligado" },
	{ id = "players", name = "Players", kicker = "PLAYERS", accent = C.Salmon,
	  title = "Jogadores no servidor", sub = "Veja quem está nesta sessão e acesse ações rápidas" },
	{ id = "themes", name = "Temas", kicker = "APARÊNCIA", accent = C.Pink,
	  title = "Escolha seu tema", sub = "Três identidades visuais para o Silly Optimizer" },
	{ id = "presets", name = "Presets", kicker = "PRESETS", accent = C.Coral,
	  title = "Desempenho em um toque", sub = "Escolha um nível ou deixe o benchmark decidir" },
	{ id = "tweaks", name = "Ajustes", kicker = "AJUSTES", accent = C.Gold,
	  title = "Ajustes individuais", sub = "Ligado = otimização aplicada · Desligado = visual original" },
	{ id = "farm", name = "Farm", kicker = "MODO FARM", accent = C.Peach,
	  title = "Deixe rodando leve", sub = "Fique no jogo gastando o mínimo de bateria e calor" },
	{ id = "network", name = "Rede", kicker = "REDE", accent = C.Salmon,
	  title = "Conexão estável", sub = "Ping, oscilação, ajustes de rede e o que aliviar no aparelho" },
	{ id = "server", name = "Servidores", kicker = "SERVER", accent = C.Butter,
	  title = "Servidor", sub = "Reentre ou ache um servidor melhor" },
	{ id = "friends", name = "Amigos", kicker = "AMIGOS", accent = C.Butter,
	  title = "Amigos", sub = "Quem está online, entrar no servidor deles e convidar" },
	{ id = "visual", name = "Visual", kicker = "VISUAL", accent = C.Pink,
	  title = "Deixe do seu jeito", sub = "Horário, céu, shaders e print limpa" },
	{ id = "audio", name = "Áudio", kicker = "ÁUDIO", accent = C.Rose,
	  title = "Ouça o que importa", sub = "Mixer, realce de passos e combate, equalizador e voice" },
	{ id = "protect", name = "Proteção", kicker = "PROTEÇÃO", accent = C.Terra,
	  title = "Jogue tranquilo", sub = "Anti-fling, anti-AFK, reconexão e privacidade" },
	{ id = "hud", name = "HUD", kicker = "HUD", accent = C.Blush,
	  title = "Informações na tela", sub = "Escolha o que aparece no painel flutuante" },
	{ id = "config", name = "Geral", kicker = "CONFIGURAÇÕES", accent = C.Apricot,
	  title = "Preferências", sub = "Idioma, notificações, salvamento e compatibilidade" },
	{ id = "profiles", name = "Perfis", kicker = "PERFIS", accent = C.Apricot,
	  title = "Perfis", sub = "Salve e aplique configurações de todas as abas" },
	{ id = "fab", name = "Botão", kicker = "BOTÃO", accent = C.Apricot,
	  title = "Botão flutuante", sub = "Tamanho, opacidade e presets visíveis" },
	{ id = "universal", name = "Universal", kicker = "UNIVERSAL", accent = C.Peach,
	  title = "Universal", sub = "Opções para qualquer jogo" },
	{ id = "murder", name = "Murder", kicker = "MURDER", accent = C.Peach,
	  title = G.Custom.title, sub = G.Custom.sub },
}
G.TI = {}
for i, t in ipairs(TABS) do
	G.TI[t.id] = i
end

local Root = make("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(G.WIN_W, G.WIN_H),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 5,
	Parent = Gui,
})
G.FitScale = make("UIScale", { Parent = Root })
G.Holder = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Root })
G.AnimScale = make("UIScale", { Scale = 0.94, Parent = G.Holder })

G.Shadows = {}
for _, s in ipairs({ { 8, 10, 0.86 }, { 22, 26, 0.92 }, { 42, 48, 0.96 } }) do
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 8),
		Size = UDim2.new(1, s[1], 1, s[2]),
		BackgroundColor3 = C.Black,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = G.Holder,
	}, { corner(26 + s[1] // 4) })
	table.insert(G.Shadows, { frame = f, shown = s[3] })
end

local Window = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Bg,
	BorderSizePixel = 0,
	Parent = G.Holder,
}, { corner(22), stroke(C.Stroke, 1.1, 0.42) })
-- Película de vidro localizada dentro da janela: não escurece a tela inteira.
G.GlassDimmer.Parent = Window
G.GlassDimmer.Position = UDim2.fromScale(0, 0)
G.GlassDimmer.Size = UDim2.fromScale(1, 1)
G.GlassDimmer.ZIndex = 1
-- Reflexo neutro, quase branco quente, sem tonalidade azul.
G.GlassSheen = make("Frame", {
	Name = "LiquidGlassTopSheen", Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 0, 132),
	BackgroundColor3 = rgb(250, 246, 238), BackgroundTransparency = 0.88,
	BorderSizePixel = 0, Active = false, Selectable = false, Visible = false, ZIndex = 1, Parent = Window,
}, { corner(21) })
G.GlassSheen:SetAttribute("SillyGlassLayer", true)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new(rgb(255, 251, 244), rgb(132, 126, 116)),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.48, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = G.GlassSheen,
})

-- Fundo contínuo: brilho ameixa/salmão no alto, fusão quente no meio e grafite profundo na base.
make("UIGradient", {
	Rotation = 24,
	Color = ColorSequence.new({
		CSK(0, C.Surface:Lerp(C.Salmon, 0.26)),
		CSK(0.42, C.Surface:Lerp(C.Peach, 0.16)),
		CSK(1, C.Bg),
	}),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.035),
		NumberSequenceKeypoint.new(0.58, 0.12),
		NumberSequenceKeypoint.new(1, 0.16),
	}),
	Parent = Window,
})

-- Menu lateral: sua borda direita se mistura ao fundo; não há régua/corte entre navegação e conteúdo.
G.Sidebar = make("Frame", {
	Size = UDim2.new(0, G.SIDE_W, 1, 0),
	BackgroundColor3 = C.Side,
	BorderSizePixel = 0,
	Parent = Window,
}, {
	corner(22),
	make("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new({
			CSK(0, C.Side),
			CSK(0.80, C.Side:Lerp(C.Bg, 0.36)),
			CSK(1, C.Bg),
		}),
		Transparency = NumberSequence.new(0.015),
	}),
})
G.Brand = make("Frame", {
	Size = UDim2.new(1, 0, 0, 100),
	BackgroundTransparency = 1,
	Active = true,
	Parent = G.Sidebar,
})
Ext.run(function()
	local tile = make("Frame", { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(19, 18), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = G.Brand }, { corner(18), stroke(C.Stroke, 1, 0.42) })
	local bolt = Ext.icon(tile, "lightning", 38, C.Pink)
	if not bolt then
		local mark = sparkleShape(tile, 30, C.Pink)
		mark.Position = UDim2.fromScale(0.5, 0.5)
	end
	text({ Text = "Silly Optimizer", Font = F.Heavy, TextSize = 18, Position = UDim2.fromOffset(88, 20), Size = UDim2.fromOffset(G.SIDE_W - 98, 27), TextTruncate = Enum.TextTruncate.None, TextWrapped = false, Parent = G.Brand })
	text({ Text = "PERFORMANCE TOOLKIT", Font = F.Semi, TextSize = 10, TextColor3 = C.Dim, Position = UDim2.fromOffset(89, 49), Size = UDim2.fromOffset(G.SIDE_W - 99, 16), TextTruncate = Enum.TextTruncate.None, TextWrapped = false, Parent = G.Brand })
	local version = make("Frame", { Position = UDim2.fromOffset(89, 70), Size = UDim2.fromOffset(52, 19), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = G.Brand }, { corner("full"), stroke(C.Stroke, 1, 0.25) })
	text({ Text = "v" .. VERSION, Font = F.Bold, TextSize = 11, TextColor3 = C.Pink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = version })
	make("Frame", { Position = UDim2.new(0, 15, 1, -1), Size = UDim2.new(1, -30, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = G.Brand })
end)

G.TabHolder = make("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 106),
	Size = UDim2.new(1, -24, 1, -156),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	CanvasSize = UDim2.fromOffset(0, #TABS * (G.TAB_H + G.TAB_GAP)),
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Parent = G.Sidebar,
})
G.Indicator = make("Frame", {
	Size = UDim2.new(1, 0, 0, G.TAB_H),
	BackgroundColor3 = C.Pink,
	BackgroundTransparency = 0.72,
	BorderSizePixel = 0,
	Parent = G.TabHolder,
}, { corner(17) })
G.IndicatorBar = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.5, 0),
	Size = UDim2.fromOffset(4, 30),
	BackgroundColor3 = C.Pink,
	BorderSizePixel = 0,
	Parent = G.Indicator,
}, { corner("full") })

G.KEY_NAMES = {
	RightShift = "Shift direito",
	RightControl = "Ctrl direito",
	Insert = "Insert",
	Home = "Home",
	F6 = "F6",
}
G.KEY_LIST = { "RightShift", "RightControl", "Insert", "Home", "F6" }
local refreshKeyCap
Ext.run(function() -- rodapé do menu lateral: [tecla] abre e fecha
	local foot = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -18),
		Size = UDim2.new(1, -36, 0, 22),
		BackgroundTransparency = 1,
		Parent = G.Sidebar,
	}, { list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	local cap = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = foot,
	}, { corner(6), pad(8, 0, 8, 0) })
	local capLabel = text({
		Text = "",
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = C.Sub,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = cap,
	})
	local hint = text({
		LayoutOrder = 2,
		Text = "abre e fecha",
		TextSize = 11,
		TextColor3 = C.Dim,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = foot,
	})
	refreshKeyCap = function()
		capLabel.Text = Env.touch and "Mobile" or "PC"
		hint.Text = Env.touch and "" or ((G.KEY_NAMES[Prefs.keybind] or Prefs.keybind) .. " " .. T("abre e fecha"))
		hint.Visible = not Env.touch
	end
end)

G.TabUI, G.Pages, G.Bodies = {}, {}, {}
-- G.CurrentTab fica em G
G.TabTick = {}

-- desenho decorativo de cada aba (canto do cabeçalho): dá identidade própria a cada uma
function Ext.buildMotif(page, tab)
	local motifAccent = Prefs.theme == "classic" and (tab.accent or C.Salmon) or C.Pink
	local m = make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -28, 0, 18),
		Size = UDim2.fromOffset(72, 72),
		BackgroundColor3 = C.Surface2:Lerp(motifAccent, 0.11),
		BorderSizePixel = 0,
		Parent = page,
	}, { corner(21), stroke(motifAccent, 1, 0.64) })
	local iconNames = {
		home = "home", players = "players", themes = "themes", presets = "optimize",
		tweaks = "gear", farm = "moon", network = "wifi", server = "server",
		friends = "users", universal = "code", murder = "knife", visual = "eye",
		audio = "headset", protect = "shield", hud = "layout", config = "gear",
		profiles = "users", fab = "sparkle",
	}
	local iconName = iconNames[tab.id] or "sparkle"
	local icon = Ext.icon(m, iconName, 46, motifAccent)
	if not icon then
		local _, fg = Ext.drawIcon(m, "spark", 42)
		for _, part in ipairs(fg) do part.BackgroundColor3 = motifAccent end
	end
	local scale = make("UIScale", { Parent = m })
	return m, scale, {}
end

-- Cabeçalho original das páginas: faixa colorida integral, sem cartão ou ícone encaixotado.
local function buildPageHeader(page, tab, topOffset, hasFooterSubbar)
	-- A faixa de destaque acompanha a hierarquia da aba Áudio.
	-- A navegação principal fica sobre a faixa; a navegação secundária de Configurações vem após o título.
	local headerAccent = Prefs.theme == "classic" and (tab.accent or C.Salmon) or C.Pink
	make("Frame", {
		-- O topo recebe o acento específico da página e desaparece gradualmente no fundo comum.
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, topOffset + 198),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = page,
	}, {
		corner(20),
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				CSK(0, C.Surface:Lerp(headerAccent, 0.46)),
				CSK(0.52, C.Surface:Lerp(headerAccent, 0.14)),
				CSK(1, C.Bg),
			}),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.58, 0.28), NumberSequenceKeypoint.new(1, 1) }),
		}),
	})

	local motif, motifScale, motifParts = Ext.buildMotif(page, tab)
	motif.Position = UDim2.new(1, -24, 0, topOffset + 18)
	text({
		Text = tab.kicker,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = headerAccent,
		Position = UDim2.fromOffset(24, topOffset + 22),
		Size = UDim2.new(1, -180, 0, 14),
		Parent = page,
	})
	local titleLabel = text({
		Text = tab.title,
		Font = F.Heavy,
		TextSize = 25,
		Position = UDim2.fromOffset(24, topOffset + 38),
		Size = UDim2.new(1, -170, 0, 30),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = page,
	})
	text({
		Text = tab.sub,
		TextSize = 13,
		TextColor3 = C.Sub,
		Position = UDim2.fromOffset(24, topOffset + 68),
		Size = UDim2.new(1, -60, 0, 16),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = page,
	})
	local footerNavSpace = hasFooterSubbar and (G.SUBBAR_H + G.SUBBAR_GAP) or 0
	return titleLabel, motif, motifScale, motifParts, topOffset + G.HEAD_H + footerNavSpace
end

-- grupos do menu lateral; cada grupo tem sub-abas horizontais
local GROUPS = {
	{ id = "home", name = "Home", icon = "home", accent = C.Coral, subs = { "home", "players", "themes", "config", "profiles", "fab" } },
	{ id = "optimize", name = "Desempenho", icon = "pulse", accent = C.Salmon, subs = { "presets", "tweaks", "network", "farm" } },
	{ id = "visual", name = "Visual", icon = "eye", accent = C.Pink, subs = { "visual", "hud" } },
	{ id = "audio", name = "Áudio", icon = "headset", accent = C.Rose, subs = { "audio" } },
	{ id = "server", name = "Servidor", icon = "server", accent = C.Butter, subs = { "server", "friends" } },
	{ id = "protect", name = "Proteção", icon = "lock", accent = C.Terra, subs = { "protect" } },
	{ id = "custom", name = "Scripts", icon = "code", accent = C.Peach, subs = { "universal", "murder" } },
}
G.groupOf, G.subPos, G.groupSub, G.pageY, G.SubBars, G.MainUI = {}, {}, {}, {}, {}, {}
for gi, grp in ipairs(GROUPS) do
	for k, id in ipairs(grp.subs) do
		G.groupOf[G.TI[id]] = gi
		G.subPos[G.TI[id]] = k
	end
	G.groupSub[gi] = G.TI[grp.subs[1]]
end
G.TabHolder.CanvasSize = UDim2.fromOffset(0, #GROUPS * (G.TAB_H + G.TAB_GAP))

-- ícones lineares monocromáticos, com fallback vetorial para ambientes sem assets locais
local PIC = {
	home = "home", players = "players", themes = "themes", network = "network", visual = "eye", audio = "headset", server = "server",
	protect = "shield", presets = "presets", tweaks = "tweaks", farm = "farm", hud = "layout",
	friends = "users", config = "gear", profiles = "bookmark", fab = "sparkle", universal = "globe", murder = "knife",
}
Ext.PIC = PIC
-- A mesma família de ícones lineares é usada no menu lateral, cabeçalhos e sub-abas.
local SIDE_PIC = {
	home = "home", optimize = "pulse", visual = "eye", audio = "headset",
	server = "server", protect = "shield", custom = "code",
}
local GLYPH = {
	home = "home", players = "players", themes = "brush", optimize = "pulse", presets = "spark", tweaks = "sliders", farm = "battery", network = "wifi",
	visual = "eye", hud = "panel", audio = "headset", server = "server",
	friends = "people", protect = "lock", config = "gear", profiles = "card", fab = "target",
	universal = "spark", murder = "knife", camera = "camera",
}
local function navIconColor(accent, selected)
	if Prefs.theme == "charcoal" then
		return selected and C.Text or C.Dim
	elseif Prefs.theme == "glass" then
		return selected and C.Pink or C.Sub
	elseif Prefs.theme == "rose" then
		return selected and C.Pink or C.Sub
	end
	-- Clássico: os ícones mantêm a família salmão/pêssego/dourado/rosa mesmo inativos.
	local pastel = accent or C.Salmon
	return selected and pastel or pastel:Lerp(C.Sub, 0.34)
end
function Ext.drawIcon(parent, kind, size)
	size = size or 22
	local u = size / 22
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local fg, holes = {}, {}
	local function part(x, y, w, h, r, rot, hole, top)
		local rad = r
		if type(r) == "number" then
			rad = r * u
		end
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, x * u, 0.5, y * u),
			Size = UDim2.fromOffset(w * u, h * u),
			Rotation = rot or 0,
			BorderSizePixel = 0,
			ZIndex = top and 4 or (hole and 3 or 2),
			Parent = holder,
		}, { corner(rad or 2) })
		table.insert(hole and holes or fg, f)
		return f
	end
	if kind == "home" then -- casa minimalista
		part(-4.8, -3.5, 11.5, 2.1, "full", -42)
		part(4.8, -3.5, 11.5, 2.1, "full", 42)
		part(0, 4.6, 15.5, 12.5, 2.1)
		part(0, 8.5, 4.2, 7.5, 1.2, 0, true)

	elseif kind == "spark" then -- presets (um toque)
		part(0, 0, 4.5, 20, "full")
		part(0, 0, 20, 4.5, "full")
		part(7, -7, 2.5, 8, "full", 45)
		part(-7, 7, 2.5, 8, "full", 45)
	elseif kind == "sliders" then -- ajustes / configurações
		part(0, -5, 20, 3.5, "full")
		part(0, 5, 20, 3.5, "full")
		part(-4, -5, 8, 8, "full")
		part(-4, -5, 3.5, 3.5, "full", 0, true)
		part(4, 5, 8, 8, "full")
		part(4, 5, 3.5, 3.5, "full", 0, true)
	elseif kind == "battery" then -- farm / economia
		part(-1, 0, 18, 12, 3.5)
		part(-1, 0, 13, 7, 2, 0, true)
		part(9, 0, 3, 5, 1.2)
		part(-3.5, 0, 5, 4.5, 1.2)
	elseif kind == "eye" then -- visual
		part(0, 0, 21, 13, "full")
		part(0, 0, 10.5, 10.5, "full", 0, true)
		part(0, 0, 5, 5, "full", 0, false, true)
	elseif kind == "panel" then -- hud
		part(0, 0, 20, 14, 3.5)
		part(0, 0, 14.5, 8.5, 2, 0, true)
		part(-3.5, -1, 5, 2, 1)
		part(1.5, -1, 3, 2, 1)
		part(-1.5, 2.5, 9, 2, 1)
	elseif kind == "wave" then -- áudio (equalizador)
		local hs = { 9, 15, 20, 12, 7 }
		for k, h in ipairs(hs) do
			part(-8.5 + (k - 1) * 4.3, 0, 3, h, "full")
		end
	elseif kind == "server" then -- servidor
		part(0, -5, 19, 8, 2.5)
		part(0, 5, 19, 8, 2.5)
		part(6, -5, 3, 3, "full", 0, true)
		part(6, 5, 3, 3, "full", 0, true)
	elseif kind == "people" then -- amigos
		part(5, -4, 8, 8, "full")
		part(4.5, 6, 11, 8, "full")
		part(-5, -4.5, 9, 9, "full")
		part(-5, 6.5, 13, 9, "full")
		part(-5, -4.5, 9, 9, "full", 0, true)
		part(-5, 2, 13, 9, "full", 0, true)
		part(-5, -4, 7.5, 7.5, "full")
		part(-5, 5.5, 10, 7, "full")
	elseif kind == "lock" then -- proteção
		part(0, -3.5, 12, 12, "full")
		part(0, -3.5, 6, 6, "full", 0, true)
		part(0, -1, 12, 6, 0, 0, true)
		part(0, 4, 16, 13, 4)
		part(0, 3, 3, 3.5, "full", 0, true)
		part(0, 5, 2.5, 4, 1, 0, true)
	elseif kind == "gear" then -- configurações (engrenagem)
		for k = 0, 7 do
			local a = k * math.pi / 4
			part(math.cos(a) * 8.5, math.sin(a) * 8.5, 5.5, 5.5, "full")
		end
		part(0, 0, 15, 15, "full")
		part(0, 0, 5.5, 5.5, "full", 0, true)
	elseif kind == "brush" then -- pincel de pintura: cabo longo, virola transversal e cerdas abertas
		part(3.5, -4.1, 15.5, 3.5, 1.7, -45)     -- cabo afunilado
		part(10.5, -10.7, 2.4, 2.4, "full")     -- furo no cabo
		part(-3.1, 3.1, 7.2, 5.4, 1.1, -45)     -- virola metálica
		part(-3.1, 3.1, 7.2, 1.1, "full", -45, true) -- separação da virola
		part(-8.2, 8.2, 9.6, 6.5, 1.8, -45)    -- tufo largo de cerdas
		part(-10.7, 10.7, 1.1, 4.8, "full", -45, true) -- separação das cerdas
		part(-7.6, 9.2, 1.1, 4.5, "full", -45, true)
		part(-4.7, 7.7, 1.1, 3.8, "full", -45, true)
	elseif kind == "card" then -- perfis
		part(0, 0, 20, 14, 3.5)
		part(0, 0, 14.5, 8.5, 2, 0, true)
		part(-5, 0, 5, 5, "full")
		part(2, -2, 7, 2, 1)
		part(1, 2, 5, 2, 1)
	elseif kind == "target" then -- botão flutuante
		part(0, 0, 18, 18, "full")
		part(0, 0, 11, 11, "full", 0, true)
		part(0, 0, 5, 5, "full", 0, false, true)
	elseif kind == "move" then -- movimento (setas em cruz)
		part(0, 0, 17, 3, "full")
		part(0, 0, 3, 17, "full")
		part(0, 0, 7, 7, 2, 45)
	elseif kind == "camera" then -- câmera
		part(0, 2, 20, 14, 3.5)
		part(-3, -6, 7, 3.5, 1.5)
		part(0, 2, 9, 9, "full", 0, true)
		part(0, 2, 4.5, 4.5, "full", 0, false, true)
	elseif kind == "knife" then -- murder (faca)
		part(2.6, -3.7, 6, 14, 2.5, 35)
		part(-1.7, 2.5, 11, 3, "full", 35)
		part(-4.3, 6.1, 4.5, 8, 2, 35)
	elseif kind == "gauge" then -- otimização (medidor)
		part(0, 0, 19, 19, "full")
		part(0, 0, 11.5, 11.5, "full", 0, true)
		part(2.5, -2.5, 3, 10, "full", 40, false, true)
		part(0, 0, 5.5, 5.5, "full", 0, false, true)
	elseif kind == "pulse" then -- linha de desempenho/ECG
		part(-8, 1, 5, 2.2, "full")
		part(-4.6, -1, 5, 2.2, "full", -55)
		part(-1.2, 1.2, 7, 2.2, "full", 68)
		part(2.8, -1, 7.5, 2.2, "full", -68)
		part(7, 1, 5.5, 2.2, "full")
	elseif kind == "headset" then -- fone de ouvido
		part(0, -1, 16, 16, "full")
		part(0, -1, 10, 10, "full", 0, true)
		part(-8, 3, 4, 9, 1.8)
		part(8, 3, 4, 9, 1.8)
	elseif kind == "code" then
		part(-5, 0, 3, 12, "full", 0)
		part(-8, -5, 4, 2, "full", -40)
		part(-8, 5, 4, 2, "full", 40)
		part(5, 0, 3, 12, "full")
		part(8, -5, 4, 2, "full", 40)
		part(8, 5, 4, 2, "full", -40)
		part(0, 0, 3, 17, "full", 18)
	elseif kind == "wifi" then -- rede (ondas compactas)
		part(-6, -2, 10, 2, "full", -32)
		part(6, -2, 10, 2, "full", 32)
		part(-4, 2, 7, 2, "full", -32)
		part(4, 2, 7, 2, "full", 32)
		part(0, 8, 2.8, 2.8, "full")
	elseif kind == "players" then
		part(-4, -4, 7, 7, "full")
		part(-4, 6, 10, 7, "full")
		part(6, -5, 6, 6, "full")
		part(6, 6, 9, 7, "full")

	else
		part(0, 0, 14, 14, "full")
	end
	return holder, fg, holes
end

local selectTab -- definido logo abaixo

-- botões do menu lateral (um por grupo): ícone + nome + selo
for gi, grp in ipairs(GROUPS) do
	local b = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, (gi - 1) * (G.TAB_H + G.TAB_GAP)),
		Size = UDim2.new(1, 0, 0, G.TAB_H),
		Parent = G.TabHolder,
	})
	local sideTileSize = 50
	local sideIconSize = Env.touch and 44 or 44
	local sideLabelX = sideTileSize + 42
	local tile = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.fromOffset(sideTileSize, sideTileSize),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = b,
	}, { corner(17), stroke(C.Stroke, 1, 0.18) })
	local tileScale = make("UIScale", { Parent = tile })
	local img = Ext.sidebarIcon(tile, grp.id, sideIconSize, navIconColor(grp.accent, false))
	if not img then
		img = Ext.icon(tile, SIDE_PIC[grp.id], sideIconSize, navIconColor(grp.accent, false))
	end
	local fg, holes = {}, {}
	if not img then
		local _
		_, fg, holes = Ext.drawIcon(tile, GLYPH[grp.id] or grp.icon, sideIconSize)
		for _, f in ipairs(fg) do
			f.BackgroundColor3 = navIconColor(grp.accent, false)
		end
		for _, f in ipairs(holes) do
			f.BackgroundColor3 = C.Surface2
		end
	end
	local label = text({
		Text = grp.name,
		Font = F.Bold,
		TextSize = 14,
		TextColor3 = C.Sub,
		Position = UDim2.fromOffset(sideLabelX, 0),
		Size = UDim2.new(1, -sideLabelX - 8, 1, 0),
		TextTruncate = Enum.TextTruncate.None,
		TextWrapped = false,
		Parent = b,
	})
	local badge, badgeText = Pill(b, "", grp.accent, 8)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.fromOffset(sideLabelX, G.TAB_H - 12)
	badge.Size = UDim2.fromOffset(0, 16)
	badge.AutomaticSize = Enum.AutomaticSize.X
	badgeText.TextSize = 9
	badgeText.TextTruncate = Enum.TextTruncate.AtEnd
	badge.Visible = false
	local sc = make("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		if G.groupOf[G.CurrentTab] ~= gi then
			tween(label, 0.15, { TextColor3 = C.Text })
		end
	end)
	b.MouseLeave:Connect(function()
		if G.groupOf[G.CurrentTab] ~= gi then
			tween(label, 0.2, { TextColor3 = C.Sub })
		end
		tween(sc, 0.2, { Scale = 1 })
	end)
	b.InputBegan:Connect(function(i)
		if isPress(i) then
			tween(sc, 0.1, { Scale = 0.96 }, EASE.Quad)
		end
	end)
	b.InputEnded:Connect(function(i)
		if isPress(i) then
			tween(sc, 0.35, { Scale = 1 }, EASE.Back)
		end
	end)
	b.Activated:Connect(function()
		selectTab(grp.id == "home" and G.TI.home or G.groupSub[gi], false)
	end)
	G.MainUI[gi] = { btn = b, tile = tile, tileScale = tileScale, img = img, fg = fg, holes = holes, label = label, labelX = sideLabelX, labelWidthOffset = -(sideLabelX + 8), badge = badge, badgeText = badgeText }
end

-- Páginas: cabeçalho colorido contínuo; as barras ficam integradas à faixa superior.
for i, tab in ipairs(TABS) do
	local grp = GROUPS[G.groupOf[i]]
	local grouped = #grp.subs > 1
	local isHomeGroup = grp.id == "home"
	local isSettingsPage = tab.id == "config" or tab.id == "profiles" or tab.id == "fab"
	G.pageY[i] = 0
	G.TabUI[i] = {}

	local page = make("CanvasGroup", {
		Name = tab.id,
		Position = UDim2.fromOffset(G.SIDE_W, G.pageY[i]),
		Size = UDim2.new(1, -G.SIDE_W, 1, -G.pageY[i]),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		Parent = Window,
	})

	if tab.id == "home" then
		-- A Home permanece com o redesign atual e não recebe o cabeçalho legado.
		local bodyY = Env.touch and 84 or 82
		local body = make("ScrollingFrame", {
			Position = UDim2.fromOffset(0, bodyY),
			Size = UDim2.new(1, 0, 1, -bodyY),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Active = true,
			Parent = page,
		}, { pad(18, 6, 18, 20), list(Enum.FillDirection.Vertical, 10) })
		G.Pages[i], G.Bodies[i] = page, body
	else
		-- O cabeçalho vem depois da primeira navegação; as subabas de Configurações ficam abaixo do título.
		local headerTop = grouped and G.SUB_Y or 0
		local titleLabel, motif, motifScale, motifParts, bodyY = buildPageHeader(page, tab, headerTop, isSettingsPage)
		G.TabUI[i].motif, G.TabUI[i].motifScale = motif, motifScale
		G.TabUI[i].motifParts, G.TabUI[i].title = motifParts, titleLabel

		local bodyPadding = isHomeGroup and pad(18, 6, 18, 20) or pad(20, 5, 20, 22)
		local body = make("ScrollingFrame", {
			Position = UDim2.fromOffset(0, bodyY),
			Size = UDim2.new(1, 0, 1, -bodyY),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = isHomeGroup and 0 or 4,
			ScrollBarImageColor3 = tab.accent,
			ScrollBarImageTransparency = 0.48,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Active = isHomeGroup,
			Parent = page,
		}, { bodyPadding, list(Enum.FillDirection.Vertical, 10) })
		G.Pages[i], G.Bodies[i] = page, body

		if tab.id == "presets" then
			-- Ação preservada no início da página, sem esconder o motivo original dos Presets.
			local actions = make("Frame", {
				Name = "PresetPageActions",
				LayoutOrder = -1,
				Size = UDim2.new(1, 0, 0, Env.touch and 27 or 30),
				BackgroundTransparency = 1,
				Parent = body,
			})
			local restoreDefault = Button(actions, {
				text = "Restaurar padrão",
				style = "ghost",
				accent = tab.accent,
				size = UDim2.fromOffset(Env.touch and 108 or 122, Env.touch and 27 or 30),
				anchor = Vector2.new(1, 0),
				position = UDim2.new(1, 0, 0, 0),
				textSize = Env.touch and 8.5 or 9.5,
				radius = 9,
			})
			restoreDefault.Activated:Connect(function()
				applyPreset(nil)
				toast("Visual original restaurado", C.Sub)
			end)
			G.TabUI[i].restoreDefault = restoreDefault
		end
	end
end

-- Barra horizontal: item ativo expande com animação; os demais recolhem sem perder área de toque.
function Ext.subBar(cfg)
	local n = #cfg.items
	local activeW = cfg.activeWidth or cfg.itemW or (Env.touch and 194 or 178)
	local compactW = cfg.compactWidth or (Env.touch and 76 or 68)
	local h = G.SUBBAR_H
	local totalW = activeW + math.max(0, n - 1) * compactW
	local f = make("Frame", {
		Position = cfg.position or UDim2.fromOffset(G.SIDE_W + 16, G.SUBBAR_TOP),
		Size = UDim2.fromOffset(totalW, h),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Visible = cfg.visible == true,
		Parent = cfg.parent or Window,
	}, {
		corner(22),
		stroke(C.Stroke, 1.1, 0.24),
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(C.Surface2:Lerp(C.Peach, 0.07), C.Surface:Lerp(C.Bg, 0.24)),
			Transparency = NumberSequence.new(0.035, 0.16),
		}),
	})
	local initialAccent = (cfg.items[1] and cfg.items[1].accent) or cfg.accent or C.Salmon
	local pillStroke = stroke(initialAccent, 1.15, 0.38)
	local pillGradient = make("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new(initialAccent:Lerp(C.Surface2, 0.34), C.Surface2:Lerp(initialAccent, 0.26)),
		Transparency = NumberSequence.new(0.04, 0.14),
	})
	local pill = make("Frame", {
		Size = UDim2.fromOffset(activeW - 6, h - 6),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = C.Surface2:Lerp(initialAccent, 0.26),
		BorderSizePixel = 0,
		Parent = f,
	}, { corner(18), pillStroke, pillGradient })
	local items = {}
	local api = { frame = f, index = 1 }
	local x = 0
	for i, it in ipairs(cfg.items) do
		local w = i == 1 and activeW or compactW
		local b = make("TextButton", {
			Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
			BackgroundColor3 = C.Surface2, Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(w, h), ZIndex = 2, Parent = f,
		})
			local holderSize = Env.touch and 36 or 34
		local iconHolder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(i == 1 and 28 or w / 2, h / 2),
			Size = UDim2.fromOffset(holderSize, holderSize),
			BackgroundTransparency = 1, ZIndex = 3, Parent = b,
		})
		local ifg, iholes = {}, {}
			local iconSize = Env.touch and 34 or 32
			it.accent = it.accent or cfg.accent or C.Coral
			local iconColor = navIconColor(it.accent, i == 1)
		local iimg
		if it.topNavIndex ~= nil then
			iimg = homeNavAtlasIcon(iconHolder, it.topNavIndex, iconSize, iconColor)
		end
		if not iimg then
			iimg = Ext.icon(iconHolder, it.pic, iconSize, iconColor)
		end
		if not iimg then
			local _
			_, ifg, iholes = Ext.drawIcon(iconHolder, it.glyph, iconSize)
			for _, part in ipairs(ifg) do part.BackgroundColor3 = iconColor end
			for _, part in ipairs(iholes) do part.BackgroundColor3 = C.Surface2 end
		end
		local label = text({
			Text = it.name, Font = F.Semi, TextSize = Env.touch and 15 or 14,
			TextColor3 = iconColor, TextTransparency = i == 1 and 0 or 1,
			Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -68, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b,
		})
		items[i] = { button = b, iconHolder = iconHolder, fg = ifg, holes = iholes, img = iimg, label = label, accent = it.accent }
		b.Activated:Connect(function()
			if cfg.onChange then cfg.onChange(i) end
		end)
		x += w
	end
	function api.Set(i, instant)
		i = math.clamp(tonumber(i) or 1, 1, n)
		api.index = i
		pill.Visible = true
		local d = instant and 0 or 0.42
		local xPos = 0
		for k, it in ipairs(items) do
			local selected = k == i
			local w = selected and activeW or compactW
			local color = navIconColor(it.accent, selected)
			local style, direction = EASE.Back, DIR.Out
			tween(it.button, d, { Position = UDim2.fromOffset(xPos, 0), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1 }, style, direction)
			tween(it.iconHolder, d, { Position = UDim2.fromOffset(selected and 32 or w / 2, h / 2) }, style, direction)
			tween(it.label, d * 0.88, {
				Position = UDim2.fromOffset(selected and 60 or 0, 0),
				Size = UDim2.new(1, selected and -68 or 0, 1, 0),
				TextTransparency = selected and 0 or 1,
				TextColor3 = color,
			}, EASE.Quint, DIR.Out)
			if it.img then tween(it.img, d, { ImageColor3 = color }) end
			for _, p in ipairs(it.fg) do tween(p, d, { BackgroundColor3 = color }) end
			for _, p in ipairs(it.holes) do tween(p, d, { BackgroundColor3 = C.Surface2 }) end
			if selected then
				local activeAccent = Prefs.theme == "classic" and (it.accent or C.Salmon) or C.Pink
				local pillColor = C.Surface2:Lerp(activeAccent, 0.26)
				pillStroke.Color = activeAccent
				pillGradient.Color = ColorSequence.new(activeAccent:Lerp(C.Surface2, 0.34), C.Surface2:Lerp(activeAccent, 0.26))
				tween(pill, d, { Position = UDim2.fromOffset(xPos + 3, 3), Size = UDim2.fromOffset(w - 6, h - 6), BackgroundColor3 = pillColor }, style, direction)
			end
			xPos += w
		end
	end
	function api.Clear(instant)
		api.index = 0
		pill.Visible = false
		local d = instant and 0 or 0.28
		local xPos = 0
		for _, it in ipairs(items) do
			local color = navIconColor(it.accent, false)
			tween(it.button, d, { Position = UDim2.fromOffset(xPos, 0), Size = UDim2.fromOffset(compactW, h), BackgroundTransparency = 1 }, EASE.Quint, DIR.Out)
			tween(it.iconHolder, d, { Position = UDim2.fromOffset(compactW / 2, h / 2) }, EASE.Quint, DIR.Out)
			tween(it.label, d, { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, 0), TextTransparency = 1, TextColor3 = color }, EASE.Quint, DIR.Out)
			if it.img then tween(it.img, d, { ImageColor3 = color }) end
			for _, part in ipairs(it.fg) do tween(part, d, { BackgroundColor3 = color }) end
			for _, part in ipairs(it.holes) do tween(part, d, { BackgroundColor3 = C.Surface2 }) end
			xPos += compactW
		end
	end
	function api.RefreshTheme()
		local xPos = 0
		for k, it in ipairs(items) do
			local selected = k == api.index
			local w = selected and activeW or compactW
			local color = navIconColor(it.accent, selected)
			if it.img then it.img.ImageColor3 = color end
			for _, p in ipairs(it.fg) do p.BackgroundColor3 = color end
			for _, p in ipairs(it.holes) do p.BackgroundColor3 = C.Surface2 end
			it.label.TextColor3 = color
			if selected and api.index > 0 then
				local activeAccent = Prefs.theme == "classic" and (it.accent or C.Salmon) or C.Pink
				pill.Visible = true
				pill.BackgroundColor3 = C.Surface2:Lerp(activeAccent, 0.18)
				pillStroke.Color = activeAccent
				pillGradient.Color = ColorSequence.new(activeAccent:Lerp(C.Surface2, 0.34), C.Surface2:Lerp(activeAccent, 0.26))
				pill.Position = UDim2.fromOffset(xPos + 3, 3)
				pill.Size = UDim2.fromOffset(w - 6, h - 6)
			elseif api.index == 0 then
				pill.Visible = false
			end
			xPos += w
		end
	end
	api.Set(1, true)
	return api
end

for gi, grp in ipairs(GROUPS) do
	if #grp.subs > 1 and grp.id ~= "home" then
		local sub = {}
		for _, id in ipairs(grp.subs) do
			sub[#sub + 1] = { id = id, name = TABS[G.TI[id]].name, glyph = GLYPH[id] or "home", pic = PIC[id], accent = TABS[G.TI[id]].accent }
		end
		G.SubBars[gi] = Ext.subBar({
			items = sub,
			accent = grp.accent,
			onChange = function(k)
				selectTab(G.TI[grp.subs[k]], false)
			end,
		})
	end
end

G.HomeNav = Ext.subBar({
	items = {
		{ name = "Home", glyph = "home", pic = PIC.home, topNavIndex = 0, accent = TABS[G.TI.home].accent },
		{ name = "Players", glyph = "players", pic = PIC.players, topNavIndex = 1, accent = TABS[G.TI.players].accent },
		{ name = "Temas", glyph = "brush", pic = PIC.themes, topNavIndex = 2, accent = TABS[G.TI.themes].accent },
		{ name = "Configurações", glyph = "gear", pic = PIC.config, topNavIndex = 3, accent = TABS[G.TI.config].accent },
	},
	activeWidth = Env.touch and 202 or 194,
	compactWidth = Env.touch and 76 or 74,
	position = UDim2.fromOffset(G.SIDE_W + 14, G.SUBBAR_TOP),
	parent = Window,
	visible = false,
	onChange = function(k)
		local targets = { G.TI.home, G.TI.players, G.TI.themes, G.TI.config }
		selectTab(targets[k], false)
	end,
})

G.SettingsNav = Ext.subBar({
	items = {
		{ name = "Geral", glyph = "gear", pic = PIC.config, accent = TABS[G.TI.config].accent },
		{ name = "Perfis", glyph = "card", pic = PIC.profiles, accent = TABS[G.TI.profiles].accent },
		{ name = "Botão", glyph = "spark", pic = PIC.fab, accent = TABS[G.TI.fab].accent },
	},
	activeWidth = Env.touch and 184 or 174,
	compactWidth = Env.touch and 76 or 72,
	position = UDim2.fromOffset(G.SIDE_W + 16, G.SUB_Y + G.HEAD_H),
	parent = Window,
	visible = false,
	onChange = function(k)
		local targets = { G.TI.config, G.TI.profiles, G.TI.fab }
		selectTab(targets[k], false)
	end,
})

-- área de arrastar a janela (faixa fina no topo + logo)
G.DragStrip = make("Frame", {
	Position = UDim2.fromOffset(G.SIDE_W, 0),
	Size = UDim2.new(1, -G.SIDE_W - 60, 0, 12),
	BackgroundTransparency = 1,
	Active = true,
	Parent = Window,
})

selectTab = function(i, instant)
	if G.CurrentTab == i then
		return
	end
	local prev = G.CurrentTab
	G.CurrentTab = i
	local g = G.groupOf[i]
	local pg = prev and G.groupOf[prev]
	G.groupSub[g] = i
	local sameGroup = pg == g
	local dx, dy = 0, 0
	if sameGroup and prev then
		dx = G.subPos[i] > G.subPos[prev] and 1 or -1
	else
		dy = (pg and g < pg) and -1 or 1
	end
	-- a página anterior some na hora: nada fica encavalado durante a animação
	for j, page in ipairs(G.Pages) do
		if j == i then
			page.Visible = true
			local home = UDim2.fromOffset(G.SIDE_W, G.pageY[j])
			if instant or Prefs.reduceMotion then
				if page:IsA("CanvasGroup") then
					page.GroupTransparency = 0
				end
				page.Position = home
			else
				if page:IsA("CanvasGroup") then
					page.GroupTransparency = 1
				end
				page.Position = home + UDim2.fromOffset(30 * dx, 22 * dy)
				tween(page, 0.42, { GroupTransparency = 0, Position = home })
			end
		else
			page.Visible = false
		end
	end
	for gi, seg in pairs(G.SubBars) do
		seg.frame.Visible = gi == g
	end
	if G.SubBars[g] then
		G.SubBars[g].Set(G.subPos[i], instant == true)
	end
	if G.HomeNav then
		local inHome = g == G.groupOf[G.TI.home]
		G.HomeNav.frame.Visible = inHome
		local navIndex = ({
			[G.TI.home] = 1, [G.TI.players] = 2, [G.TI.themes] = 3,
			[G.TI.config] = 4, [G.TI.profiles] = 4, [G.TI.fab] = 4,
		})[i]
		local settingsIndex = ({ [G.TI.config] = 1, [G.TI.profiles] = 2, [G.TI.fab] = 3 })[i]
		if navIndex then G.HomeNav.Set(navIndex, instant == true) end
		G.SettingsNav.frame.Visible = settingsIndex ~= nil
		if settingsIndex then G.SettingsNav.Set(settingsIndex, instant == true) end
	end
	local d = instant and 0 or 0.4
	local indicatorAccent = Prefs.theme == "classic" and (GROUPS[g].accent or C.Salmon) or C.Pink
tween(G.Indicator, d, { Position = UDim2.fromOffset(0, (g - 1) * (G.TAB_H + G.TAB_GAP)), BackgroundColor3 = indicatorAccent })
tween(G.IndicatorBar, d, { BackgroundColor3 = indicatorAccent })
	for gi, ui in ipairs(G.MainUI) do
		local sel = gi == g
		local acc = GROUPS[gi].accent
		local iconColor = navIconColor(acc, sel)
		tween(ui.label, d * 0.6, { TextColor3 = sel and C.Text or C.Sub })
		tween(ui.tile, d, { BackgroundColor3 = sel and C.Surface2:Lerp((Prefs.theme == "classic" and (acc or C.Salmon) or C.Pink), 0.24) or C.Surface2 })
		if ui.img then
			tween(ui.img, d, { ImageColor3 = iconColor })
		end
		for _, f in ipairs(ui.fg) do
			tween(f, d, { BackgroundColor3 = iconColor })
		end
		local selectedTileColor = sel and C.Surface2:Lerp((Prefs.theme == "classic" and (acc or C.Salmon) or C.Pink), 0.24) or C.Surface2
		for _, f in ipairs(ui.holes) do
			tween(f, d, { BackgroundColor3 = selectedTileColor })
		end
		if sel and not sameGroup and not instant and not Prefs.reduceMotion then
			ui.tileScale.Scale = 0.8
			tween(ui.tileScale, 0.5, { Scale = 1 }, EASE.Back)
		end
	end
	-- animação de entrada: desenho do cabeçalho + cartões em cascata
	if not instant and not Prefs.reduceMotion then
		local t = G.TabUI[i]
		if t and t.motifScale and t.motif then
			t.motifScale.Scale = 0.6
			t.motif.Rotation = -12
			tween(t.motifScale, 0.6, { Scale = 1 }, EASE.Back)
			tween(t.motif, 0.6, { Rotation = 0 }, EASE.Back)
		end
		local kids = {}
		for _, k in ipairs(G.Bodies[i]:GetChildren()) do
			if k:IsA("GuiObject") and k.Visible then
				kids[#kids + 1] = k
			end
		end
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		local n = 0
		for _, k in ipairs(kids) do
			local sc = k:FindFirstChildOfClass("UIScale")
			if sc then
				n += 1
				if n > 8 then
					break
				end
				sc.Scale = 0.96
				task.delay(n * 0.03, function()
					tween(sc, 0.4, { Scale = 1 }, EASE.Back)
				end)
			end
		end
		if Ext.TabEnter and Ext.TabEnter[i] then
			Ext.TabEnter[i]()
		end
	end
	if Ext.OnShow and Ext.OnShow[i] then
		Ext.OnShow[i]()
	end
	if G.TabTick[i] then
		G.TabTick[i]()
	end
end

-- linhas de opções do motor (Ajustes + Farm), para sincronizar estado
G.OptionRows = {}
local function kindColor(kind, accent)
	if kind == "on" then
		return accent
	elseif kind == "warn" then
		return C.Warn
	elseif kind == "busy" then
		return C.Sub
	end
	return C.Dim
end
local function syncRows()
	for id, r in pairs(G.OptionRows) do
		local opt = G.ById[id]
		local locked = opt and opt.locked == true
		if r.SetLocked then
			r.SetLocked(locked)
		end
		r.Set(Active[id] == true and not locked)
		local t, kind = statusOf(id)
		r.SetStatus(t, kindColor(kind, r.accent))
	end
end

G.Refreshers = {}
local scheduleSave -- definido junto do salvamento

local function optionRow(parent, order, opt, accent, onToggle)
	local cfg = {
		title = opt.title,
		desc = opt.desc,
		accent = accent,
		status = true,
		initial = Active[opt.id],
		locked = opt.locked,
		onLocked = function()
			toast(T("Indisponível neste executor/versão do Roblox"), C.Warn)
		end,
		onToggle = onToggle,
	}
	if opt.choices then
		cfg.stepper = {
			choices = opt.choices,
			index = opt.choiceIndex,
			fmt = opt.fmt,
			onChange = function(v, i)
				opt.choiceIndex = i
				if opt.onChoice then
					opt.onChoice(v)
				end
				if scheduleSave then
					scheduleSave()
				end
			end,
		}
	end
	local r = SwitchRow(parent, order, cfg)
	opt.stepper = r.stepper
	G.OptionRows[opt.id] = r
	return r
end

--------------------------------------------------------------------------
-- MOVIMENTO (EXPLOITS › Universal › Movement): WalkSpeed, Fly, Infinite Jump e NoClip
--------------------------------------------------------------------------
Ext.mv = { speed = 50, flySpeed = 60, cflySpeed = 60 }

-- velocidade do voo: entrada relativa à câmera (x direita, y sobe, z trás), com a diagonal limitada à velocidade
function Ext.mvVelocity(look, right, x, y, z, speed)
	local dir = right * x + look * -z + Vector3.new(0, y, 0)
	if dir.Magnitude > 1 then
		dir = dir.Unit
	end
	return dir * speed
end

Ext.run(function()
	local function myHum()
		local ch = LocalPlayer.Character
		return ch and ch:FindFirstChildOfClass("Humanoid")
	end

	-- WalkSpeed: reaplica a cada frame e devolve a velocidade original ao desligar
	local WS = { conn = nil, orig = setmetatable({}, { __mode = "k" }) }
	local function wsOn()
		WS.conn = RunService.Heartbeat:Connect(function()
			local hum = myHum()
			if hum and hum.Health > 0 then
				if WS.orig[hum] == nil then
					WS.orig[hum] = hum.WalkSpeed
				end
				if hum.WalkSpeed ~= Ext.mv.speed then
					hum.WalkSpeed = Ext.mv.speed
				end
			end
		end)
		return true
	end
	local function wsOff()
		if WS.conn then
			WS.conn:Disconnect()
			WS.conn = nil
		end
		for hum, orig in pairs(WS.orig) do
			pcall(function()
				hum.WalkSpeed = orig
			end)
		end
		table.clear(WS.orig)
	end

	-- Fly: LinearVelocity + AlignOrientation no HumanoidRootPart; a direção vem do controle do jogo
	local FLY = { conns = {}, objs = {}, hum = nil, root = nil, lv = nil, ao = nil, prev = nil, controls = nil }
	local function flyControls()
		if FLY.controls == nil then
			FLY.controls = false
			pcall(function()
				local ps = LocalPlayer:FindFirstChild("PlayerScripts")
				local mod = ps and ps:FindFirstChild("PlayerModule")
				if mod then
					FLY.controls = require(mod):GetControls()
				end
			end)
		end
		return FLY.controls or nil
	end
	local function flyInput()
		local typing = UserInputService:GetFocusedTextBox() ~= nil
		local x, z, got = 0, 0, false
		local c = flyControls()
		if c then
			local ok, v = pcall(function()
				return c:GetMoveVector()
			end)
			if ok and typeof(v) == "Vector3" then
				x, z, got = v.X, v.Z, true
			end
		end
		local function key(k)
			return (not typing and UserInputService:IsKeyDown(k)) and 1 or 0
		end
		if not got then
			x = key(Enum.KeyCode.D) - key(Enum.KeyCode.A)
			z = key(Enum.KeyCode.S) - key(Enum.KeyCode.W)
		end
		local y = key(Enum.KeyCode.Space) - math.max(key(Enum.KeyCode.LeftControl), key(Enum.KeyCode.LeftShift))
		return x, y, z
	end
	local function flyStep()
		local cam = Workspace.CurrentCamera
		local root, lv, ao = FLY.root, FLY.lv, FLY.ao
		if not (cam and root and root.Parent and lv and lv.Parent and ao) then
			return
		end
		local x, y, z = flyInput()
		local cf = cam.CFrame
		lv.VectorVelocity = Ext.mvVelocity(cf.LookVector, cf.RightVector, x, y, z, Ext.mv.flySpeed)
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if flat.Magnitude > 0.01 then
			ao.CFrame = CFrame.lookAt(Vector3.zero, flat)
		end
	end
	local function flyDetach()
		for _, o in ipairs(FLY.objs) do
			pcall(function()
				o:Destroy()
			end)
		end
		table.clear(FLY.objs)
		local hum, root, prev = FLY.hum, FLY.root, FLY.prev
		pcall(function()
			if hum and prev ~= nil then
				hum.PlatformStand = prev
			end
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end)
		FLY.hum, FLY.root, FLY.lv, FLY.ao, FLY.prev = nil, nil, nil, nil, nil
	end
	local function flyAttach(char)
		flyDetach()
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not (hum and root) then
			return
		end
		local att = Instance.new("Attachment")
		att.Name = "SillyFlyAttachment"
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Name = "SillyFlyVelocity"
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.MaxForce = math.huge
		lv.VectorVelocity = Vector3.zero
		lv.Parent = root
		local ao = Instance.new("AlignOrientation")
		ao.Name = "SillyFlyOrientation"
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = att
		ao.RigidityEnabled = false
		ao.MaxTorque = math.huge
		ao.Responsiveness = 30
		ao.CFrame = root.CFrame.Rotation
		ao.Parent = root
		FLY.objs = { att, lv, ao }
		FLY.hum, FLY.root, FLY.lv, FLY.ao = hum, root, lv, ao
		FLY.prev = hum.PlatformStand
		hum.PlatformStand = true
	end
	local function flyOn()
		if LocalPlayer.Character then
			flyAttach(LocalPlayer.Character)
		end
		table.insert(FLY.conns, LocalPlayer.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			char:WaitForChild("HumanoidRootPart", 10)
			if Active.mv_fly then
				flyAttach(char)
			end
		end))
		table.insert(FLY.conns, RunService.Heartbeat:Connect(flyStep))
		return true
	end
	local function flyOff()
		for _, c in ipairs(FLY.conns) do
			c:Disconnect()
		end
		table.clear(FLY.conns)
		flyDetach()
	end

	-- CFly: voa movendo o CFrame do HumanoidRootPart (sem LinearVelocity), para jogos que detectam o Fly normal
	local CF = { conn = nil, hum = nil, root = nil, prev = nil }
	local function cflyRelease()
		local hum, root, prev = CF.hum, CF.root, CF.prev
		pcall(function()
			if hum and prev ~= nil then
				hum.PlatformStand = prev
			end
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end)
		CF.hum, CF.root, CF.prev = nil, nil, nil
	end
	local function cflyStep(dt)
		local cam = Workspace.CurrentCamera
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (cam and hum and root and hum.Health > 0) then
			return
		end
		if CF.hum ~= hum then
			cflyRelease()
			CF.hum, CF.root, CF.prev = hum, root, hum.PlatformStand
			hum.PlatformStand = true
		end
		local x, y, z = flyInput()
		local cf = cam.CFrame
		local pos = root.Position + Ext.mvVelocity(cf.LookVector, cf.RightVector, x, y, z, Ext.mv.cflySpeed) * math.min(dt, 0.1)
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		if flat.Magnitude > 0.01 then
			root.CFrame = CFrame.lookAt(pos, pos + flat)
		else
			root.CFrame = CFrame.new(pos) * root.CFrame.Rotation
		end
	end
	local function cflyOn()
		CF.conn = RunService.Heartbeat:Connect(cflyStep)
		return true
	end
	local function cflyOff()
		if CF.conn then
			CF.conn:Disconnect()
			CF.conn = nil
		end
		cflyRelease()
	end

	-- Infinite Jump: cada pedido de pulo vira um pulo novo, mesmo no ar
	local JUMP = { conn = nil }
	local function jumpOn()
		JUMP.conn = UserInputService.JumpRequest:Connect(function()
			local hum = myHum()
			if hum and hum.Health > 0 then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
		return true
	end
	local function jumpOff()
		if JUMP.conn then
			JUMP.conn:Disconnect()
			JUMP.conn = nil
		end
	end

	-- NoClip: tira a colisão das partes do personagem a cada passo da física e devolve ao desligar
	local CLIP = { conn = nil, orig = setmetatable({}, { __mode = "k" }) }
	local function clipOn()
		CLIP.conn = RunService.Stepped:Connect(function()
			local ch = LocalPlayer.Character
			if not ch then
				return
			end
			for _, p in ipairs(ch:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then
					CLIP.orig[p] = true
					p.CanCollide = false
				end
			end
		end)
		return true
	end
	local function clipOff()
		if CLIP.conn then
			CLIP.conn:Disconnect()
			CLIP.conn = nil
		end
		for p in pairs(CLIP.orig) do
			pcall(function()
				p.CanCollide = true
			end)
		end
		table.clear(CLIP.orig)
	end

	G.MOVEMENT_OPTIONS = {
		{ id = "mv_speed", cat = "VELOCIDADE", title = "WalkSpeed", desc = "Corre mais rápido (o padrão do Roblox é 16)",
		  custom = { on = wsOn, off = wsOff },
		  statusText = function()
			  return T("Ativo") .. " · " .. Ext.mv.speed
		  end },
		{ id = "mv_fly", cat = "VOO", title = "Fly", desc = "Voa pelo mapa · Espaço sobe, Ctrl desce",
		  custom = { on = flyOn, off = flyOff },
		  statusText = function()
			  return T("Ativo") .. " · " .. Ext.mv.flySpeed
		  end },
		{ id = "mv_cfly", cat = "VOO", title = "CFly (CFrame)", desc = "Voa movendo o CFrame · alternativa ao Fly normal",
		  custom = { on = cflyOn, off = cflyOff },
		  statusText = function()
			  return T("Ativo") .. " · " .. Ext.mv.cflySpeed
		  end },
		{ id = "mv_jump", cat = "OUTROS", title = "Infinite Jump", desc = "Pula de novo no ar, quantas vezes quiser",
		  custom = { on = jumpOn, off = jumpOff } },
		{ id = "mv_noclip", cat = "OUTROS", title = "NoClip", desc = "Atravessa paredes e chão · use com Fly",
		  custom = { on = clipOn, off = clipOff } },
	}
	for _, opt in ipairs(G.MOVEMENT_OPTIONS) do
		register(opt)
	end
end)

--------------------------------------------------------------------------
-- ABA 1 · PRESETS
--------------------------------------------------------------------------
G.fpsValue, G.frameMs = 60, 16.7

local function getPing()
	-- GetNetworkPing é a API pública de latência RTT do LocalPlayer.
	-- Evita depender de StatsItem:GetValue(), que tem segurança Plugin e pode
	-- retornar outra métrica (Data Ping), misturando medidas diferentes no histórico.
	local ok, ping = pcall(function()
		return LocalPlayer:GetNetworkPing() * 1000
	end)
	if ok and type(ping) == "number" and ping == ping and ping > 0 and ping < math.huge then
		return ping
	end
	return nil
end

local function fpsColor(fps)
	return fps >= 55 and STATUS_COLORS.Good or (fps >= 30 and STATUS_COLORS.Mid or STATUS_COLORS.Bad)
end

-- Gradiente semântico do gráfico: vermelho (FPS baixo), âmbar (intermediário), verde (bom).
-- As cores são interpoladas continuamente para evitar mudanças bruscas entre amostras.
local function graphFpsColor(fps)
	fps = math.clamp(tonumber(fps) or 0, 1, 240)
	local red = rgb(242, 76, 76)
	local amber = rgb(246, 190, 82)
	local green = rgb(104, 211, 132)
	if fps <= 30 then
		return red:Lerp(amber, math.clamp((fps - 18) / 12, 0, 1))
	elseif fps < 55 then
		return amber:Lerp(green, math.clamp((fps - 30) / 25, 0, 1))
	end
	return green
end

Ext.run(function()
	local tab, body = TABS[G.TI.presets], G.Bodies[G.TI.presets]
	local A = tab.accent

	-- cartão "feito para este jogo": benchmark + preset salvo por jogo
	do
		local GKEY = tostring(game.PlaceId)
		Ext.GKEY = GKEY
		local function entry()
			local e = Ext.Games[GKEY]
			if type(e) ~= "table" then
				e = {}
				Ext.Games[GKEY] = e
			end
			return e
		end


		-- Métrica exclusiva da página Presets: FPS de referência vs FPS atual.
		-- O traçado usa amostras reais de G.fpsValue, capturadas enquanto esta aba está ativa.
		local compare = make("Frame", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 178),
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
			Parent = body,
		}, { corner(17), stroke(C.Stroke, 1, 0.04) })
		text({ Text = "DESEMPENHO DO JOGO", Font = F.Bold, TextSize = 11, TextColor3 = A,
			Position = UDim2.fromOffset(17, 11), Size = UDim2.new(1, -34, 0, 14), Parent = compare })
		text({ Text = "FPS de referência e medição ao vivo",
			TextSize = 10, TextColor3 = C.Sub, Position = UDim2.fromOffset(17, 25),
			Size = UDim2.new(1, -34, 0, 12), TextTruncate = Enum.TextTruncate.AtEnd, Parent = compare })

		local valueRow = make("Frame", {
			Position = UDim2.fromOffset(16, 48), Size = UDim2.new(0.45, -14, 0, 78),
			BackgroundTransparency = 1, Parent = compare,
		}, { list(Enum.FillDirection.Horizontal, 7, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
		local beforeBox = make("Frame", {
			Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = C.Surface2,
			BorderSizePixel = 0, Parent = valueRow,
		}, { corner(10), stroke(C.Stroke, 1, 0.1) })
		local currentBox = make("Frame", {
			Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = C.Surface2,
			BorderSizePixel = 0, Parent = valueRow,
		}, { corner(10), stroke(C.Salmon, 1, 0.58) })
		text({ Text = "ANTES · FPS", Font = F.Bold, TextSize = 8, TextColor3 = C.Dim,
			Position = UDim2.fromOffset(9, 7), Size = UDim2.new(1, -16, 0, 11), Parent = beforeBox })
		local beforeValue = text({ Text = "—", Font = F.Heavy, TextSize = Env.touch and 13 or 16, TextColor3 = C.Sub,
			Position = UDim2.fromOffset(9, 21), Size = UDim2.new(1, -16, 0, 22), Parent = beforeBox })
		text({ Text = "REFERÊNCIA", Font = F.Semi, TextSize = 8, TextColor3 = C.Dim,
			Position = UDim2.fromOffset(9, 46), Size = UDim2.new(1, -16, 0, 10), Parent = beforeBox })
		text({ Text = "AGORA · FPS", Font = F.Bold, TextSize = 8, TextColor3 = C.Salmon,
			Position = UDim2.fromOffset(9, 7), Size = UDim2.new(1, -16, 0, 11), Parent = currentBox })
		local currentValue = text({ Text = "—", Font = F.Heavy, TextSize = Env.touch and 13 or 16, TextColor3 = C.Text,
			Position = UDim2.fromOffset(9, 21), Size = UDim2.new(1, -16, 0, 22), Parent = currentBox })
		local deltaValue = text({ Text = "AO VIVO", Font = F.Semi, TextSize = 8, TextColor3 = C.Dim,
			Position = UDim2.fromOffset(9, 46), Size = UDim2.new(1, -16, 0, 10), TextTruncate = Enum.TextTruncate.AtEnd, Parent = currentBox })

		local plot = make("Frame", {
			Position = UDim2.new(0.47, 0, 0, 30), Size = UDim2.new(0.53, -16, 0, 140),
			BackgroundTransparency = 1, ClipsDescendants = true, Parent = compare,
		})
		-- Histórico compacto em barras verticais, no mesmo estilo visual do gráfico da aba Rede.
		-- As leituras continuam vindo do frame-time real, sem fabricar valores.
		local GRAPH_SAMPLE_INTERVAL = 0.38
		local BAR_COUNT = 18
		local liveSamples = {}
		local sampleAccumulator = 0
		local smoothedFrameTime = nil
		local barsLayout = make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
			Parent = plot,
		})
		local fpsBars = {}
		for i = 1, BAR_COUNT do
			local bar = make("Frame", {
				Name = "FPSHistoryBar" .. i,
				LayoutOrder = i,
				AnchorPoint = Vector2.new(0, 1),
				Size = UDim2.new(1 / BAR_COUNT, -2, 0.05, 0),
				BackgroundColor3 = C.Surface2,
				BackgroundTransparency = 0.18,
				BorderSizePixel = 0,
				Parent = plot,
			}, { corner(3) })
			fpsBars[i] = bar
		end
		local function updateFpsBars()
			local count = #liveSamples
			local maxFps = 75
			local offset = BAR_COUNT - count
			for i = 1, BAR_COUNT do
				local value = liveSamples[i - offset]
				local bar = fpsBars[i]
				local height = value and math.clamp(value / maxFps, 0.12, 1) or 0.07
				local color = value and graphFpsColor(value) or C.Surface2
				bar.BackgroundColor3 = color
				bar.BackgroundTransparency = value and (i == BAR_COUNT and 0 or 0.28) or 0.55
				local targetSize = UDim2.new(1 / BAR_COUNT, -2, height, 0)
				if value then
					tween(bar, 0.58, { Size = targetSize, BackgroundColor3 = color })
				else
					bar.Size = targetSize
				end
			end
		end
		plot:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(updateFpsBars)
		end)
		local function refreshMetricLabels()
			local e = Ext.Games[GKEY]
			local fps = e and type(e.fps) == "table" and e.fps or {}
			local baseline = tonumber(fps.base)
			local current = tonumber(G.fpsValue)
			beforeValue.Text = baseline and tostring(math.floor(baseline + 0.5)) or "—"
			currentValue.Text = current and current > 0 and tostring(math.floor(current + 0.5)) or "—"
			currentValue.TextColor3 = current and current > 0 and graphFpsColor(current) or C.Sub
			if baseline and current and current > 0 then
				local pct = math.floor((current / math.max(baseline, 1) - 1) * 100 + 0.5)
				local sign = pct > 0 and "+" or ""
				deltaValue.Text = sign .. tostring(pct) .. "% VS. ANTES"
				deltaValue.TextColor3 = pct > 0 and STATUS_COLORS.Good or (pct < 0 and STATUS_COLORS.Mid or C.Dim)
			else
				deltaValue.Text = baseline and "AGUARDANDO FPS" or "RODE O BENCHMARK"
				deltaValue.TextColor3 = C.Dim
			end
		end
		-- Coleta independente do Tick geral; as barras avançam com amostras reais em intervalos regulares.
		local graphWasActive = false
		track(RunService.RenderStepped:Connect(function(dt)
			if Destroyed then return end
			local active = G.isOpen and G.CurrentTab == G.TI.presets and plot.Visible
			if not active then
				graphWasActive = false
				return
			end
			if not graphWasActive then
				graphWasActive = true
				sampleAccumulator = 0
			end
			local frameDt = math.clamp(dt, 1 / 240, 0.25)
			if not smoothedFrameTime then
				smoothedFrameTime = frameDt
			else
				local alpha = 1 - math.exp(-frameDt / 0.70)
				smoothedFrameTime += (frameDt - smoothedFrameTime) * alpha
			end
			local liveFps = math.clamp(1 / math.max(smoothedFrameTime, 1 / 240), 1, 240)
			liveFps = math.floor(liveFps / 2 + 0.5) * 2
			sampleAccumulator += dt
			if sampleAccumulator >= GRAPH_SAMPLE_INTERVAL then
				sampleAccumulator %= GRAPH_SAMPLE_INTERVAL
				table.insert(liveSamples, liveFps)
				if #liveSamples > BAR_COUNT then table.remove(liveSamples, 1) end
				updateFpsBars()
			end
		end))
		G.TabTick[G.TI.presets] = refreshMetricLabels
		table.insert(G.Refreshers, refreshMetricLabels)
		refreshMetricLabels()

		local card = make("Frame", {
			LayoutOrder = 5,
			Size = UDim2.new(1, 0, 0, 210),
			BackgroundColor3 = C.Surface:Lerp(A, 0.035),
			BorderSizePixel = 0,
			Parent = body,
		}, { corner(18), stroke(C.Stroke, 1, 0.02) })
		local mark = make("Frame", {
			Position = UDim2.fromOffset(17, 12), Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = card,
		}, { corner(9) })
		Ext.icon(mark, "pulse", 18, A)
		text({ Text = "FEITO PARA ESTE JOGO", Font = F.Bold, TextSize = 11, TextColor3 = A,
			Position = UDim2.fromOffset(52, 12), Size = UDim2.new(1, -70, 0, 14), Parent = card })
		local gameLabel = text({ Text = "…", Font = F.Heavy, TextSize = 15,
			Position = UDim2.fromOffset(52, 29), Size = UDim2.new(1, -70, 0, 19),
			TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		text({ Text = "O benchmark avalia o que pesa neste jogo e cria perfis de otimização.",
			TextSize = 10, TextColor3 = C.Sub, Position = UDim2.fromOffset(52, 49),
			Size = UDim2.new(1, -70, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })

		local profileRow = make("Frame", {
			Position = UDim2.fromOffset(17, 76), Size = UDim2.new(0.66, -26, 0, 58),
			BackgroundTransparency = 1, Parent = card,
		}, { list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
		local profileButtons = {}
		local profileSpecs = {
			{ key = "competitive", title = "Competitivo", icon = "pulse", color = C.Peach, fpsKey = "comp" },
			{ key = "performance", title = "Desempenho", icon = "sparkle", color = C.Salmon, fpsKey = "perf" },
		}
		for i, spec in ipairs(profileSpecs) do
			local button = make("TextButton", {
				LayoutOrder = i, Text = "", AutoButtonColor = false,
				Size = UDim2.new(0.5, -4, 1, 0),
				BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = profileRow,
			}, { corner(11), stroke(C.Stroke, 1, 0.06) })
			local iconTile = make("Frame", {
				Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(27, 27),
				BackgroundTransparency = 1, BorderSizePixel = 0, Parent = button,
			})
			Ext.icon(iconTile, spec.icon, 23, spec.color)
			text({ Text = spec.title, Font = F.Bold, TextSize = 10, TextColor3 = C.Text,
				Position = UDim2.fromOffset(40, 9), Size = UDim2.new(1, -48, 0, 13),
				TextTruncate = Enum.TextTruncate.AtEnd, Parent = button })
			local detail = text({ Text = "Aguardando benchmark", Font = F.Semi, TextSize = 8.5,
				TextColor3 = C.Dim, Position = UDim2.fromOffset(40, 26),
				Size = UDim2.new(1, -48, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = button })
			profileButtons[spec.key] = { button = button, detail = detail, spec = spec }
			button.Activated:Connect(function()
				local e = Ext.Games[GKEY]
				if not e or type(e[spec.key]) ~= "table" then
					toast("Rode o benchmark primeiro", C.Warn)
					return
				end
				Ext.applyTweaks(e[spec.key])
				burst(button, UDim2.new(0.5, 0, 0.5, 0), 6, 48)
				toast(T("Preset") .. " " .. T(spec.title) .. " " .. T("aplicado"), spec.color)
			end)
		end

		local actionWidth = Env.touch and UDim2.new(0.32, 0, 0, 35) or UDim2.new(0.30, 0, 0, 35)
		local benchBtn = Button(card, {
			text = Env.touch and "Benchmark" or "Iniciar benchmark",
			style = "filled", accent = A, size = actionWidth,
			anchor = Vector2.new(1, 0), position = UDim2.new(1, -17, 0, 76),
		})
		local saveBtn = Button(card, {
			text = Env.touch and "Salvar" or "Salvar ajustes atuais",
			style = "tinted", accent = A, size = actionWidth,
			anchor = Vector2.new(1, 0), position = UDim2.new(1, -17, 0, 118),
		})

		-- O progresso ocupa a faixa dos perfis durante a execução, sem cobrir o restante do cartão.
		local prog = make("Frame", {
			Position = UDim2.fromOffset(17, 78), Size = UDim2.new(1, -34, 0, 54),
			BackgroundTransparency = 1, Visible = false, Parent = card,
		})
		local progText = text({ Text = "", Font = F.Bold, TextSize = 11, TextColor3 = C.Text,
			Size = UDim2.new(1, -108, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = prog })
		local progTrack = make("Frame", {
			Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, -108, 0, 6),
			BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = prog,
		}, { corner("full") })
		local progFill = make("Frame", {
			Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White,
			BorderSizePixel = 0, Parent = progTrack,
		}, { corner("full"), make("UIGradient", { Color = G.BRAND }) })
		local cancelBtn = Button(prog, {
			text = "Cancelar", style = "ghost", size = UDim2.fromOffset(94, 31),
			anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0),
		})

		text({ Text = "AO ENTRAR NESTE JOGO", Font = F.Bold, TextSize = 9, TextColor3 = C.Sub,
			Position = UDim2.fromOffset(17, 145), Size = UDim2.new(1, -34, 0, 13), Parent = card })
		local AUTO = { false, "competitive", "performance", "custom" }
		local autoSeg
		autoSeg = Segmented(card, {
			items = { "Nada", "Competitivo", "Desempenho", "Meu preset" },
			accent = A, size = UDim2.new(1, -34, 0, 31),
			position = UDim2.fromOffset(17, 164),
			onChange = function(i)
				local e = entry()
				local key = AUTO[i]
				if key and type(e[key]) ~= "table" then
					toast(key == "custom" and "Salve um preset para este jogo primeiro" or "Rode o benchmark primeiro", C.Warn)
					autoSeg.Set(1, true)
					e.auto = nil
					return
				end
				e.auto = key or nil
				if key then toast("Será aplicado sozinho quando você entrar neste jogo", A) end
				scheduleSave()
			end,
		})

		local function paint()
			local e = Ext.Games[GKEY]
			local fps = e and type(e.fps) == "table" and e.fps or {}
			for _, profile in pairs(profileButtons) do
				local cfg = e and e[profile.spec.key]
				local measured = tonumber(fps[profile.spec.fpsKey])
				if type(cfg) == "table" and measured then
					local count = type(cfg.on) == "table" and #cfg.on or 0
					profile.detail.Text = string.format("%d FPS · %d efeitos", math.floor(measured + 0.5), count)
					profile.detail.TextColor3 = profile.spec.color
				else
					profile.detail.Text = "Aguardando benchmark"
					profile.detail.TextColor3 = C.Dim
				end
			end
			local idx = 1
			for i2, key in ipairs(AUTO) do
				if key and e and e.auto == key then idx = i2 end
			end
			autoSeg.Set(idx, true)
			refreshMetricLabels()
		end

		saveBtn.Activated:Connect(function()
			local e = entry()
			e.custom = Ext.captureTweaks()
			e.auto = "custom"
			e.name = Ext.gameName
			paint()
			scheduleSave()
			burst(card, UDim2.new(0.72, 0, 0, 126), 6, 40)
			toast("Preset salvo para este jogo", A)
		end)

		-- benchmark -------------------------------------------------------
		local GROUPS = {
			{ name = "Sombras", ids = { "shadows", "part_shadows" } },
			{ name = "Pós-processamento", ids = { "post_fx" } },
			{ name = "Partículas e fogo", ids = { "particles", "fire_smoke" } },
			{ name = "Luzes e atmosfera", ids = { "lights", "atmosphere", "reflections" } },
			{ name = "Água e grama", ids = { "water_waves", "water_reflect", "grass" } },
			{ name = "Malhas e brilho", ids = { "mesh_fidelity", "reflectance" } },
			{ name = "Qualidade gráfica", ids = { "quality" }, quality = 3 },
		}
		-- o que atrapalha a visão em jogo competitivo (sempre sai do Competitivo)
		local CLARITY = { "fog", "post_fx", "particles", "fire_smoke", "atmosphere", "reflections", "water_waves", "reverb", "sky" }
		-- nunca entram nos presets gerados (o jogador decide em Ajustes)
		local NEVER = { materials = true, textures = true, render_dist = true, fps_unlock = true, accessories = true, anim_others = true }

		local bench = { running = false, token = 0 }
		local function setRunning(v)
			bench.running = v
			prog.Visible = v
			profileRow.Visible = not v
			benchBtn.inst.Visible = not v
			saveBtn.inst.Visible = not v
		end
		local function measure(sec)
			local frames = 0
			local conn = RunService.RenderStepped:Connect(function()
				frames += 1
			end)
			local t0 = os.clock()
			task.wait(sec)
			conn:Disconnect()
			return frames / math.max(os.clock() - t0, 0.01)
		end
		local function step(msg, p)
			progText.Text = msg
			tween(progFill, 0.4, { Size = UDim2.fromScale(p, 1) })
		end
		local function capOf(ids, quality)
			local list = {}
			local seen = {}
			for _, id in ipairs(ids) do
				if not seen[id] and G.ById[id] and not NEVER[id] then
					seen[id] = true
					list[#list + 1] = id
				end
			end
			return { on = list, choices = { quality = quality or 3 } }
		end

		local function run()
			bench.token += 1
			local my = bench.token
			local function alive()
				return bench.token == my and not Destroyed
			end
			setRunning(true)
			local snapshot = Ext.captureTweaks(true)
			local all = {}
			for _, opt in ipairs(OPTIONS) do
				-- Benchmark mede gráficos sem alterar preferências manuais de acessórios/animações.
				all[opt.id] = opt.manualOnly and Active[opt.id] == true or false
			end
			if Env.setfpscap then
				pcall(Env.setfpscap, 999) -- sem limite para medir de verdade
			end
			State.preset = nil
			setOptions(all)
			step(T("Medindo o jogo original"), 0.05)
			task.wait(1)
			local base = measure(2.5)
			local results = {}
			for gi, g in ipairs(GROUPS) do
				if not alive() then
					break
				end
				step(T("Testando") .. ": " .. T(g.name), 0.08 + gi / #GROUPS * 0.62)
				if g.quality then
					setChoice(G.ById.quality, g.quality)
				end
				local on = {}
				for _, id in ipairs(g.ids) do
					on[id] = true
				end
				setOptions(on)
				task.wait(0.9)
				local fps = measure(1.6)
				local items = 0
				for _, id in ipairs(g.ids) do
					items += G.Stat[id].items
				end
				results[gi] = { gain = fps - base, items = items }
				local off = {}
				for _, id in ipairs(g.ids) do
					off[id] = false
				end
				setOptions(off)
				task.wait(0.3)
			end
			if not alive() then
				Ext.applyTweaks(snapshot, true)
				Fps.apply(Active)
				setRunning(false)
				return
			end
			-- decide: o que pesa de verdade neste jogo
			local threshold = math.max(1, base * 0.03)
			local capped = base >= 57 and not Env.setfpscap -- já no limite: decide pela quantidade de efeitos
			local function heavy(gi)
				local r = results[gi]
				return r and (r.gain >= threshold or (capped and r.items >= 25))
			end
			local comp = table.clone(CLARITY)
			local perf = table.clone(CLARITY)
			local qualityHeavy = false
			for gi, g in ipairs(GROUPS) do
				if g.quality then
					qualityHeavy = heavy(gi)
				elseif heavy(gi) then
					for _, id in ipairs(g.ids) do
						table.insert(comp, id)
					end
				end
				for _, id in ipairs(g.ids) do
					if id ~= "quality" then
						table.insert(perf, id)
					end
				end
			end
			table.insert(perf, "quality")
			if qualityHeavy then
				table.insert(comp, "quality")
			end
			local compCap = capOf(comp, 5)
			local perfCap = capOf(perf, base < 40 and 1 or 3)

			step(T("Medindo o preset Competitivo"), 0.8)
			Ext.applyTweaks(compCap)
			task.wait(1)
			local compFps = alive() and measure(2) or nil
			step(T("Medindo o preset Desempenho"), 0.92)
			Ext.applyTweaks(perfCap)
			task.wait(1)
			local perfFps = alive() and measure(2) or nil

			Ext.applyTweaks(snapshot, true)
			Fps.apply(Active)
			setRunning(false)
			if not alive() or not compFps or not perfFps then
				return
			end
			local e = entry()
			e.competitive, e.performance = compCap, perfCap
			e.fps = { base = base, comp = compFps, perf = perfFps }
			e.name = Ext.gameName
			paint()
			scheduleSave()
			burst(card, UDim2.new(0.5, 0, 0, 128), 12, 120)
			toast(capped and "Benchmark pronto · o jogo já estava no limite de FPS, a escolha usou a quantidade de efeitos" or "Benchmark pronto · toque num resultado para aplicar", A)
		end

		benchBtn.Activated:Connect(function()
			if not bench.running then
				task.spawn(run)
			end
		end)
		cancelBtn.Activated:Connect(function()
			bench.token += 1
			step(T("Cancelando…"), 1)
		end)

		Ext.refreshGameCard = function()
			gameLabel.Text = Ext.gameName ~= "" and Ext.gameName or T("Este jogo")
			paint()
		end
		paint()
	end

	Section(body, 2, "ESCOLHA UM NÍVEL", A)

	local grid = make("Frame", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		make("UIGridLayout", {
			CellSize = UDim2.new(0.5, -5, 0, 76),
			CellPadding = UDim2.fromOffset(10, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local cards = {}
	for i, p in ipairs(G.PRESETS) do
		local card = make("Frame", {
			LayoutOrder = i,
			ClipsDescendants = true,
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
			Parent = grid,
		}, { corner(15) })
		local st = stroke(C.Stroke, 1, 0.05); st.Parent = card
		make("UIGradient", {
			Rotation = 0,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.Surface2:Lerp(p.accent, 0.045)),
				ColorSequenceKeypoint.new(1, C.Surface),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.08),
				NumberSequenceKeypoint.new(1, 0.02),
			}),
			Parent = card,
		})
		local cs = make("UIScale", { Parent = card })
		local click = make("TextButton", {
			Text = "", AutoButtonColor = false,
			BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
			ZIndex = 2, Parent = card,
		})
		local iconSize = Env.touch and 36 or 46
		local iconPos = Env.touch and 8 or 11
		local iconTile = make("Frame", {
			Position = UDim2.fromOffset(iconPos, 10), Size = UDim2.fromOffset(iconSize, iconSize),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = card,
		})
		local iconImg = Ext.icon(iconTile, p.icon, iconSize, Color3.new(1, 1, 1))
		local textLeft = iconPos + iconSize + (Env.touch and 7 or 10)
		if iconImg then
			iconImg.ZIndex = 4
		else
			-- Sem assets locais, escondemos a área do ícone em vez de desenhar um símbolo improvisado.
			iconTile.Visible = false
			textLeft = 12
		end
		local title = text({ Text = p.name, Font = F.Heavy, TextSize = Env.touch and 12 or 15,
			Position = UDim2.fromOffset(textLeft, 13), Size = UDim2.new(1, -(textLeft + (Env.touch and 66 or 76)), 0, 19),
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = card })
		local desc = text({ Text = p.desc, TextSize = Env.touch and 9 or 10.5, TextColor3 = C.Sub,
			Position = UDim2.fromOffset(textLeft, 37), Size = UDim2.new(1, -(textLeft + 12), 0, 15),
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = card })
		local badge = make("Frame", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 9),
			Size = UDim2.fromOffset(Env.touch and 50 or 60, Env.touch and 18 or 20),
			BackgroundColor3 = C.Surface:Lerp(C.Salmon, 0.18),
			BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = card,
		}, { corner("full"), stroke(C.Salmon, 1, 0.52) })
		text({ Text = "✓ ATIVO", Font = F.Bold, TextSize = Env.touch and 8 or 9,
			TextColor3 = C.Salmon, TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center, Size = UDim2.fromScale(1, 1),
			ZIndex = 6, Parent = badge })

		click.MouseEnter:Connect(function() tween(cs, 0.18, { Scale = 1.018 }) end)
		click.MouseLeave:Connect(function() tween(cs, 0.22, { Scale = 1 }) end)
		click.Activated:Connect(function()
			if State.preset == p then
				applyPreset(nil)
				toast("Preset desfeito · visual original de volta", C.Sub)
			else
				applyPreset(p)
				burst(card, UDim2.new(0.5, 0, 0.5, 0), 8, 70)
				toast(T("Preset") .. " " .. p.name .. " " .. T("aplicado"), p.accent)
			end
		end)
		cards[i] = { preset = p, card = card, stroke = st, click = click, badge = badge, wasOn = false }
	end

	-- Resumo rápido abaixo dos quatro presets: somente leitura e acesso às páginas dedicadas.
	-- Os comandos em massa permanecem exclusivamente na página Ajustes.
	local quickSummary = make("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, Env.touch and 152 or 72),
		BackgroundTransparency = 1,
		Parent = body,
	}, { list(Env.touch and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })

	local activeSummary = make("Frame", {
		LayoutOrder = 1,
		Size = Env.touch and UDim2.new(1, 0, 0, 72) or UDim2.new(0.58, -4, 1, 0),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = quickSummary,
	}, { corner(15), stroke(C.Stroke, 1, 0.05) })
	local activeIconTile = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(40, 40), BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0, Parent = activeSummary,
	}, { corner(12), stroke(C.Stroke, 1, 0.12) })
	local activeIcon = Ext.icon(activeIconTile, "pulse", 25, STATUS_COLORS.Good)
	if not activeIcon then
		local _, fg = Ext.drawIcon(activeIconTile, "pulse", 25)
		for _, part in ipairs(fg) do part.BackgroundColor3 = STATUS_COLORS.Good end
	end
	text({ Text = "OTIMIZAÇÕES ATIVAS", Font = F.Bold, TextSize = 9.5, TextColor3 = C.Dim,
		Position = UDim2.fromOffset(62, 13), Size = UDim2.new(1, -184, 0, 13), Parent = activeSummary })
	local activeSummaryValue = text({ Text = "0 de " .. countAvailable(OPTIONS), Font = F.Heavy, TextSize = 18, TextColor3 = C.Text,
		Position = UDim2.fromOffset(62, 29), Size = UDim2.new(1, -184, 0, 23), Parent = activeSummary })
	local activeSummaryMeta = text({ Text = "", Font = F.Reg, TextSize = 8.5, TextColor3 = C.Dim,
		Position = UDim2.fromOffset(62, 52), Size = UDim2.new(1, -184, 0, 12), TextTruncate = Enum.TextTruncate.AtEnd, Parent = activeSummary })
	local viewTweaks = Button(activeSummary, {
		text = "Ver ajustes", style = "ghost", accent = A,
		size = UDim2.fromOffset(Env.touch and 84 or 100, 30),
		anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -10, 0.5, 0),
		textSize = Env.touch and 10 or 11,
	})
	viewTweaks.Activated:Connect(function() selectTab(G.TI.tweaks, false) end)

	local networkSummary = make("Frame", {
		LayoutOrder = 2,
		Size = Env.touch and UDim2.new(1, 0, 0, 72) or UDim2.new(0.42, -4, 1, 0),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = quickSummary,
	}, { corner(15), stroke(C.Stroke, 1, 0.05) })
	local networkIconTile = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(40, 40), BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0, Parent = networkSummary,
	}, { corner(12), stroke(C.Stroke, 1, 0.12) })
	local networkIcon = Ext.icon(networkIconTile, "wifi", 25, STATUS_COLORS.Good)
	if not networkIcon then
		local _, fg = Ext.drawIcon(networkIconTile, "wifi", 25)
		for _, part in ipairs(fg) do part.BackgroundColor3 = STATUS_COLORS.Good end
	end
	text({ Text = "REDE", Font = F.Bold, TextSize = 9.5, TextColor3 = C.Dim,
		Position = UDim2.fromOffset(62, 13), Size = UDim2.new(1, -184, 0, 13), Parent = networkSummary })
	local networkSummaryValue = text({ Text = "—", Font = F.Heavy, TextSize = 17, TextColor3 = C.Text,
		Position = UDim2.fromOffset(62, 31), Size = UDim2.new(1, -184, 0, 24), Parent = networkSummary })
	local viewNetwork = Button(networkSummary, {
		text = "Ver ajustes de rede", style = "ghost", accent = C.Peach,
		size = UDim2.fromOffset(Env.touch and 108 or 126, 30),
		anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -9, 0.5, 0),
		textSize = Env.touch and 8.5 or 9.5,
	})
	viewNetwork.Activated:Connect(function() selectTab(G.TI.network, false) end)

	local function refreshQuickSummary()
		local activeCount = countAvailableActive(OPTIONS)
		local availableCount = countAvailable(OPTIONS)
		local unavailableCount = #OPTIONS - availableCount
		activeSummaryValue.Text = tostring(activeCount) .. " de " .. tostring(availableCount)
		activeSummaryMeta.Text = unavailableCount > 0 and (tostring(unavailableCount) .. " sem suporte") or (tostring(#OPTIONS) .. " ajustes compatíveis")
		local ping = getPing()
		if ping then
			networkSummaryValue.Text = tostring(math.floor(ping + 0.5)) .. " ms"
			networkSummaryValue.TextColor3 = ping <= 80 and STATUS_COLORS.Good or (ping <= 150 and STATUS_COLORS.Mid or STATUS_COLORS.Bad)
		else
			networkSummaryValue.Text = "—"
			networkSummaryValue.TextColor3 = C.Sub
		end
	end
	table.insert(G.Refreshers, refreshQuickSummary)
	G.TabTick[G.TI.presets] = function()
		refreshMetricLabels()
		refreshQuickSummary()
	end
	refreshQuickSummary()

	table.insert(G.Refreshers, function()
		for _, c in ipairs(cards) do
			c.card.Visible = not Prefs.hiddenPresets[c.preset.id]
			local on = State.preset == c.preset
			if on ~= c.wasOn then
				c.wasOn = on
				tween(c.card, 0.24, { BackgroundColor3 = on and C.Surface:Lerp(C.Salmon, 0.095) or C.Surface })
				tween(c.stroke, 0.24, { Color = on and C.Salmon or C.Stroke, Thickness = on and 1.6 or 1, Transparency = on and 0.04 or 0.05 })
				c.badge.Visible = on
			end
		end
	end)

end)

--------------------------------------------------------------------------
-- ABA 2 · AJUSTES
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.tweaks], G.Bodies[G.TI.tweaks]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- resumo
	local summary = make("Frame", {
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, 0, 0, 108),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = body,
	}, { corner(16), stroke(C.Stroke, 1, 0) })
	text({ Text = "OTIMIZAÇÕES ATIVAS", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(200, 14), Parent = summary })
	local count = text({ Text = "0 " .. T("de") .. " " .. countAvailable(OPTIONS), Font = F.Heavy, TextSize = 25, Position = UDim2.fromOffset(18, 28), Size = UDim2.new(1, -180, 0, 30), Parent = summary })
	local availabilityNote = text({ Text = "", Font = F.Reg, TextSize = 9.5, TextColor3 = C.Dim,
		Position = UDim2.fromOffset(18, 64), Size = UDim2.new(1, -184, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = summary })
	local pbar = make("Frame", {
		Position = UDim2.fromOffset(18, 88),
		Size = UDim2.new(1, -184, 0, 5),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = summary,
	}, { corner("full") })
	local pfill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = A, BorderSizePixel = 0, Parent = pbar }, { corner("full") })
	local allOn = Button(summary, {
		text = "Ligar disponíveis",
		style = "filled",
		accent = A,
		size = UDim2.fromOffset(130, 30),
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -16, 0, 14),
	})
	local allOff = Button(summary, {
		text = "Restaurar",
		style = "tinted",
		accent = A,
		size = UDim2.fromOffset(130, 30),
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -16, 1, -14),
	})

	-- legenda
	local legend = make("Frame", {
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Parent = body,
	}, { pad(6, 0, 0, 0), list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
	local function legendItem(o, color, label)
		make("Frame", { LayoutOrder = o, Size = UDim2.fromOffset(8, 8), BackgroundColor3 = color, BorderSizePixel = 0, Parent = legend }, { corner("full") })
		text({ LayoutOrder = o + 1, Text = label, TextSize = 11, TextColor3 = C.Sub, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Parent = legend })
	end
	legendItem(1, A, "Ligado = otimização aplicada")
	make("Frame", { LayoutOrder = 3, Size = UDim2.fromOffset(8, 1), BackgroundTransparency = 1, Parent = legend })
	legendItem(4, C.Off, "Desligado = visual original do jogo")

	-- busca + filtro
	local controls = make("Frame", {
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Parent = body,
	})
	local searchStroke = stroke(C.Stroke, 1, 0)
	local search = make("TextBox", {
		Text = "",
		PlaceholderText = "Buscar ajuste…",
		PlaceholderColor3 = C.Dim,
		Font = F.Semi,
		TextSize = 13,
		TextColor3 = C.Text,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -228, 1, 0),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = controls,
	}, { corner(10), searchStroke, pad(14, 0, 10, 0) })
	search.Focused:Connect(function()
		tween(searchStroke, 0.2, { Color = A })
	end)
	search.FocusLost:Connect(function()
		tween(searchStroke, 0.2, { Color = C.Stroke })
	end)

	local rows, headers = {}, {}
	local filterMode = 1
	local emptyLabel

	local function filter()
		local q = string.lower(search.Text)
		local seen = {}
		local anyShown = false
		for _, r in ipairs(rows) do
			local show = (q == "" or string.find(r.search, q, 1, true) ~= nil)
			local opt = G.ById[r.id]
			local unavailable = opt and opt.locked == true
			if filterMode == 2 then
				show = show and Active[r.id] == true and not unavailable
			elseif filterMode == 3 then
				show = show and not Active[r.id] and not unavailable
			end
			r.frame.Visible = show
			if show then
				seen[r.cat] = true
				anyShown = true
			end
		end
		for cat, h in pairs(headers) do
			h.Visible = seen[cat] == true
		end
		emptyLabel.Visible = not anyShown
	end

	Segmented(controls, {
		items = { "Todas", "Ligadas", "Desligadas" },
		accent = A,
		size = UDim2.fromOffset(216, 36),
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, 0, 0, 0),
		onChange = function(i)
			filterMode = i
			filter()
		end,
	})
	search:GetPropertyChangedSignal("Text"):Connect(filter)

	local lastCat
	for _, opt in ipairs(OPTIONS) do
		if opt.cat ~= lastCat then
			lastCat = opt.cat
			headers[opt.cat] = Section(body, nextOrder(), opt.cat, A)
		end
		local r = optionRow(body, nextOrder(), opt, A, function(v)
			State.preset = nil
			setOptions({ [opt.id] = v })
			if filterMode ~= 1 then
				task.delay(0.4, filter)
			end
		end)
		table.insert(rows, {
			frame = r.frame,
			id = opt.id,
			cat = opt.cat,
			search = string.lower(T(opt.title) .. " " .. T(opt.desc) .. " " .. opt.title),
		})
	end
	local unavailableNote = text({
		LayoutOrder = nextOrder(),
		Text = "", TextSize = 10.5, TextColor3 = C.Dim, TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 28), Parent = body,
	})

	-- limpar memória (fica fora do filtro de busca)
	do
		local memHeader = Section(body, nextOrder(), "MEMÓRIA", A)
		local memRow = Row(body, nextOrder(), {
			title = "Limpar memória",
			desc = "Libera o cache do script e o que o executor permitir",
			accent = A,
			rightWidth = 130,
			pressable = false,
		})
		headers.__mem = memHeader
		rows[#rows + 1] = { frame = memRow.frame, id = "__mem", cat = "__mem", search = string.lower(T("Limpar memória") .. " memoria ram cache") }
		local busy = false
		Button(memRow.frame, {
			text = "Limpar",
			style = "tinted",
			accent = A,
			size = UDim2.fromOffset(100, 34),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -16, 0.5, 0),
		}).Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			task.spawn(function()
				local function mem()
					local ok, v = pcall(function()
						return Stats:GetTotalMemoryUsageMb()
					end)
					return ok and v or 0
				end
				local before = mem()
				-- referências a objetos que já sumiram
				for _, store in pairs(G.Saved) do
					for inst in pairs(store) do
						if not inst.Parent then
							store[inst] = nil
						end
					end
				end
				for snd, rec in pairs(Audio.recs) do
					if not snd.Parent then
						if rec.conn then
							rec.conn:Disconnect()
						end
						Audio.recs[snd] = nil
					end
				end
				pcall(function()
					collectgarbage("collect") -- só funciona em executores que liberam isso
				end)
				task.wait(1.5)
				local after = mem()
				busy = false
				toast(T("Memória") .. ": " .. fmtNum(before) .. " MB → " .. fmtNum(after) .. " MB", A)
			end)
		end)
	end

	emptyLabel = text({
		LayoutOrder = nextOrder(),
		Text = "Nenhum ajuste encontrado",
		TextSize = 13,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 60),
		Visible = false,
		Parent = body,
	})

	local function setAll(v)
		local map = {}
		for _, opt in ipairs(OPTIONS) do
			map[opt.id] = v
		end
		State.preset = nil
		setOptions(map)
		if filterMode ~= 1 then
			filter()
		end
	end
	allOn.Activated:Connect(function()
		setAll(true)
		toast(T("Todas as opções disponíveis foram ligadas"), A)
	end)
	allOff.Activated:Connect(function()
		setAll(false)
		toast(T("Todas as opções disponíveis foram desligadas"), C.Sub)
	end)

	local lastN, lastAvailable = -1, -1
	table.insert(G.Refreshers, function()
		local n = countAvailableActive(OPTIONS)
		local available = countAvailable(OPTIONS)
		local unavailable = #OPTIONS - available
		if n ~= lastN or available ~= lastAvailable then
			lastN, lastAvailable = n, available
			count.Text = n .. " " .. T("de") .. " " .. available
			availabilityNote.Text = tostring(#OPTIONS) .. " cadastrados · " .. tostring(available) .. " disponíveis · " .. tostring(unavailable) .. " sem suporte"
			unavailableNote.Text = unavailable > 0 and (tostring(unavailable) .. " ajustes sem suporte neste executor/versão do Roblox; aparecem desabilitados para consulta.") or "Todos os ajustes são compatíveis neste ambiente."
			tween(pfill, 0.45, { Size = UDim2.fromScale(available > 0 and n / available or 0, 1) })
		end
	end)
end)

--------------------------------------------------------------------------
-- ABA 3 · FARM
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.farm], G.Bodies[G.TI.farm]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local hero = make("Frame", {
		LayoutOrder = nextOrder(),
		Size = UDim2.new(1, 0, 0, 136),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = body,
	}, { corner(16) })
	local heroStroke = stroke(C.Stroke, 1, 0)
	heroStroke.Parent = hero
	local pulse = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(22, 24),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = A,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = hero,
	}, { corner("full") })
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(22, 24),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = C.Off,
		BorderSizePixel = 0,
		Parent = hero,
	}, { corner("full") })
	local stateL = text({ Text = "Farm desligado", Font = F.Bold, TextSize = 13, TextColor3 = C.Sub, Position = UDim2.fromOffset(34, 16), Size = UDim2.new(1, -200, 0, 16), Parent = hero })
	local timer = text({ Text = "00:00:00", Font = F.Heavy, TextSize = 36, TextColor3 = C.Dim, Position = UDim2.fromOffset(17, 36), Size = UDim2.new(1, -200, 0, 40), Parent = hero })
	local caption = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 82), Size = UDim2.new(1, -200, 0, 16), Parent = hero })
	text({
		Text = T("Início rápido liga: Anti-AFK, Reconectar, Parar 3D, Silenciar") .. (Env.setfpscap and (" " .. T("e 15 FPS")) or ""),
		TextSize = 11,
		TextColor3 = C.Dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(18, 102),
		Size = UDim2.new(1, -200, 0, 28),
		Parent = hero,
	})
	local quick = Button(hero, {
		text = "Início rápido",
		style = "filled",
		accent = A,
		size = UDim2.fromOffset(150, 36),
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -16, 0, 18),
	})
	local stopAll = Button(hero, {
		text = "Desligar tudo",
		style = "tinted",
		accent = A,
		size = UDim2.fromOffset(150, 36),
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -16, 1, -18),
	})

	local function farmStopAll(msg)
		local map = {}
		for _, opt in ipairs(G.FarmList) do
			map[opt.id] = false
		end
		setOptions(map)
		toast(msg or "Modo farm desligado", C.Sub)
	end
	Hooks.farmStopAll = farmStopAll
	stopAll.Activated:Connect(function()
		farmStopAll()
	end)
	quick.Activated:Connect(function()
		local map = { antiafk = true, reconnect = true, render3d = true, mute = true }
		if Env.setfpscap then
			setChoice(G.ById.fpscap, 15)
			map.fpscap = true
		end
		setOptions(map)
		burst(hero, UDim2.new(1, -90, 0, 36), 8, 60)
		toast("Modo farm iniciado", A)
	end)

	local lastCat
	for _, opt in ipairs(G.FarmList) do
		if opt.locked then
			Ext.hidden["G.FarmList"] = (Ext.hidden["G.FarmList"] or 0) + 1
		else
			if opt.cat ~= lastCat then
				lastCat = opt.cat
				Section(body, nextOrder(), opt.cat, A)
			end
			optionRow(body, nextOrder(), opt, A, function(v)
				setOptions({ [opt.id] = v })
			end)
		end
	end

	local pulseTween
	local wasOn
	G.TabTick[G.TI.farm] = function()
		local on = G.FarmSince ~= nil
		timer.Text = formatDuration(on and (os.clock() - G.FarmSince) or 0)
		local n = countActive(G.FarmList)
		caption.Text = n .. " " .. T("de") .. " " .. #G.FarmList .. " " .. T(n == 1 and "recurso ligado" or "recursos ligados")
		if on ~= wasOn then
			wasOn = on
			stateL.Text = T(on and "Farm ativo" or "Farm desligado")
			tween(stateL, 0.3, { TextColor3 = on and A or C.Sub })
			tween(timer, 0.3, { TextColor3 = on and C.Text or C.Dim })
			tween(dot, 0.3, { BackgroundColor3 = on and A or C.Off })
			tween(heroStroke, 0.3, { Color = on and C.Stroke:Lerp(A, 0.5) or C.Stroke })
			tween(hero, 0.3, { BackgroundColor3 = on and C.Surface:Lerp(A, 0.06) or C.Surface })
			if on and not Prefs.reduceMotion then
				pulse.Size = UDim2.fromOffset(8, 8)
				pulse.BackgroundTransparency = 0.3
				pulseTween = TweenService:Create(pulse, TweenInfo.new(1.4, EASE.Quad, DIR.Out, -1), {
					Size = UDim2.fromOffset(24, 24),
					BackgroundTransparency = 1,
				})
				pulseTween:Play()
			elseif pulseTween then
				pulseTween:Cancel()
				pulseTween = nil
				pulse.BackgroundTransparency = 1
			end
		end
	end
	table.insert(G.Refreshers, G.TabTick[G.TI.farm])
end)

--------------------------------------------------------------------------
-- HUD (painel flutuante)
--------------------------------------------------------------------------
G.OVERLAYS = {
	{ id = "fps", label = "FPS", title = "FPS", desc = "Quadros por segundo", default = true },
	{ id = "ping", label = "PING", title = "Ping", desc = "Latência até o servidor", default = true },
	{ id = "server", label = "SERVIDOR", title = "Distância do servidor", desc = "Estimativa pela latência (o Roblox não informa a região)", default = false },
	{ id = "stability", label = "ESTABILIDADE", title = "Lag do servidor", desc = "Mostra se a conexão com o servidor está oscilando", default = false },
	{ id = "ram", label = "RAM", title = "Memória", desc = "Memória usada pelo Roblox", default = false },
	{ id = "frametime", label = "QUADRO", title = "Tempo de quadro", desc = "Milissegundos por quadro", default = false },
	{ id = "cpu", label = "CPU", title = "CPU", desc = "Tempo de processamento da CPU por quadro (ms), não percentual de uso", default = false },
	{ id = "gpu", label = "GPU", title = "GPU", desc = "Tempo de processamento da GPU por quadro (ms), não percentual de uso", default = false },
	{ id = "players", label = "JOGADORES", title = "Jogadores", desc = "Pessoas no servidor", default = false },
	{ id = "preset", label = "PRESET", title = "Preset ativo", desc = "Qual preset está aplicado", default = false },
	{ id = "clock", label = "HORA", title = "Horário", desc = "Hora local", default = false },
	{ id = "farm", label = "FARM", title = "Tempo de farm", desc = "Há quanto tempo o modo farm está ligado", default = false },
}
G.OverlayOn = {}
for _, o in ipairs(G.OVERLAYS) do
	G.OverlayOn[o.id] = o.default
end
G.HUD_SIZES = { 0.85, 1, 1.2 }
G.HUD_HOME = UDim2.fromOffset(16, G.TopInset + 12)

local Hud = make("Frame", {
	Name = "Hud",
	Position = G.HUD_HOME,
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = C.Bg,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 2,
	Parent = Gui,
}, { corner(14), stroke(C.White, 1, 0.9), pad(14, 9, 14, 9) })
G.HudLayout = list(Enum.FillDirection.Vertical, 3)
G.HudLayout.Parent = Hud
G.HudScale = make("UIScale", { Parent = Hud })
makeDraggable(Hud, Hud, function(moved)
	if moved then
		clampInside(Hud)
		if scheduleSave then
			scheduleSave()
		end
	end
end)

G.HudLabels = {}
for i, o in ipairs(G.OVERLAYS) do
	G.HudLabels[o.id] = text({
		LayoutOrder = i,
		Text = "",
		RichText = true,
		Font = F.Bold,
		TextSize = 14,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = G.OverlayOn[o.id],
		Parent = Hud,
	})
end

local function applyHudPrefs()
	local any = false
	for id, lbl in pairs(G.HudLabels) do
		lbl.Visible = G.OverlayOn[id]
		any = any or G.OverlayOn[id]
	end
	Hud.Visible = Prefs.hudVisible and any
	G.HudLayout.FillDirection = Prefs.hudLayout == 2 and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
	G.HudLayout.Padding = UDim.new(0, Prefs.hudLayout == 2 and 16 or 3)
	tween(G.HudScale, 0.25, { Scale = G.HUD_SIZES[Prefs.hudSize] or 1 })
end

-- G.Country fica em G
task.spawn(function()
	local ok, c = pcall(function()
		return LocalizationService:GetCountryRegionForPlayerAsync(LocalPlayer)
	end)
	if ok then
		G.Country = c
	end
end)

local function serverEstimate(ping)
	if not ping then
		return T("medindo…"), C.Dim
	end
	if G.Country == "BR" then
		if ping <= 80 then
			return T("perto · provável BR"), C.Good
		end
		if ping <= 140 then
			return T("meio longe · talvez fora do BR"), STATUS_COLORS.Mid
		end
		return T("longe · provável fora do BR"), C.Warn
	end
	if ping <= 80 then
		return T("perto de você"), C.Good
	end
	if ping <= 140 then
		return T("distância média"), STATUS_COLORS.Mid
	end
	return T("longe de você"), C.Warn
end

-- estabilidade: variação do ping entre as últimas medições
function Ext.stability()
	local p = Ext.pings
	if #p < 4 then
		return T("medindo…"), C.Dim, 0
	end
	local mean, diff = 0, 0
	for i, v in ipairs(p) do
		mean += v
		if i > 1 then
			diff += math.abs(v - p[i - 1])
		end
	end
	mean /= #p
	local jitter = diff / (#p - 1)
	if mean > 250 or jitter > 35 then
		return T("Com lag"), C.Warn, jitter
	end
	if jitter > 12 then
		return T("Oscilando"), STATUS_COLORS.Mid, jitter
	end
	return T("Estável"), C.Good, jitter
end

G.DIM_HEX = C.Dim:ToHex()
local function hudLine(label, value, color)
	return string.format('<font color="#%s" size="11">%s</font>  <font color="#%s">%s</font>', G.DIM_HEX, label, (color or C.Text):ToHex(), value)
end

local function updateHud()
	local texts = {}
	local fps = math.floor(G.fpsValue + 0.5)
	texts.fps = hudLine("FPS", tostring(fps), fpsColor(fps))
	local ping = (G.OverlayOn.ping or G.OverlayOn.server) and getPing() or nil
	if G.OverlayOn.ping then
		texts.ping = hudLine("PING", ping and (math.floor(ping + 0.5) .. " ms") or "—",
			ping and (ping <= 80 and STATUS_COLORS.Good or (ping <= 150 and STATUS_COLORS.Mid or STATUS_COLORS.Bad)) or C.Dim)
	end
	if G.OverlayOn.server then
		local st, sc = serverEstimate(ping)
		texts.server = hudLine(T("SERVIDOR"), st, sc)
	end
	if G.OverlayOn.stability then
		local st, sc = Ext.stability()
		texts.stability = hudLine(T("ESTABILIDADE"), st, sc)
	end
	if G.OverlayOn.ram then
		local okm, mem = pcall(function()
			return Stats:GetTotalMemoryUsageMb()
		end)
		texts.ram = hudLine("RAM", okm and (fmtNum(mem) .. " MB") or "—")
	end
	texts.frametime = hudLine(T("QUADRO"), string.format("%.1f ms", G.frameMs))
	if G.OverlayOn.cpu then
		local okCpu, cpuMs = pcall(function() return Stats.RenderCPUFrameTime * 1000 end)
		texts.cpu = hudLine("CPU", okCpu and type(cpuMs) == "number" and cpuMs == cpuMs and cpuMs >= 0 and cpuMs < math.huge and string.format("%.1f ms", cpuMs) or "—")
	end
	if G.OverlayOn.gpu then
		local okGpu, gpuMs = pcall(function() return Stats.RenderGPUFrameTime * 1000 end)
		texts.gpu = hudLine("GPU", okGpu and type(gpuMs) == "number" and gpuMs == gpuMs and gpuMs >= 0 and gpuMs < math.huge and string.format("%.1f ms", gpuMs) or "—")
	end
	texts.players = hudLine(T("JOGADORES"), #Players:GetPlayers() .. "/" .. Players.MaxPlayers)
	texts.preset = hudLine("PRESET", State.preset and State.preset.name or T("nenhum"), State.preset and State.preset.accent or C.Dim)
	if G.OverlayOn.clock then
		local okc, clock = pcall(function()
			return DateTime.now():FormatLocalTime("HH:mm", "pt-br")
		end)
		texts.clock = hudLine(T("HORA"), okc and clock or "—")
	end
	texts.farm = hudLine("FARM", G.FarmSince and formatDuration(os.clock() - G.FarmSince) or T("desligado"), G.FarmSince and C.Peach or C.Dim)
	for id, lbl in pairs(G.HudLabels) do
		if lbl.Visible and texts[id] and lbl.Text ~= texts[id] then
			lbl.Text = texts[id]
		end
	end
end

--------------------------------------------------------------------------
-- ABA 4 · HUD
--------------------------------------------------------------------------
G.OverlayRows = {}
G.HudControls = {}
Ext.run(function()
	local tab, body = TABS[G.TI.hud], G.Bodies[G.TI.hud]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	Section(body, nextOrder(), "PAINEL", A)
	G.HudControls.visible = SwitchRow(body, nextOrder(), {
		title = "Mostrar painel",
		desc = "Liga ou esconde o painel inteiro",
		accent = A,
		initial = Prefs.hudVisible,
		onToggle = function(v)
			Prefs.hudVisible = v
			applyHudPrefs()
			updateHud()
			scheduleSave()
		end,
	})
	local layoutRow = Row(body, nextOrder(), { title = "Formato", desc = "Em lista ou numa linha só", accent = A, rightWidth = 190, pressable = false })
	G.HudControls.layout = Segmented(layoutRow.frame, {
		items = { "Lista", "Linha" },
		index = Prefs.hudLayout,
		accent = A,
		size = UDim2.fromOffset(160, 32),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
		onChange = function(i)
			Prefs.hudLayout = i
			applyHudPrefs()
			scheduleSave()
		end,
	})
	local sizeRow = Row(body, nextOrder(), { title = "Tamanho", desc = "Tamanho do texto no painel", accent = A, rightWidth = 150, pressable = false })
	G.HudControls.size = Stepper(sizeRow.frame, {
		choices = { 1, 2, 3 },
		index = Prefs.hudSize,
		fmt = function(v)
			return ({ "Pequeno", "Médio", "Grande" })[v]
		end,
		onChange = function(v)
			Prefs.hudSize = v
			applyHudPrefs()
			scheduleSave()
		end,
	}, A, 16)
	local posRow = Row(body, nextOrder(), { title = "Posição", desc = "Arraste o painel na tela para mover", accent = A, rightWidth = 130, pressable = false })
	Button(posRow.frame, {
		text = "Redefinir",
		style = "ghost",
		size = UDim2.fromOffset(104, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	}).Activated:Connect(function()
		tween(Hud, 0.45, { Position = G.HUD_HOME })
		scheduleSave()
	end)

	Section(body, nextOrder(), "INFORMAÇÕES", A)
	local master
	local function syncMaster()
		local all = true
		for _, o in ipairs(G.OVERLAYS) do
			all = all and G.OverlayOn[o.id]
		end
		master.Set(all)
	end
	master = SwitchRow(body, nextOrder(), {
		title = "Selecionar tudo",
		desc = "Liga ou desliga todas as informações de uma vez",
		accent = A,
		onToggle = function(v)
			for _, o in ipairs(G.OVERLAYS) do
				G.OverlayOn[o.id] = v
				G.OverlayRows[o.id].Set(v)
			end
			applyHudPrefs()
			updateHud()
			scheduleSave()
		end,
	})
	for _, o in ipairs(G.OVERLAYS) do
		G.OverlayRows[o.id] = SwitchRow(body, nextOrder(), {
			title = o.title,
			desc = o.desc,
			accent = A,
			initial = G.OverlayOn[o.id],
			onToggle = function(v)
				G.OverlayOn[o.id] = v
				syncMaster()
				applyHudPrefs()
				updateHud()
				scheduleSave()
			end,
		})
	end
	syncMaster()
	G.HudControls.syncMaster = syncMaster
end)

--------------------------------------------------------------------------
-- COMPONENTES EXTRAS (cartões das abas novas)
--------------------------------------------------------------------------
function Ext.card(parent, order, h, auto)
	local f = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, h or 0),
		AutomaticSize = auto and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner(18), stroke(C.Stroke, 1, 0.08) })
	local st = f:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = 0.08 end
	make("UIScale", { Parent = f })
	return f, st
end

-- valor do controle deslizante: limita, encaixa no passo e evita erro de ponto flutuante
function Ext.snapValue(v, min, max, step, decimals)
	v = math.clamp(v, min, max)
	v = min + math.floor((v - min) / step + 0.5) * step
	return math.clamp(tonumber(string.format("%." .. decimals .. "f", v)), min, max)
end

-- arrasto relativo: dx em pixels vira variação do valor; fine reduz a sensibilidade para ajuste milimétrico
function Ext.dragValue(anchorValue, dx, trackWidth, min, max, fine)
	local factor = fine and 0.12 or 1
	return math.clamp(anchorValue + dx / math.max(1, trackWidth) * (max - min) * factor, min, max)
end

-- controle deslizante preciso: arrastar (puxe para longe da barra para ajuste fino),
-- botões - e + com repetição acelerada e campo numérico para digitar o valor exato
function Ext.slider(parent, cfg, accent)
	local min, max, step = cfg.min, cfg.max, cfg.step or 1
	local decimals = cfg.decimals or (step < 1 and 1 or 0)
	local api = { value = Ext.snapValue(cfg.value or min, min, max, step, decimals) }
	local holder = make("Frame", { Size = UDim2.new(1, 0, 0, Env.touch and 72 or 60), BackgroundTransparency = 1, Parent = parent })
	text({ Text = cfg.label, Font = F.Bold, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, -84, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder })
	local box = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = Env.touch and UDim2.fromOffset(82, 28) or UDim2.fromOffset(72, 24),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = F.Bold,
		TextSize = 12,
		TextColor3 = accent,
		Text = "",
		Parent = holder,
	}, { corner(8) })
	local function stepButton(glyph, anchorX)
		return make("TextButton", {
			Text = glyph,
			Font = F.Bold,
			TextSize = 20,
			TextColor3 = accent,
			AutoButtonColor = false,
			BackgroundColor3 = C.Surface2,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(anchorX, 0),
			Position = UDim2.new(anchorX, 0, 0, Env.touch and 36 or 30),
			Size = Env.touch and UDim2.fromOffset(34, 34) or UDim2.fromOffset(30, 30),
			Parent = holder,
		}, { corner(10) })
	end
	local minus, plus = stepButton("-", 0), stepButton("+", 1)
	local hit = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(Env.touch and 42 or 38, Env.touch and 36 or 30), Size = UDim2.new(1, -(Env.touch and 84 or 76), 0, Env.touch and 34 or 30), Parent = holder })
	local rail = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(1, -20, 0, 8), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = hit }, { corner("full") })
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Dim, BorderSizePixel = 0, Parent = rail }, { corner("full") })
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = Env.touch and UDim2.fromOffset(24, 24) or UDim2.fromOffset(20, 20), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2, Parent = rail }, { corner("full") })
	make("UIStroke", { Color = C.Black, Transparency = 0.8, Thickness = 1, Parent = knob })

	local function paint()
		local f = (api.value - min) / (max - min)
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		if not box:IsFocused() then
			box.Text = string.format("%." .. decimals .. "f", api.value)
		end
		minus.TextColor3 = api.value > min and accent or C.Off
		plus.TextColor3 = api.value < max and accent or C.Off
	end
	function api.Set(v, silent)
		v = Ext.snapValue(v, min, max, step, decimals)
		if v == api.value then
			paint()
			return
		end
		api.value = v
		paint()
		if not silent and cfg.onChange then
			cfg.onChange(v)
		end
	end
	function api.SetActive(on)
		tween(fill, 0.25, { BackgroundColor3 = on and accent or C.Dim })
	end

	-- arrastar
	local drag
	hit.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		local width = math.max(1, rail.AbsoluteSize.X)
		local raw = min + math.clamp((input.Position.X - rail.AbsolutePosition.X) / width, 0, 1) * (max - min)
		api.Set(raw)
		drag = { input = input, x = input.Position.X, y = input.Position.Y, v = raw, raw = raw, fine = false }
		if cfg.scroller then
			cfg.scroller.ScrollingEnabled = false
		end
	end)
	-- repetição dos botões - e +: acelera se ficar pressionado
	local holdId = 0
	local function bindHold(btn, dir)
		btn.InputBegan:Connect(function(input)
			if not isPress(input) then
				return
			end
			holdId += 1
			local id = holdId
			api.Set(api.value + dir * step)
			task.spawn(function()
				task.wait(0.4)
				local t0 = os.clock()
				while holdId == id and not Destroyed do
					local held = os.clock() - t0
					api.Set(api.value + dir * step * (held > 2.5 and 10 or (held > 1.2 and 4 or 1)))
					task.wait(0.07)
				end
			end)
		end)
	end
	bindHold(minus, -1)
	bindHold(plus, 1)
	track(UserInputService.InputChanged:Connect(function(input)
		if not drag then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then
			return
		end
		if drag.input.UserInputType == Enum.UserInputType.Touch and input ~= drag.input then
			return
		end
		local fine = math.abs(input.Position.Y - drag.y) > 40
		if fine ~= drag.fine then
			drag.fine, drag.x, drag.v = fine, input.Position.X, drag.raw
			tween(knob, 0.15, { BackgroundColor3 = fine and accent or C.White })
		end
		drag.raw = Ext.dragValue(drag.v, input.Position.X - drag.x, rail.AbsoluteSize.X, min, max, fine)
		api.Set(drag.raw)
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if not isPress(input) then
			return
		end
		holdId += 1
		if drag and (drag.input.UserInputType ~= Enum.UserInputType.Touch or input == drag.input) then
			drag = nil
			tween(knob, 0.15, { BackgroundColor3 = C.White })
			if cfg.scroller then
				cfg.scroller.ScrollingEnabled = true
			end
		end
	end))

	-- campo numérico: digite o valor exato e confirme
	box.FocusLost:Connect(function()
		local n = tonumber((box.Text:gsub(",", ".")))
		if n then
			api.Set(n)
		end
		paint()
	end)
	api.frame = holder
	paint()
	return api
end

-- caixa com título, descrição, status e switch; com "slider" na config ganha o controle deslizante embaixo
function Ext.toggleCard(parent, order, cfg)
	local accent = cfg.accent
	local HEAD = Env.touch and 90 or 78
	local card, st = Ext.card(parent, order, cfg.slider and (Env.touch and 184 or 164) or HEAD)
	local scale = card:FindFirstChildOfClass("UIScale")
	local hit = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD), Parent = card })
	local mark = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0, HEAD / 2),
		Size = UDim2.fromOffset(3, HEAD - 32),
		BackgroundColor3 = accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner("full") })
	local hasIcon = cfg.icon ~= nil and Ext.iconIds[cfg.icon] ~= nil
	local tx = hasIcon and (Env.touch and 76 or 66) or 18
	if hasIcon then
		local iconTile = Env.touch and 44 or 38
		local tile = make("Frame", { Position = UDim2.fromOffset(16, Env.touch and 23 or 20), Size = UDim2.fromOffset(iconTile, iconTile), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = card }, { corner(12) })
		Ext.icon(tile, cfg.icon, Env.touch and 28 or 22, accent)
	end
	text({ Text = cfg.title, Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(tx, Env.touch and 14 or 14), Size = UDim2.new(1, -(tx + 88), 0, Env.touch and 22 or 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	text({ Text = cfg.desc or "", TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(tx, Env.touch and 39 or 34), Size = UDim2.new(1, -(tx + 88), 0, Env.touch and 18 or 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	local dot = make("Frame", { Position = UDim2.fromOffset(tx, Env.touch and 73 or 59), Size = UDim2.fromOffset(Env.touch and 7 or 6, Env.touch and 7 or 6), BackgroundColor3 = C.Dim, BorderSizePixel = 0, Parent = card }, { corner("full") })
	local sl = text({ Text = "Desligado", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(tx + 13, Env.touch and 66 or 54), Size = UDim2.new(1, -(tx + 100), 0, Env.touch and 18 or 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	local sw = Switch(card, accent, false)
	sw.frame.Position = UDim2.new(1, -16, 0, HEAD / 2)

	local api = { frame = card, accent = accent, switch = sw }
	local on = false
	local lastColor = C.Dim
	local function base()
		return on and C.Surface:Lerp(accent, 0.07) or C.Surface
	end
	function api.SetOn(v)
		on = v
		tween(card, 0.3, { BackgroundColor3 = base() })
		tween(st, 0.3, { Color = v and C.Stroke:Lerp(accent, 0.5) or C.Stroke })
		tween(mark, 0.3, { BackgroundTransparency = v and 0 or 1 })
		if api.slider then
			api.slider.SetActive(v)
		end
	end
	function api.SetStatus(t, color)
		if sl.Text ~= t then
			sl.Text = t
		end
		if lastColor ~= color then
			lastColor = color
			tween(sl, 0.25, { TextColor3 = color })
			tween(dot, 0.25, { BackgroundColor3 = color })
		end
	end
	function api.Set(v)
		if sw.value ~= v then
			sw.Set(v, true)
			api.SetOn(v)
		end
	end
	sw.onChange = function(v)
		api.SetOn(v)
		if cfg.onToggle then
			cfg.onToggle(v)
		end
	end
	hit.Activated:Connect(function()
		sw.Toggle()
	end)
	hit.MouseEnter:Connect(function()
		tween(card, 0.15, { BackgroundColor3 = base():Lerp(C.Surface2, 0.5) })
	end)
	hit.MouseLeave:Connect(function()
		tween(card, 0.2, { BackgroundColor3 = base() })
		tween(scale, 0.2, { Scale = 1 })
	end)
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			tween(scale, 0.12, { Scale = 0.985 }, EASE.Quad)
		end
	end)
	hit.InputEnded:Connect(function(i)
		if isPress(i) then
			tween(scale, 0.35, { Scale = 1 }, EASE.Back)
		end
	end)

	if cfg.slider then
		make("Frame", { Position = UDim2.fromOffset(16, HEAD), Size = UDim2.new(1, -32, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = card })
		cfg.slider.scroller = parent
		api.slider = Ext.slider(card, cfg.slider, accent)
		api.slider.frame.Position = UDim2.fromOffset(16, HEAD + 14)
		api.slider.frame.Size = UDim2.new(1, -32, 0, Env.touch and 72 or 60)
	end
	return api
end

function Ext.kicker(parent, txt, color, order)
	return text({
		LayoutOrder = order or 0,
		Text = txt,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = color or C.Dim,
		Size = UDim2.new(1, 0, 0, 14),
		Parent = parent,
	})
end

function Ext.chip(parent, order, txt, color)
	local p = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Surface:Lerp(color, 0.18),
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner("full"), pad(10, 0, 10, 0) })
	local l = text({
		Text = txt,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = color,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = p,
	})
	return p, l
end

function Ext.wrapList(parent, gap)
	local l = list(Enum.FillDirection.Horizontal, gap or 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	pcall(function()
		l.Wraps = true
	end)
	l.Parent = parent
	return l
end

-- nome do jogo (usado na Home, Server e no cartão de benchmark)
task.spawn(function()
	local ok, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" and type(info.Name) == "string" then
		Ext.gameName = info.Name
	end
	if Ext.refreshGameCard then
		Ext.refreshGameCard()
	end
end)

--------------------------------------------------------------------------
-- ABA · HOME: painel de controle, métricas e atalhos reais
Ext.run(function()
	local tab = TABS[G.TI.home]
	local body = G.Bodies[G.TI.home]
	local A = tab.accent
	local premium = false
	pcall(function() premium = LocalPlayer.MembershipType == Enum.MembershipType.Premium end)

	-- Duas colunas fixas também no toque: perfil, status e avisos permanecem visíveis ao lado das métricas.
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
	end
	body.ScrollBarThickness = 0
	body.ScrollingEnabled = false
	local dashboard = make("Frame", {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -36, 0, Env.touch and 484 or 540),
		BackgroundTransparency = 1,
		Parent = body,
	}, { list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top) })
	local left = make("Frame", {
		Size = UDim2.new(Env.touch and 0.62 or 0.66, -5, 1, 0),
		BackgroundTransparency = 1,
		Parent = dashboard,
	}, { list(Enum.FillDirection.Vertical, 10) })
	local right = make("Frame", {
		Size = UDim2.new(Env.touch and 0.38 or 0.34, -5, 1, 0),
		BackgroundTransparency = 1,
		Parent = dashboard,
	}, { list(Enum.FillDirection.Vertical, 10) })

	local function card(parent, order, height, color)
		local cardColor = color or C.Surface
		local children = { corner(17), stroke(C.Stroke, 1, 0.12) }
		if color == nil then
			children[#children + 1] = make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(cardColor:Lerp(C.Peach, 0.065), cardColor:Lerp(C.Bg, 0.12)),
				Transparency = NumberSequence.new(0.04, 0.28),
			})
		end
		local f = make("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, height),
			BackgroundColor3 = cardColor,
			BorderSizePixel = 0,
			Parent = parent,
		}, children)
		return f
	end
	local function smallLabel(parent, str, x, y, w, color)
		return text({ Text = str, Font = F.Bold, TextSize = 11, TextColor3 = color or C.Dim, Position = UDim2.fromOffset(x, y), Size = UDim2.new(0, w, 0, 16), Parent = parent })
	end
	local function statusLine(parent, y, label, initial, accent)
		local dot = make("Frame", { Position = UDim2.fromOffset(14, y + 4), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = accent or C.Good, BorderSizePixel = 0, Parent = parent }, { corner("full") })
		text({ Text = label, Font = F.Semi, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(29, y), Size = UDim2.new(1, -145, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
		local value = text({ Text = initial or "—", Font = F.Bold, TextSize = 12, TextColor3 = accent or C.Good, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -13, 0, y), Size = UDim2.fromOffset(88, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
		return value, dot
	end

	-- Boas-vindas: faixa principal no estilo do painel de referência, com mascote integrado.
	local welcome = card(left, 1, 128, C.Surface:Lerp(A, 0.10))
	make("UIGradient", { Rotation = 0, Color = ColorSequence.new(C.Surface:Lerp(A, 0.38), C.Surface:Lerp(C.Peach, 0.13)), Transparency = NumberSequence.new(0.025, 0.24), Parent = welcome })
	make("Frame", { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(4, 88), BackgroundColor3 = A, BorderSizePixel = 0, Parent = welcome }, { corner("full") })
	local mascotId = Ext.iconIds.mascot
	if mascotId then
		make("ImageLabel", {
			Name = "HomeMascot", AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(94, 112),
			BackgroundTransparency = 1, Image = mascotId, ScaleType = Enum.ScaleType.Fit,
			ZIndex = welcome.ZIndex + 2, Parent = welcome,
		})
	else
		-- Fallback vetorial para Studio e ambientes sem getcustomasset.
		local emblem = make("Frame", { Position = UDim2.fromOffset(18, 18), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = welcome }, { corner(22), stroke(C.Pink, 1.5, 0.15) })
		local markTile = brandTile(emblem, 56, 10, 31)
		markTile.AnchorPoint = Vector2.new(0.5, 0.5)
		markTile.Position = UDim2.fromScale(0.5, 0.5)
	end
	text({ Text = "BEM-VINDO AO", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(132, 18), Size = UDim2.new(1, -148, 0, 14), Parent = welcome })
	text({ Text = "Silly Optimizer!", Font = F.Heavy, TextSize = 21, Position = UDim2.fromOffset(132, 38), Size = UDim2.new(1, -148, 0, 30), TextTruncate = Enum.TextTruncate.AtEnd, Parent = welcome })
	text({ Text = "Otimize seu jogo, acompanhe o desempenho e ajuste tudo em poucos toques.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(134, 72), Size = UDim2.new(1, -150, 0, 40), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = welcome })

	-- Três métricas úteis. Ping médio e estabilidade reutilizam o histórico real já medido pelo script.
	local metrics = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 106), BackgroundTransparency = 1, Parent = left }, {
		make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 1, 0), CellPadding = UDim2.fromOffset(10, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	})
	local function metric(order, label, iconName, accent)
		local f = make("Frame", { LayoutOrder = order, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = metrics }, {
			corner(15), stroke(C.Stroke, 1, 0.12),
			make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Surface:Lerp(accent, 0.09), C.Surface:Lerp(C.Bg, 0.10)), Transparency = NumberSequence.new(0.04, 0.24) }),
		})
		local iconTile = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Surface2:Lerp(accent, 0.12), BorderSizePixel = 0, Parent = f }, { corner(8) })
		local icon = Ext.icon(iconTile, iconName, 15, accent)
		if not icon then
			local _, fg = Ext.drawIcon(iconTile, iconName == "pulse" and "pulse" or (iconName == "wifi" and "wifi" or "spark"), 15)
			for _, p in ipairs(fg) do p.BackgroundColor3 = accent end
		end
		smallLabel(f, label, 48, 17, 120, C.Sub)
		local val = text({ Text = "—", Font = F.Heavy, TextSize = 24, Position = UDim2.fromOffset(14, 47), Size = UDim2.new(1, -26, 0, 27), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		local sub = text({ Text = "Aguardando leitura", Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -26, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		return val, sub
	end
	local fpsValue, fpsSub = metric(1, "FPS ATUAL", "pulse", C.Salmon)
	local pingValue, pingSub = metric(2, "PING MÉDIO", "wifi", C.Peach)
	local stabilityValue, stabilitySub = metric(3, "ESTABILIDADE", "shieldcheck", C.Gold)

	-- Atalhos para páginas reais do próprio script; nenhuma rotina de aplicação é duplicada.
	local shortcuts = card(left, 3, 140)
	smallLabel(shortcuts, "ATALHOS DE RECURSOS", 16, 13, 210, A)
	text({ Text = "Acesso direto a ferramentas que ficam dentro de outras categorias.", Font = F.Reg, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -32, 0, 16), Parent = shortcuts })
	local quickGrid = make("Frame", { Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 64), BackgroundTransparency = 1, Parent = shortcuts }, {
		make("UIGridLayout", { CellSize = UDim2.new(0.25, -7, 1, 0), CellPadding = UDim2.fromOffset(9, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	})
	local function quickButton(order, label, iconId, glyph, accent, target)
		local quickBase = C.Surface2:Lerp(accent, 0.14)
		local b = make("TextButton", { LayoutOrder = order, Text = "", AutoButtonColor = false, BackgroundColor3 = quickBase, BorderSizePixel = 0, Parent = quickGrid }, { corner(12), stroke(C.Stroke:Lerp(accent, 0.18), 1, 0.20) })
		local ic = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Parent = b })
		local image = Ext.icon(ic, iconId, 22, accent)
		if not image then
			local _, fg = Ext.drawIcon(ic, glyph, 18)
			for _, p in ipairs(fg) do p.BackgroundColor3 = accent end
		end
		text({ Text = label, Font = F.Bold, TextSize = 11, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 3, 1, -18), Size = UDim2.new(1, -6, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
		local sc = make("UIScale", { Parent = b })
		b.MouseEnter:Connect(function() tween(b, 0.14, { BackgroundColor3 = C.Surface2:Lerp(accent, 0.22) }) end)
		b.MouseLeave:Connect(function() tween(b, 0.18, { BackgroundColor3 = quickBase }); tween(sc, 0.18, { Scale = 1 }) end)
		b.InputBegan:Connect(function(input) if isPress(input) then tween(sc, 0.1, { Scale = 0.96 }, EASE.Quad) end end)
		b.InputEnded:Connect(function(input) if isPress(input) then tween(sc, 0.32, { Scale = 1 }, EASE.Back) end end)
		b.Activated:Connect(function() selectTab(target, false) end)
	end
	quickButton(1, "HUD", PIC.hud, "panel", C.Pink, G.TI.hud)
	quickButton(2, "Farm", PIC.farm, "battery", C.Gold, G.TI.farm)
	quickButton(3, "Amigos", PIC.friends, "people", C.Peach, G.TI.friends)
	quickButton(4, "Botão flutuante", PIC.fab, "spark", C.Terra, G.TI.fab)

	-- Coluna direita: perfil atual, estado das rotinas e avisos relevantes de compatibilidade.
	local profile = card(right, 1, 176)
	smallLabel(profile, "PERFIL ATUAL", 14, 13, 140, A)
	local avatarRing = make("Frame", { Position = UDim2.fromOffset(14, 42), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = profile }, { corner("full"), stroke(C.Salmon, 2, 0.12) })
	local avatar = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Image = "", Parent = avatarRing }, { corner("full") })
	local profileName = text({ Text = LocalPlayer.DisplayName, Font = F.Bold, TextSize = 12, Position = UDim2.fromOffset(88, 42), Size = UDim2.new(1, -82, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local profileUser = text({ Text = "@" .. LocalPlayer.Name, Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(88, 62), Size = UDim2.new(1, -82, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	text({ Text = premium and "Roblox Premium" or "Conta Roblox", Font = F.Semi, TextSize = 11, TextColor3 = premium and C.Gold or C.Sub, Position = UDim2.fromOffset(88, 83), Size = UDim2.new(1, -82, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local accountAgeText = text({ Text = "Conta com " .. fmtNum(LocalPlayer.AccountAge) .. " dias", Font = F.Semi, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(88, 101), Size = UDim2.new(1, -82, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local manageProfile = Button(profile, { text = "Gerenciar perfis", style = "tinted", accent = A, size = UDim2.new(1, -26, 0, 34), position = UDim2.fromOffset(13, 132), textSize = 11, radius = 12 })
	manageProfile.Activated:Connect(function() selectTab(G.TI.profiles, false) end)
	task.spawn(function()
		local ok, image = pcall(function() return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and image and avatar.Parent then avatar.Image = image end
	end)

	local system = card(right, 2, 170)
	smallLabel(system, "STATUS DO SISTEMA", 14, 13, 150, C.Peach)
	local closeConfirmUntil = 0
	local exitButton = Button(system, { text = "Encerrar", style = "danger", accent = C.Warn, size = UDim2.fromOffset(76, 24), anchor = Vector2.new(1, 0), position = UDim2.new(1, -12, 0, 9), textSize = 10, radius = 8 })
	exitButton.Activated:Connect(function()
		if os.clock() <= closeConfirmUntil then
			if destroyAll then destroyAll() end
			return
		end
		closeConfirmUntil = os.clock() + 3
		exitButton.SetStyle("danger", "Confirmar?", C.Warn)
		toast("Toque novamente para encerrar o Silly Optimizer", C.Warn)
		task.delay(3.1, function()
			if exitButton and exitButton.inst and exitButton.inst.Parent and os.clock() > closeConfirmUntil then
				exitButton.SetStyle("danger", "Encerrar", C.Warn)
			end
		end)
	end)
	local presetStatus = statusLine(system, 40, "Preset", State.preset and State.preset.name or "Manual", C.Good)
	local optionStatus = statusLine(system, 68, "Otimizações", tostring(countActive(OPTIONS)), C.Good)
	local protectStatus = statusLine(system, 96, "Proteção", tostring(countActive(G.PROTECT_LIST)), C.Good)
	local networkStatus = statusLine(system, 124, "Rede", tostring(countActive(G.NETWORK_OPTIONS)), C.Good)

	local warning = card(right, 3, 100)
	local warningIcon = make("Frame", { Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = C.Surface2:Lerp(C.Warn, 0.22), BorderSizePixel = 0, Parent = warning }, { corner(8) })
	local warningGlyph = Ext.icon(warningIcon, "alert", 15, C.Warn)
	if not warningGlyph then local _, fg = Ext.drawIcon(warningIcon, "spark", 15); for _, p in ipairs(fg) do p.BackgroundColor3 = C.Warn end end
	text({ Text = "AVISOS", Font = F.Bold, TextSize = 12, TextColor3 = C.Warn, Position = UDim2.fromOffset(48, 17), Size = UDim2.new(1, -58, 0, 14), Parent = warning })
	local warningText = text({ Text = "Nenhuma limitação detectada nesta sessão.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(14, 51), Size = UDim2.new(1, -28, 0, 42), Parent = warning })

	-- Mantém a leitura de tempo de sessão, FPS e ping no mesmo ciclo de atualização já usado pelo app.
	local function averagePing()
		local base = Ext.pingBase or { sum = 0, n = 0 }
		local sum = (base.sum or 0) + (Ext.sessionPingSum or 0)
		local n = (base.n or 0) + (Ext.sessionPingN or 0)
		return n > 0 and sum / n or nil
	end
	local function refreshHome()
		local fps = math.floor((G.fpsValue or 0) + 0.5)
		local ping = getPing()
		local avg = averagePing()
		local state, stateColor, jitter = Ext.stability()
		fpsValue.Text = tostring(fps) .. " FPS"
		fpsValue.TextColor3 = C.Pink
		fpsSub.Text = "Quadros por segundo"
		pingValue.Text = avg and (tostring(math.floor(avg + 0.5)) .. " ms") or (ping and (tostring(math.floor(ping + 0.5)) .. " ms") or "—")
		pingValue.TextColor3 = C.Pink
		pingSub.Text = avg and "Média da sessão" or "Aguardando amostras"
		stabilityValue.Text = state
		stabilityValue.TextSize = #state > 9 and 15 or 18
		stabilityValue.TextColor3 = C.Pink
		stabilitySub.Text = jitter and jitter > 0 and ("Oscilação " .. math.floor(jitter + 0.5) .. " ms") or "Variação do ping"
		presetStatus.Text = State.preset and State.preset.name or (countActive(OPTIONS) > 0 and "Personalizado" or "Padrão")
		optionStatus.Text = tostring(countActive(OPTIONS))
		protectStatus.Text = tostring(countActive(G.PROTECT_LIST))
		networkStatus.Text = tostring(countActive(G.NETWORK_OPTIONS))
		if Ext.streamer then
			profileName.Text, profileUser.Text = "Jogador", "@••••••"
			accountAgeText.Text = "Conta protegida"
		else
			profileName.Text, profileUser.Text = LocalPlayer.DisplayName, "@" .. LocalPlayer.Name
			accountAgeText.Text = "Conta com " .. fmtNum(LocalPlayer.AccountAge) .. " dias"
		end
		local issues = {}
		if Env.studio then issues[#issues + 1] = "Modo Studio: funções de executor podem não estar disponíveis." end
		if not Env.canSave then issues[#issues + 1] = "Salvamento local de perfis indisponível neste ambiente." end
		if #issues == 0 then
			warningText.Text = "Nenhuma limitação de compatibilidade detectada."
		else
			warningText.Text = table.concat(issues, " ")
		end
	end
	G.TabTick[G.TI.home] = refreshHome
	table.insert(G.Refreshers, refreshHome)
end)

--------------------------------------------------------------------------
-- ABA · TEMAS: Clássico, Carvão ou Liquid Glass escuro
Ext.run(function()
	local body = G.Bodies[G.TI.themes]
	local wrap = make("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, { list(Enum.FillDirection.Vertical, 12) })
	text({ LayoutOrder = 1, Text = "APARÊNCIA DO PAINEL", Font = F.Bold, TextSize = 13, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 20), Parent = wrap })
	text({ LayoutOrder = 2, Text = "Escolha uma identidade visual. A mudança é aplicada imediatamente em todas as abas e ícones.", TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 34), Parent = wrap })
	local cards = {}
	local themeSwitching = false

	local function option(id, title, desc, colors)
		local f = make("Frame", { LayoutOrder = #cards + 3, Size = UDim2.new(1, 0, 0, Env.touch and 124 or 116), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = wrap }, { corner(16), stroke(C.Stroke, 1, 0.08) })
		local edge = f:FindFirstChildOfClass("UIStroke")
		local name = text({ Text = title, Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(16, 13), Size = UDim2.new(1, -180, 0, 20), Parent = f })
		text({ Text = desc, Font = F.Reg, TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -190, 0, 34), Parent = f })
		local swatches = make("Frame", { Position = UDim2.fromOffset(16, 78), Size = UDim2.fromOffset(164, 22), BackgroundTransparency = 1, Parent = f }, { list(Enum.FillDirection.Horizontal, 7) })
		for _, col in ipairs(colors) do
			make("Frame", { Size = UDim2.fromOffset(22, 22), BackgroundColor3 = col, BorderSizePixel = 0, Parent = swatches }, { corner(7), stroke(C.White, 1, 0.78) })
		end
		local choose = Button(f, { text = "Selecionar", style = "ghost", accent = C.Coral, size = UDim2.fromOffset(128, 36), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -14, 0.5, 0), textSize = 12 })
		cards[id] = { frame = f, edge = edge, choose = choose }
		choose.Activated:Connect(function()
			if themeSwitching or id == Prefs.theme then return end
			if type(requestThemeReload) ~= "function" then return end
			themeSwitching = true
			requestThemeReload(id)
		end)
	end
	option("classic", "Clássico · salmão, pêssego e dourado", "Grafite ameixa com degradês quentes, salmão, pêssego e dourado pastel.", { C.Salmon, C.Peach, C.Gold, C.Surface, C.Surface2 })
	option("charcoal", "Carvão · monocromático", "Cinza neutro inspirado no painel de referência, com acentos discretos e sem azul dominante.", { rgb(12,13,14), rgb(23,24,26), rgb(47,49,53), rgb(190,194,199), rgb(240,241,243) })
	option("glass", "Liquid Glass · vidro fumê", "Preto translúcido em camadas, reflexo quente suave e acentos coral/dourado. Sem desfoque global fora da janela.", { rgb(5,5,6), rgb(15,15,16), rgb(23,23,24), rgb(205,164,96), rgb(239,145,126) })
	option("rose", "Rosa Pastel · ameixa e lavanda", "A aparência ameixa da nova identidade, com rosa suave e lavanda em tons mais delicados.", { rgb(235,184,214), rgb(211,181,222), rgb(224,169,197), rgb(15,11,19), rgb(43,33,53) })
	for key, item in pairs(cards) do
		local active = key == Prefs.theme
		item.edge.Color = active and (C.Coral or C.Salmon) or C.Stroke
		item.edge.Thickness = active and 2 or 1
		item.edge.Transparency = active and 0.05 or 0.08
		item.choose.SetStyle(active and "filled" or "ghost", active and "Tema selecionado" or "Selecionar", C.Coral)
	end
end)

--------------------------------------------------------------------------
--------------------------------------------------------------------------
-- ABA · PLAYERS: lista incremental, rolagem independente e ações locais
Ext.run(function()
	local body = G.Bodies[G.TI.players]
	-- Players não precisa de um ScrollingFrame externo. Substituímos o corpo
	-- genérico da Home por um Frame fixo para impedir que gestos na lista
	-- movimentem a página inteira ou deixem o conteúdo preso fora da tela.
	if body and body:IsA("ScrollingFrame") then
		local oldBody = body
		body = make("Frame", {
			Name = "PlayersViewport",
			Position = oldBody.Position,
			Size = oldBody.Size,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = oldBody.Parent,
		})
		oldBody:Destroy()
		G.Bodies[G.TI.players] = body
	end
	local avatarCache, avatarPending, avatarTargets = {}, {}, {}
	local rowByUserId, friendStatus, friendChecking, friendQueue = {}, {}, {}, {}
	local friendWorkerRunning = false
	local leavingUsers = {}
	local hasRendered = false
	local canvasSyncPending = false
	local canvasSyncRevision = 0
	local pendingCanvasHeight, pendingCanvasScale = 64, 1
	local refreshRows
	local spectateTarget, savedCameraSubject, savedCameraType = nil, nil, nil
	local spectateConn, spectateTargetConn, spectateMaintainConn, spectateCameraConn = nil, nil, nil, nil
	local spectateGeneration = 0

	-- O viewport agora é um Frame comum, sem canvas externo. A rolagem fica
	-- exclusivamente na ScrollingFrame da lista de jogadores.
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
	end

	local root = make("Frame", {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -36, 1, -12),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = body,
	}, { list(Enum.FillDirection.Vertical, 10) })

	local top = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = root,
	}, { corner(14), stroke(C.Stroke, 1, 0.1) })
	text({ Text = "JOGADORES NO SERVIDOR", Font = F.Bold, TextSize = 12, TextColor3 = C.Text, Position = UDim2.fromOffset(14, 7), Size = UDim2.new(0, 190, 0, 17), Parent = top })
	local countLabel = text({ Text = "0 presentes", Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 28), Size = UDim2.new(0, 180, 0, 15), Parent = top })
	local searchBox = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, Env.touch and 190 or 250, 0, Env.touch and 38 or 34),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, ClearTextOnFocus = false,
		Font = F.Reg, TextSize = 12, TextColor3 = C.Text,
		PlaceholderText = "Pesquisar jogador...", PlaceholderColor3 = C.Dim, Text = "", Parent = top,
	}, { corner(10), stroke(C.Stroke, 1, 0.12), pad(10, 0, 10, 0) })

	local main = make("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 1, -60),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = root,
	})
	local listPanel = make("Frame", {
		Size = UDim2.new(0.51, -5, 1, 0),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0,
		ClipsDescendants = true, Parent = main,
	}, { corner(15), stroke(C.Stroke, 1, 0.1) })
	local detailPanel = make("Frame", {
		Position = UDim2.new(0.51, 5, 0, 0),
		Size = UDim2.new(0.49, -5, 1, 0),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0,
		ClipsDescendants = true, Parent = main,
	}, { corner(15), stroke(C.Stroke, 1, 0.1) })
	local detailScroll = make("ScrollingFrame", {
		Name = "PlayerDetailScroll", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = Env.touch and 5 or 4, ScrollBarImageColor3 = C.Dim,
		ScrollBarImageTransparency = 1, VerticalScrollBarInset = Enum.ScrollBarInset.None,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollingEnabled = false, Active = true,
		Selectable = false, ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true, Parent = detailPanel,
	})
	-- Conteúdo em fluxo vertical: cada seção ocupa sua própria linha e a altura do
	-- Canvas acompanha o conteúdo real, em vez de depender de offsets fixos.
	local detailContent = make("Frame", {
		Name = "PlayerDetailContent", Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, BorderSizePixel = 0, Parent = detailScroll,
	}, { pad(14, 12, 14, 16), list(Enum.FillDirection.Vertical, 11) })
	local detailSyncPending = false
	local function syncDetailScroll()
		if detailSyncPending then return end
		detailSyncPending = true
		task.defer(function()
			detailSyncPending = false
			if not detailScroll.Parent then return end
			local overflow = detailScroll.AbsoluteCanvasSize.Y > detailScroll.AbsoluteSize.Y + 2
			detailScroll.ScrollingEnabled = overflow
			detailScroll.ScrollBarImageTransparency = overflow and 0.58 or 1
			if overflow then
				local maxY = math.max(0, detailScroll.AbsoluteCanvasSize.Y - detailScroll.AbsoluteSize.Y)
				detailScroll.CanvasPosition = Vector2.new(0, math.clamp(detailScroll.CanvasPosition.Y, 0, maxY))
			else
				detailScroll.CanvasPosition = Vector2.zero
			end
		end)
	end
	track(detailScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(syncDetailScroll))
	track(detailScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncDetailScroll))

	text({ Text = "LISTA DO SERVIDOR", Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(13, 12), Size = UDim2.new(1, -26, 0, 16), Parent = listPanel })
	local listScroll = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 38),
		Size = UDim2.new(1, -16, 1, -46),
		BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = Env.touch and 7 or 5, ScrollBarImageColor3 = C.Dim,
		ScrollBarImageTransparency = 0.35,
		VerticalScrollBarInset = Enum.ScrollBarInset.Always,
		CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = true, Active = true, Selectable = false,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true, Parent = listPanel,
	})
	-- Não usar UIListLayout aqui: as posições são controladas para permitir
	-- transições suaves sem apagar e recriar todos os cartões.
	for _, child in ipairs(listScroll:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
	end
	local emptyLabel = text({
		Text = "Nenhum outro jogador neste servidor", TextSize = 13, TextColor3 = C.Dim,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 48),
		Visible = false, Parent = listScroll,
	})

	local detailHeader = make("Frame", {
		LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 72),
		BackgroundTransparency = 1, BorderSizePixel = 0, Parent = detailContent,
	})
	local selectedAvatar = make("ImageLabel", {
		Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Image = "",
		ScaleType = Enum.ScaleType.Crop, Parent = detailHeader,
	}, { corner(14), stroke(C.Stroke, 1, 0.12) })
	local detailName = text({ Text = "Selecione um jogador", Font = F.Bold, TextSize = 16, Position = UDim2.fromOffset(80, 10), Size = UDim2.new(1, -88, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd, Parent = detailHeader })
	local detailUser = text({ Text = "Escolha alguém da lista", Font = F.Reg, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(80, 39), Size = UDim2.new(1, -88, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = detailHeader })
	local infoCard = make("Frame", {
		LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = detailContent,
	}, { corner(11) })
	local idLabel = text({ Text = "USER ID  —", Font = F.Semi, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = infoCard })
	local actionsLabel = text({
		LayoutOrder = 3, Text = "AÇÕES", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim,
		Size = UDim2.new(1, 0, 0, 16), Parent = detailContent,
	})

	local selectedPlayer = nil
	local function makeActionRow(layoutOrder)
		return make("Frame", {
			LayoutOrder = layoutOrder, Size = UDim2.new(1, 0, 0, Env.touch and 46 or 42),
			BackgroundTransparency = 1, BorderSizePixel = 0, Parent = detailContent,
		})
	end
	local function actionButton(parent, label, style, callback, side)
		local position, size
		if side == "left" then
			position, size = UDim2.fromOffset(0, 0), UDim2.new(0.5, -5, 1, 0)
		elseif side == "right" then
			position, size = UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 1, 0)
		else
			position, size = UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0)
		end
		local button = Button(parent, {
			text = label, style = style or "ghost", accent = C.Coral,
			size = size, position = position, textSize = Env.touch and 12 or 11, radius = 10,
		})
		button.Activated:Connect(callback)
		return button
	end
	local copyRow = makeActionRow(4)
	local copyNameButton = actionButton(copyRow, "Copiar usuário", "ghost", function() end, "left")
	local copyIdButton = actionButton(copyRow, "Copiar UserId", "ghost", function() end, "right")
	local inspectRow = makeActionRow(5)
	local inspectButton = actionButton(inspectRow, "Inspecionar avatar", "ghost", function() end)
	local socialRow = makeActionRow(6)
	local friendButton = actionButton(socialRow, "Adicionar amizade", "tinted", function() end, "left")
	local blockButton = actionButton(socialRow, "Bloquear", "danger", function() end, "right")
	local movementRow = makeActionRow(7)
	local doTeleportToPlayer
	local teleportButton = actionButton(movementRow, "Ir até jogador", "tinted", function()
		if doTeleportToPlayer then doTeleportToPlayer(selectedPlayer) end
	end, "left")
	local spectateButton = actionButton(movementRow, "Espectar", "ghost", function() end, "right")
	task.defer(syncDetailScroll)

	local spectateOverlay = make("Frame", {
		Name = "PlayerSpectateControl", AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(300, 48),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0, Visible = false, ZIndex = 80, Parent = Gui,
	}, { corner(14), stroke(C.Coral, 1.4, 0.12) })
	local spectateLabel = text({ Text = "ESPECTANDO", Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -112, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 81, Parent = spectateOverlay })
	local stopSpectateButton = make("TextButton", {
		Text = "Parar", Font = F.Bold, TextSize = 12, TextColor3 = C.Text,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(82, 34), BackgroundColor3 = C.Surface2, BorderSizePixel = 0,
		AutoButtonColor = false, ZIndex = 82, Parent = spectateOverlay,
	}, { corner(10), stroke(C.Stroke, 1, 0.1) })
	G.SpectateOverlay, G.SpectateActive = spectateOverlay, false

	local function requestAvatar(player, imageLabel, thumbSize, isCurrent)
		local userId = player.UserId
		local cacheKey = tostring(userId) .. ":" .. tostring(thumbSize)
		if avatarCache[cacheKey] then
			if not isCurrent or isCurrent() then imageLabel.Image = avatarCache[cacheKey] end
			return
		end
		avatarTargets[cacheKey] = avatarTargets[cacheKey] or {}
		table.insert(avatarTargets[cacheKey], imageLabel)
		if avatarPending[cacheKey] then return end
		avatarPending[cacheKey] = true
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, thumbSize)
			end)
			if ok and image then
				avatarCache[cacheKey] = image
				for _, target in ipairs(avatarTargets[cacheKey] or {}) do
					if target and target.Parent and (target ~= imageLabel or not isCurrent or isCurrent()) then target.Image = image end
				end
			end
			avatarTargets[cacheKey], avatarPending[cacheKey] = nil, nil
		end)
	end

	local function setClipboard(value)
		if not Env.setclipboard then toast("Clipboard indisponível neste executor", C.Warn); return end
		local ok = pcall(Env.setclipboard, tostring(value))
		toast(ok and "Copiado para a área de transferência" or "Não foi possível copiar", ok and C.Good or C.Warn)
	end

	local function stopSpectate()
		spectateGeneration += 1
		if spectateConn then pcall(function() spectateConn:Disconnect() end) end
		if spectateTargetConn then pcall(function() spectateTargetConn:Disconnect() end) end
		if spectateMaintainConn then pcall(function() spectateMaintainConn:Disconnect() end) end
		if spectateCameraConn then pcall(function() spectateCameraConn:Disconnect() end) end
		spectateConn, spectateTargetConn, spectateMaintainConn, spectateCameraConn = nil, nil, nil, nil
		local cam = Workspace.CurrentCamera
		if cam then
			local subject = savedCameraSubject
			if not subject or not subject.Parent then
				local character = LocalPlayer.Character
				subject = character and character:FindFirstChildOfClass("Humanoid")
			end
			if subject then cam.CameraSubject = subject end
			cam.CameraType = savedCameraType or Enum.CameraType.Custom
		end
		spectateTarget, savedCameraSubject, savedCameraType = nil, nil, nil
		G.SpectateActive = false
		G.SpectateTargetName = nil
		spectateOverlay.Visible = false
		spectateButton.inst.Text = "Espectar"
	end

	local function applySpectateCamera(player)
		if spectateTarget ~= player then return nil end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local cam = Workspace.CurrentCamera
		if cam and humanoid and humanoid.Parent then
			if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
			if cam.CameraSubject ~= humanoid then cam.CameraSubject = humanoid end
			return humanoid
		end
		return nil
	end

	local function startSpectate(player)
		if not player or player == LocalPlayer or player.Parent ~= Players then
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam then return end

		-- Mantém a câmera original ao trocar diretamente de alvo.
		if not spectateTarget then
			savedCameraSubject, savedCameraType = cam.CameraSubject, cam.CameraType
		end
		spectateGeneration += 1
		local generation = spectateGeneration
		if spectateConn then pcall(function() spectateConn:Disconnect() end) end
		if spectateTargetConn then pcall(function() spectateTargetConn:Disconnect() end) end
		if spectateMaintainConn then pcall(function() spectateMaintainConn:Disconnect() end) end
		if spectateCameraConn then pcall(function() spectateCameraConn:Disconnect() end) end
		spectateConn, spectateTargetConn, spectateMaintainConn, spectateCameraConn = nil, nil, nil, nil
		spectateTarget = player
		G.SpectateActive = true
		G.SpectateTargetName = player.Name
		spectateButton.inst.Text = "Parar"
		spectateLabel.Text = "ESPECTANDO  @" .. player.Name
		spectateOverlay.Visible = true

		local currentCharacter = player.Character
		if currentCharacter then
			task.spawn(function()
				local humanoid = currentCharacter:FindFirstChildOfClass("Humanoid") or currentCharacter:WaitForChild("Humanoid", 10)
				if spectateTarget == player and spectateGeneration == generation and humanoid and humanoid.Parent then
					applySpectateCamera(player)
				end
			end)
		end

		spectateConn = player.CharacterAdded:Connect(function(newCharacter)
			task.spawn(function()
				local humanoid = newCharacter:FindFirstChildOfClass("Humanoid") or newCharacter:WaitForChild("Humanoid", 10)
				if spectateTarget == player and spectateGeneration == generation and humanoid and humanoid.Parent then
					applySpectateCamera(player)
				end
			end)
		end)
		spectateTargetConn = player.AncestryChanged:Connect(function(_, parent)
			if spectateTarget == player and parent ~= Players then stopSpectate() end
		end)
		spectateMaintainConn = RunService.RenderStepped:Connect(function()
			if spectateTarget == player and spectateGeneration == generation then
				applySpectateCamera(player)
			end
		end)
		spectateCameraConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			if spectateTarget == player and spectateGeneration == generation then
				task.defer(function() applySpectateCamera(player) end)
			end
		end)

		-- Em StreamingEnabled, solicita ao servidor regiões próximas ao alvo.
		-- A solicitação é limitada no tempo e repetida apenas quando necessário.
		task.spawn(function()
			local lastRequestedPosition, lastRequestAt = nil, 0
			while spectateTarget == player and spectateGeneration == generation do
				local character = player.Character
				local rootPart = character and character:FindFirstChild("HumanoidRootPart")
				local currentPosition = rootPart and rootPart.Position or nil
				if not currentPosition and character and character.Parent then
					-- Em alguns estados de streaming, o modelo existe antes da peça raiz.
					local anyPart = character:FindFirstChildWhichIsA("BasePart", true)
					if anyPart then
						local ok, pivot = pcall(function() return character:GetPivot() end)
						if ok then currentPosition = pivot.Position end
					end
				end
				if Workspace.StreamingEnabled and (currentPosition or lastRequestedPosition) then
					local moved = currentPosition and (not lastRequestedPosition or (currentPosition - lastRequestedPosition).Magnitude >= 128)
					local overdue = os.clock() - lastRequestAt >= 6
					if moved or overdue then
						local requestPosition = currentPosition or lastRequestedPosition
						lastRequestedPosition = requestPosition
						lastRequestAt = os.clock()
						pcall(function() LocalPlayer:RequestStreamAroundAsync(requestPosition, 5) end)
					end
				end
				task.wait(3)
			end
		end)

		if setOpen then setOpen(false) end
	end
	G.StopPlayerSpectate = stopSpectate

	local function corePrompt(method, player, successText)
		if not player or player == LocalPlayer or player.Parent ~= Players then toast("Jogador indisponível", C.Warn); return end
		if setOpen then setOpen(false) end
		local ok, err = pcall(function() StarterGui:SetCore(method, player) end)
		if ok then toast(successText, C.Good) else toast("Roblox não abriu a confirmação: " .. tostring(err), C.Warn) end
	end

	local function showPlayer(player)
		selectedPlayer = player
		if not player then
			detailName.Text, detailUser.Text = "Selecione um jogador", "Escolha alguém da lista"
			selectedAvatar.Image = ""
			idLabel.Text = "USER ID  —"
			copyNameButton.SetStyle("ghost", "Copiar usuário")
			copyIdButton.SetStyle("ghost", "Copiar UserId")
			friendButton.SetStyle("tinted", "Adicionar amizade")
			blockButton.SetStyle("danger", "Bloquear")
			teleportButton.SetStyle("ghost", "Ir até jogador")
			spectateButton.inst.Text = "Espectar"
			return
		end
		detailName.Text, detailUser.Text = player.DisplayName, "@" .. player.Name
		selectedAvatar.Image = ""
		idLabel.Text = "USER ID  " .. tostring(player.UserId)
		requestAvatar(player, selectedAvatar, Enum.ThumbnailSize.Size150x150, function() return selectedPlayer == player end)
		friendButton.SetStyle("tinted", "Enviar pedido de amizade")
		blockButton.SetStyle("danger", "Bloquear jogador")
		teleportButton.SetStyle("tinted", "Ir até jogador")
		spectateButton.inst.Text = spectateTarget == player and "Parar" or "Espectar"
	end

	local rowHeight = Env.touch and 76 or 72
	local rowGap = 8
	local function createRow(player)
		local animated = hasRendered
		local edge = stroke(C.Stroke, 1, 0.55)
		local row = make("TextButton", {
			Name = "PlayerRow_" .. tostring(player.UserId), Text = "", AutoButtonColor = false,
			Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -28, 0, rowHeight),
			BackgroundColor3 = C.Surface, BackgroundTransparency = animated and 1 or 0,
			BorderSizePixel = 0, Active = true, Selectable = false, ClipsDescendants = true, Parent = listScroll,
		}, { corner(12), edge })
		row:SetAttribute("PlayerRow", true)
		local avSize = Env.touch and 56 or 52
		local av = make("ImageLabel", {
			Position = UDim2.fromOffset(9, math.floor((rowHeight - avSize) / 2)),
			Size = UDim2.fromOffset(avSize, avSize), BackgroundColor3 = C.Surface2,
			BorderSizePixel = 0, Image = "", ImageTransparency = animated and 1 or 0,
			ScaleType = Enum.ScaleType.Crop, Parent = row,
		}, { corner("full"), stroke(C.Stroke, 1, 0.18) })
		local nameLabel = text({
			Text = player.DisplayName, Font = F.Semi, TextSize = Env.touch and 16 or 14,
			Position = UDim2.fromOffset(avSize + 20, 14),
			Size = UDim2.new(1, -(avSize + 105), 0, 24),
			TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = animated and 1 or 0, Parent = row,
		})
		local userLabel = text({
			Text = "@" .. player.Name, Font = F.Reg, TextSize = Env.touch and 13 or 12, TextColor3 = C.Dim,
			Position = UDim2.fromOffset(avSize + 20, 41),
			Size = UDim2.new(1, -(avSize + 32), 0, 20),
			TextTruncate = Enum.TextTruncate.AtEnd, TextTransparency = animated and 1 or 0, Parent = row,
		})
		local badge = make("Frame", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 10),
			Size = UDim2.fromOffset(54, 20), BackgroundColor3 = C.Gold:Lerp(C.Surface, 0.78),
			BackgroundTransparency = animated and 1 or 0, BorderSizePixel = 0, Visible = false, Parent = row,
		}, { corner(7) })
		local badgeLabel = text({
			Text = "AMIGO", Font = F.Bold, TextSize = 9, TextColor3 = C.Gold,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.fromScale(1, 1), TextTransparency = animated and 1 or 0, Parent = badge,
		})
		local info = {
			player = player, row = row, edge = edge, avatar = av,
			nameLabel = nameLabel, userLabel = userLabel, badge = badge,
			badgeLabel = badgeLabel, justCreated = true,
		}
		row.Activated:Connect(function()
			if player.Parent == Players then
				showPlayer(player)
				refreshRows()
			end
		end)
		requestAvatar(player, av, Enum.ThumbnailSize.Size48x48)
		return info
	end

	local function fadeAndDestroyRow(info)
		if not info or not info.row or not info.row.Parent then return end
		local row = info.row
		row.Active = false
		tween(row, 0.16, { BackgroundTransparency = 1 }, EASE.Quad)
		tween(info.avatar, 0.16, { ImageTransparency = 1 }, EASE.Quad)
		tween(info.nameLabel, 0.16, { TextTransparency = 1 }, EASE.Quad)
		tween(info.userLabel, 0.16, { TextTransparency = 1 }, EASE.Quad)
		tween(info.edge, 0.16, { Transparency = 1 }, EASE.Quad)
		task.delay(Prefs.reduceMotion and 0 or 0.18, function()
			if row and row.Parent then row:Destroy() end
		end)
	end

	local function startFriendWorker()
		if friendWorkerRunning then return end
		friendWorkerRunning = true
		task.spawn(function()
			while true do
				local target = table.remove(friendQueue, 1)
				if not target then
					friendWorkerRunning = false
					if #friendQueue == 0 then return end
					friendWorkerRunning = true
				else
					if target.Parent == Players then
						local ok, result = pcall(function()
							return LocalPlayer:IsFriendsWithAsync(target.UserId)
						end)
						if target.Parent == Players then
							friendStatus[target.UserId] = ok and result == true or false
							friendChecking[target.UserId] = nil
							if refreshRows then refreshRows() end
						else
							friendStatus[target.UserId], friendChecking[target.UserId] = nil, nil
						end
					else
						friendChecking[target.UserId] = nil
					end
				end
				task.wait(0.06)
			end
		end)
	end
	local function queueFriendCheck(player)
		local userId = player.UserId
		if friendStatus[userId] ~= nil or friendChecking[userId] then return end
		friendChecking[userId] = true
		friendQueue[#friendQueue + 1] = player
		startFriendWorker()
	end

	local friendSnapshotBusy, friendSnapshotPending = false, false
	local function refreshFriendSnapshot()
		if friendSnapshotBusy then
			friendSnapshotPending = true
			return
		end
		friendSnapshotBusy = true
		task.spawn(function()
			local ok, friends = pcall(function()
				return LocalPlayer:GetFriendsInServerAsync()
			end)
			if ok and type(friends) == "table" then
				local friendIds = {}
				for _, friend in ipairs(friends) do
					if typeof(friend) == "Instance" and friend:IsA("Player") then
						friendIds[friend.UserId] = true
					end
				end
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer then
						friendStatus[player.UserId] = friendIds[player.UserId] == true
						friendChecking[player.UserId] = nil
					end
				end
				if refreshRows then refreshRows() end
			else
				-- Fallback para ambientes em que a consulta em lote não esteja disponível.
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer then queueFriendCheck(player) end
				end
			end
			friendSnapshotBusy = false
			if friendSnapshotPending then
				friendSnapshotPending = false
				refreshFriendSnapshot()
			end
		end)
	end

	doTeleportToPlayer = function(player)
		if not player or player == LocalPlayer or player.Parent ~= Players then
			return
		end
		local targetCharacter = player.Character
		local targetRoot = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
		if not targetRoot then return end
		local destination = targetRoot.CFrame * CFrame.new(3.5, 0, 0)
		task.spawn(function()
			if Workspace.StreamingEnabled then
				pcall(function() LocalPlayer:RequestStreamAroundAsync(destination.Position, 5) end)
			end
			if player.Parent ~= Players then return end
			local character = LocalPlayer.Character
			if not character or not character.Parent then return end
			local ok, err = pcall(function() character:PivotTo(destination) end)
			if ok then
				local rootPart = character:FindFirstChild("HumanoidRootPart")
				if rootPart then rootPart.AssemblyLinearVelocity = Vector3.zero end
			end
		end)
	end

	copyNameButton.Activated:Connect(function() if selectedPlayer then setClipboard(selectedPlayer.Name) end end)
	copyIdButton.Activated:Connect(function() if selectedPlayer then setClipboard(selectedPlayer.UserId) end end)
	inspectButton.Activated:Connect(function()
		if not selectedPlayer then toast("Selecione um jogador primeiro", C.Warn); return end
		local target = selectedPlayer
		if setOpen then setOpen(false) end
		local ok, err = pcall(function() GuiService:InspectPlayerFromUserId(target.UserId) end)
		if not ok then toast("Não foi possível abrir o avatar: " .. tostring(err), C.Warn) end
	end)
	stopSpectateButton.Activated:Connect(function() stopSpectate() end)
	friendButton.Activated:Connect(function() corePrompt("PromptSendFriendRequest", selectedPlayer, "Confirmação de amizade aberta pelo Roblox") end)
	blockButton.Activated:Connect(function() corePrompt("PromptBlockPlayer", selectedPlayer, "Confirmação de bloqueio aberta pelo Roblox") end)
	spectateButton.Activated:Connect(function()
		if not selectedPlayer then return end
		if spectateTarget == selectedPlayer then stopSpectate()
		else startSpectate(selectedPlayer) end
	end)

	refreshRows = function()
		if not body.Parent or not listScroll.Parent then return end
		listScroll.Active = true
		listScroll.ScrollingEnabled = true
		local query = string.lower(searchBox.Text or "")
		local roster, currentIds = {}, {}
		for _, player in ipairs(Players:GetPlayers()) do
			local userId = player.UserId
			if player ~= LocalPlayer and not leavingUsers[userId] then
				roster[#roster + 1] = player
				currentIds[userId] = true
				if not rowByUserId[userId] then rowByUserId[userId] = createRow(player) end
			end
		end
		for userId, info in pairs(rowByUserId) do
			if not currentIds[userId] then
				rowByUserId[userId] = nil
				fadeAndDestroyRow(info)
			end
		end

		-- Amigos primeiro; dentro de cada grupo, ordenação alfabética estável.
		table.sort(roster, function(a, b)
			local aFriend = friendStatus[a.UserId] == true
			local bFriend = friendStatus[b.UserId] == true
			if aFriend ~= bFriend then return aFriend end
			local aDisplay, bDisplay = string.lower(a.DisplayName), string.lower(b.DisplayName)
			if aDisplay ~= bDisplay then return aDisplay < bDisplay end
			local aName, bName = string.lower(a.Name), string.lower(b.Name)
			if aName ~= bName then return aName < bName end
			return a.UserId < b.UserId
		end)

		local visibleCount = 0
		for _, player in ipairs(roster) do
			local userId = player.UserId
			local info = rowByUserId[userId]
			if info and info.row and info.row.Parent then
				local searchable = string.lower(player.DisplayName .. " " .. player.Name .. " " .. tostring(userId))
				local matches = query == "" or string.find(searchable, query, 1, true) ~= nil
				info.row.Visible = matches
				info.row.Active = matches
				if matches then
					visibleCount += 1
					local targetY = 8 + (visibleCount - 1) * (rowHeight + rowGap)
					local targetPosition = UDim2.fromOffset(4, targetY)
					if info.justCreated and hasRendered then
						info.row.Position = UDim2.fromOffset(4, targetY + 9)
						tween(info.row, 0.22, { Position = targetPosition, BackgroundTransparency = 0 }, EASE.Quad)
						tween(info.avatar, 0.20, { ImageTransparency = 0 }, EASE.Quad)
						tween(info.nameLabel, 0.20, { TextTransparency = 0 }, EASE.Quad)
						tween(info.userLabel, 0.20, { TextTransparency = 0 }, EASE.Quad)
					elseif math.abs(info.row.Position.Y.Offset - targetY) > 1 then
						tween(info.row, 0.22, { Position = targetPosition }, EASE.Quad)
					else
						info.row.Position = targetPosition
					end
					info.justCreated = false

					local isFriend = friendStatus[userId] == true
					local isSelected = selectedPlayer == player
					info.row.BackgroundColor3 = isSelected and C.Surface2 or C.Surface
					info.edge.Color = isFriend and C.Gold or (isSelected and C.Coral or C.Stroke)
					info.edge.Thickness = isFriend and 2 or (isSelected and 1.7 or 1)
					info.edge.Transparency = isFriend and 0.04 or (isSelected and 0.10 or 0.55)
					info.badge.Visible = isFriend
					if isFriend then
						info.badge.BackgroundColor3 = C.Gold:Lerp(C.Surface, 0.78)
						info.badgeLabel.TextColor3 = C.Gold
						if info.badge.BackgroundTransparency > 0 then
							tween(info.badge, 0.18, { BackgroundTransparency = 0 }, EASE.Quad)
							tween(info.badgeLabel, 0.18, { TextTransparency = 0 }, EASE.Quad)
						end
					end
				end
			end
		end

		emptyLabel.Visible = visibleCount == 0
		if visibleCount == 0 then
			emptyLabel.Text = #roster == 0 and "Nenhum outro jogador neste servidor" or "Nenhum resultado encontrado"
		end
		-- Calcula o fim real do último cartão + uma folga inferior curta. Isso
		-- evita cortar a borda inferior sem criar um espaço vazio exagerado.
		local bottomPadding = 20
		local contentHeight = 64
		if visibleCount > 0 then
			local lastRowBottom = 8 + (visibleCount - 1) * (rowHeight + rowGap) + rowHeight
			contentHeight = lastRowBottom + bottomPadding
		end
		listScroll.CanvasSize = UDim2.fromOffset(0, math.ceil(contentHeight))
		-- A dimensão de CanvasSize em offsets pode divergir da escala visual da UI
		-- em algumas hierarquias com UIScale. Medimos um cartão renderizado e
		-- corrigimos o Canvas apenas quando ele fica menor que o conteúdo real.
		local renderedScale = 1
		for _, player in ipairs(roster) do
			local info = rowByUserId[player.UserId]
			if info and info.row and info.row.Visible then
				renderedScale = math.max(0.01, info.row.AbsoluteSize.Y / rowHeight)
				break
			end
		end
		pendingCanvasHeight, pendingCanvasScale = contentHeight, renderedScale
		canvasSyncRevision += 1
		-- Um único sincronizador absorve rajadas de eventos e repete a medição
		-- apenas se o Canvas precisou ser corrigido ou outra atualização chegou.
		if not canvasSyncPending then
			canvasSyncPending = true
			task.spawn(function()
				local needsAnotherPass = true
				local passes = 0
				while needsAnotherPass and passes < 4 and listScroll.Parent do
					passes += 1
					local revisionAtStart = canvasSyncRevision
					RunService.Heartbeat:Wait()
					RunService.Heartbeat:Wait()
					needsAnotherPass = false
					if listScroll.Parent then
						local requiredCanvasPixels = pendingCanvasHeight * pendingCanvasScale
						local actualCanvas = listScroll.AbsoluteCanvasSize.Y
						if actualCanvas + 2 < requiredCanvasPixels then
							local currentOffset = listScroll.CanvasSize.Y.Offset
							local measuredScale = (actualCanvas > 2 and currentOffset > 2)
								and (actualCanvas / currentOffset) or pendingCanvasScale
							local targetOffset = math.ceil(requiredCanvasPixels / math.max(measuredScale, 0.01))
							if targetOffset > currentOffset + 2 then
								listScroll.CanvasSize = UDim2.fromOffset(0, targetOffset)
								needsAnotherPass = true
							end
						end
						if revisionAtStart ~= canvasSyncRevision then needsAnotherPass = true end
					end
				end
				if listScroll.Parent then
					local currentY = listScroll.CanvasPosition.Y
					local actualMaxY = math.max(0, listScroll.AbsoluteCanvasSize.Y - listScroll.AbsoluteSize.Y)
					listScroll.CanvasPosition = Vector2.new(0, math.clamp(currentY, 0, actualMaxY))
				end
				canvasSyncPending = false
			end)
		end
		countLabel.Text = tostring(visibleCount) .. " de " .. tostring(#roster) .. " jogadores"
		if selectedPlayer and selectedPlayer.Parent ~= Players then showPlayer(nil) end
		hasRendered = true
	end

	track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		listScroll.CanvasPosition = Vector2.zero
		refreshRows()
	end))
	track(Players.PlayerAdded:Connect(function(player)
		leavingUsers[player.UserId] = nil
		refreshRows()
		refreshFriendSnapshot()
	end))
	track(Players.PlayerRemoving:Connect(function(player)
		local userId = player.UserId
		leavingUsers[userId] = true
		local info = rowByUserId[userId]
		rowByUserId[userId] = nil
		if info then fadeAndDestroyRow(info) end
		friendStatus[userId], friendChecking[userId] = nil, nil
		if selectedPlayer == player then selectedPlayer = nil; showPlayer(nil) end
		if spectateTarget == player then stopSpectate() end
		task.delay(0.15, function()
			leavingUsers[userId] = nil
			refreshRows()
			refreshFriendSnapshot()
		end)
	end))
	track(listScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if refreshRows then task.defer(refreshRows) end
	end))
	track(body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if refreshRows then task.defer(refreshRows) end
	end))

	-- A ScrollingFrame interna continua ativa ao alternar abas ou mudar opções.
	Ext.OnShow = Ext.OnShow or {}
	Ext.OnShow[G.TI.players] = function()
		listScroll.ScrollingEnabled = true
		listScroll.Active = true
		listScroll.AutomaticCanvasSize = Enum.AutomaticSize.None
		refreshRows()
		refreshFriendSnapshot()
	end
	refreshRows()
	refreshFriendSnapshot()
end)


-- ABA · AMIGOS (dentro de Servidor)
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.friends], G.Bodies[G.TI.friends]
	local A = tab.accent
	local STATUS = {
		[0] = "No app do Roblox", [1] = "Jogando", [2] = "No site", [3] = "No Studio",
		[4] = "Jogando", [5] = "No Xbox", [6] = "No Team Create", [-1] = "Online",
	}

	-- resumo + convidar
	local top = Ext.card(body, 1, 108)
	top.BackgroundColor3 = C.Surface:Lerp(A, 0.07)
	make("UIGradient", { Rotation = 0, Color = ColorSequence.new(C.Surface:Lerp(A, 0.16), C.Surface:Lerp(C.Bg, 0.04)), Transparency = NumberSequence.new(0.08, 0.24), Parent = top })
	make("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(3, 72), BackgroundColor3 = A, BorderSizePixel = 0, Parent = top }, { corner("full") })
	text({ Text = "AMIGOS E CONEXÕES", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(220, 14), Parent = top })
	local countL = text({ Text = "…", Font = F.Heavy, TextSize = 24, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(1, -220, 0, 28), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	local subL = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 66), Size = UDim2.new(1, -220, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	local invite = Button(top, { text = "Convidar amigos", style = "filled", accent = A, size = UDim2.fromOffset(160, 36), anchor = Vector2.new(1, 0), position = UDim2.new(1, -16, 0, 14) })
	local refresh = Button(top, { text = "Atualizar", style = "ghost", size = UDim2.fromOffset(160, 32), anchor = Vector2.new(1, 1), position = UDim2.new(1, -16, 1, -14), textSize = 12 })
	-- convite: o Roblox sempre mostra a própria confirmação (não existe convite silencioso);
	-- com um amigo escolhido vai direto para ele, sem lista para procurar
	local function inviteUser(userId)
		local ok, err = pcall(function()
			local SocialService = game:GetService("SocialService")
			if userId then
				local opts = Instance.new("ExperienceInviteOptions")
				opts.InviteUser = userId
				SocialService:PromptGameInvite(LocalPlayer, opts)
			else
				SocialService:PromptGameInvite(LocalPlayer)
			end
		end)
		if not ok then
			toast(T("Este jogo não permite convites") .. " (" .. tostring(err):gsub("^.-:%d+: ", "") .. ")", C.Warn)
		end
	end
	invite.Activated:Connect(function()
		inviteUser(nil)
	end)

	Section(body, 2, "JOGANDO AGORA", A)
	local playingList = make("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, { list(Enum.FillDirection.Vertical, 6) })
	Section(body, 4, "ONLINE", A)
	local onlineList = make("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, { list(Enum.FillDirection.Vertical, 6) })

	local function clear(f)
		for _, c in ipairs(f:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	local function empty(f, msg)
		text({ Text = msg, TextSize = 12, TextColor3 = C.Dim, Size = UDim2.new(1, 0, 0, 22), Parent = f })
	end
	local function friendRow(parent, k, f, inGame)
		local row = make("Frame", { LayoutOrder = k, Size = UDim2.new(1, 0, 0, Env.touch and 72 or 66), BackgroundColor3 = C.Surface:Lerp(A, 0.035), BorderSizePixel = 0, Parent = parent }, { corner(15), stroke(C.Stroke, 1, 0.08) })
		local sc = make("UIScale", { Scale = 0.94, Parent = row })
		task.delay(math.min(k, 8) * 0.04, function()
			tween(sc, 0.4, { Scale = 1 }, EASE.Back)
		end)
		local avSize = Env.touch and 50 or 44
		local avY = math.floor(((Env.touch and 72 or 66) - avSize) / 2)
		local av = make("ImageLabel", { Position = UDim2.fromOffset(12, avY), Size = UDim2.fromOffset(avSize, avSize), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = row }, { corner("full"), stroke(C.Stroke, 1, 0.12) })
		make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromOffset(12 + avSize, avY + avSize), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = inGame and C.Good or C.Butter, BorderSizePixel = 0, Parent = row }, { corner("full"), stroke(C.Surface, 2, 0) })
		local display = Ext.streamer and T("Amigo") or (f.DisplayName or f.UserName or "?")
		text({ Text = display, Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(avSize + 24, 12), Size = UDim2.new(1, -(avSize + 154), 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local where = T(STATUS[f.LocationType] or "Online")
		if inGame and f.LastLocation and f.LastLocation ~= "" then
			where = where .. " · " .. tostring(f.LastLocation)
		end
		text({ Text = where, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(avSize + 24, 35), Size = UDim2.new(1, -(avSize + 154), 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		if inGame then
			local here = f.GameId ~= nil and f.GameId == game.JobId
			local canJoin = f.GameId ~= nil and f.PlaceId ~= nil and not here
			local jb = Button(row, {
				text = here and "Aqui" or (canJoin and "Entrar" or "Privado"),
				style = canJoin and "filled" or "ghost",
				accent = A,
				size = UDim2.fromOffset(104, 36),
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, -12, 0.5, 0),
				textSize = 12,
			})
			jb.Activated:Connect(function()
				if not canJoin then
					toast(here and "Vocês já estão no mesmo servidor" or "O servidor desse amigo é privado", C.Sub)
					return
				end
				toast(T("Entrando no servidor de") .. " " .. display .. "…", A)
				if Ext.teleport then
					Ext.teleport(f.PlaceId, f.GameId)
				end
			end)
		else
			Button(row, {
				text = "Convidar",
				style = "tinted",
				accent = A,
				size = UDim2.fromOffset(104, 36),
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, -12, 0.5, 0),
				textSize = 12,
			}).Activated:Connect(function()
				inviteUser(f.VisitorId)
			end)
		end
		task.spawn(function()
			local ok, img = pcall(function()
				return Players:GetUserThumbnailAsync(f.VisitorId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			end)
			if ok and img then
				av.Image = img
			end
		end)
	end

	local loading, lastLoad = false, -100
	local function load(force)
		if loading or (not force and os.clock() - lastLoad < 20) then
			return
		end
		loading, lastLoad = true, os.clock()
		clear(playingList)
		clear(onlineList)
		empty(playingList, T("Procurando amigos…"))
		task.spawn(function()
			local ok, friends = pcall(function()
				return LocalPlayer:GetFriendsOnline(100)
			end)
			loading = false
			clear(playingList)
			clear(onlineList)
			if not ok or type(friends) ~= "table" then
				countL.Text = T("Não foi possível carregar")
				empty(playingList, T("Não foi possível carregar os amigos"))
				return
			end
			-- GetFriendsOnline às vezes só traz quem está no mesmo jogo:
			-- completa com a lista de amigos (IsOnline) para mostrar quem está em outras experiências
			local seen = {}
			for _, f in ipairs(friends) do
				if f.VisitorId then
					seen[f.VisitorId] = true
				end
			end
			pcall(function()
				local pages = Players:GetFriendsAsync(LocalPlayer.UserId)
				for _ = 1, 10 do
					for _, it in ipairs(pages:GetCurrentPage()) do
						if it.IsOnline and it.Id and not seen[it.Id] then
							seen[it.Id] = true
							friends[#friends + 1] = { VisitorId = it.Id, UserName = it.Username, DisplayName = it.DisplayName, LocationType = -1 }
						end
					end
					if pages.IsFinished then
						break
					end
					pages:AdvanceToNextPageAsync()
				end
			end)
			local nPlay, nOn = 0, 0
			for _, f in ipairs(friends) do
				local inGame = (f.LocationType == 4 or f.LocationType == 1) and f.PlaceId ~= nil
				if inGame then
					nPlay += 1
					friendRow(playingList, nPlay, f, true)
				else
					nOn += 1
					if nOn <= 30 then
						friendRow(onlineList, nOn, f, false)
					end
				end
			end
			if nPlay == 0 then
				empty(playingList, T("Nenhum amigo jogando agora"))
			end
			if nOn == 0 then
				empty(onlineList, T("Ninguém mais online"))
			end
			local total = nPlay + nOn
			countL.Text = total .. " " .. T(total == 1 and "amigo online" or "amigos online")
			subL.Text = nPlay .. " " .. T("jogando agora")
			Ext.friendsInGame = nPlay
			if Ext.homeFriendsLabel then
				Ext.homeFriendsLabel.Text = total .. " " .. T("online") .. " · " .. nPlay .. " " .. T("jogando")
			end
			if Hooks.changed then
				Hooks.changed()
			end
		end)
	end
	refresh.Activated:Connect(function()
		load(true)
	end)
	Ext.OnShow = Ext.OnShow or {}
	Ext.OnShow[G.TI.friends] = function()
		load(false)
	end
	load(true)
end)

--------------------------------------------------------------------------
-- ABA · REDE
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.network], G.Bodies[G.TI.network]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- cartão ao vivo: ping grande, oscilação, dados e gráfico
	local live = Ext.card(body, nextOrder(), 174)
	live.BackgroundColor3 = C.Surface:Lerp(A, 0.05)
	text({ Text = "PING DE REDE · AO VIVO", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(220, 14), Parent = live })
	local pingRow = make("Frame", { Position = UDim2.fromOffset(16, 30), Size = UDim2.new(0.5, -16, 0, 46), BackgroundTransparency = 1, Parent = live },
		{ list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom) })
	local pingBig = text({ LayoutOrder = 1, Text = "—", Font = F.Heavy, TextSize = 40, Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, Parent = pingRow })
	text({ LayoutOrder = 2, Text = "ms", Font = F.Bold, TextSize = 14, TextColor3 = C.Sub, Size = UDim2.fromOffset(30, 26), Parent = pingRow })
	local stabL = text({ Text = "", Font = F.Bold, TextSize = 13, Position = UDim2.fromOffset(18, 80), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local dataL = text({ Text = "", TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 100), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local avgL = text({ Text = "", TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 120), Size = UDim2.new(0.5, -18, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local physicsL = text({ Text = "", TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 140), Size = UDim2.new(0.5, -18, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local graph = make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -18),
		Size = UDim2.new(0.46, 0, 0, 96),
		BackgroundTransparency = 1,
		Parent = live,
	}, { list(Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom) })
	local BARS = 24
	local bars = {}
	for i = 1, BARS do
		bars[i] = make("Frame", { LayoutOrder = i, Size = UDim2.new(1 / BARS, -2, 0.05, 0), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = graph }, { corner(2) })
	end

	local act = Row(body, nextOrder(), { title = "Buscar servidor por ping estimado", desc = "Ordena pelo valor em cache da lista pública; não mede sua latência antes de entrar", accent = A, rightWidth = 140, pressable = false })
	Button(act.frame, { text = "Procurar", style = "filled", accent = A, size = UDim2.fromOffset(110, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -16, 0.5, 0) }).Activated:Connect(function()
		if Ext.searchServers then
			Ext.searchServers("ping")
		end
	end)

	local lastCat
	for _, opt in ipairs(G.NETWORK_OPTIONS) do
		if opt.locked then
			Ext.hidden["G.NETWORK_OPTIONS"] = (Ext.hidden["G.NETWORK_OPTIONS"] or 0) + 1
		else
			if opt.cat ~= lastCat then
				lastCat = opt.cat
				Section(body, nextOrder(), opt.cat, A)
			end
			optionRow(body, nextOrder(), opt, A, function(v)
				setOptions({ [opt.id] = v })
			end)
		end
	end

	if (Ext.hidden["G.NETWORK_OPTIONS"] or 0) > 0 then
		text({
			LayoutOrder = nextOrder(),
			Text = Ext.hidden["G.NETWORK_OPTIONS"] .. " " .. T("opções escondidas: não funcionam no seu executor ou nesta versão do Roblox"),
			TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
		})
	end
	text({
		LayoutOrder = nextOrder(),
		Text = "Nenhum ajuste local encurta a rota até o servidor. Esconder jogadores, pausar animações e desligar efeitos distantes reduz apenas trabalho visual local; não reduz necessariamente os dados recebidos. FFlags de rede são experimentais e podem não ter efeito.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 42), Parent = body,
	})

	local function pingColor(p)
		return p <= 80 and STATUS_COLORS.Good or (p <= 150 and STATUS_COLORS.Mid or STATUS_COLORS.Bad)
	end
	G.TabTick[G.TI.network] = function()
		local ping = getPing()
		pingBig.Text = ping and tostring(math.floor(ping + 0.5)) or "—"
		pingBig.TextColor3 = ping and pingColor(ping) or C.Dim
		local st, sc, jitter = Ext.stability()
		stabL.Text = st .. (jitter and jitter > 0 and ("  ·  " .. T("oscilação") .. " " .. math.floor(jitter + 0.5) .. " ms") or "")
		stabL.TextColor3 = sc
		local function readRate(property)
			local ok, value = pcall(function() return Stats[property] end)
			if ok and type(value) == "number" and value == value and value >= 0 and value < math.huge then
				return string.format("%.1f", value)
			end
			return "—"
		end
		dataL.Text = T("Dados") .. " ↓" .. readRate("DataReceiveKbps") .. "  ↑" .. readRate("DataSendKbps") .. " KB/s"
		physicsL.Text = T("Física") .. " ↓" .. readRate("PhysicsReceiveKbps") .. "  ↑" .. readRate("PhysicsSendKbps") .. " KB/s"
		local base = Ext.pingBase or { sum = 0, n = 0 }
		local n = base.n + (Ext.sessionPingN or 0)
		avgL.Text = n > 0 and (T("Média neste jogo") .. ": " .. math.floor((base.sum + (Ext.sessionPingSum or 0)) / n + 0.5) .. " ms") or ""
		local p = Ext.pings
		local maxv = 150
		for _, v in ipairs(p) do
			maxv = math.max(maxv, v)
		end
		local offset = BARS - #p
		for i = 1, BARS do
			local v = p[i - offset]
			bars[i].Size = UDim2.new(1 / BARS, -2, v and math.clamp(v / maxv, 0.05, 1) or 0.05, 0)
			bars[i].BackgroundColor3 = v and pingColor(v):Lerp(A, 0.35) or C.Surface2
			bars[i].BackgroundTransparency = (i == BARS) and 0 or 0.35
		end
	end
end)

--------------------------------------------------------------------------
-- ABA · SERVER
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.server], G.Bodies[G.TI.server]
	local A = tab.accent

	-- GET que funciona em mais executores: request/http_request primeiro, depois HttpGet
	local REQ = asFn(request, "request") or asFn(http_request, "http_request")
	pcall(function()
		REQ = REQ or (type(syn) == "table" and asFn(syn.request)) or (type(fluxus) == "table" and asFn(fluxus.request))
	end)
	local function httpGet(url)
		local lastErr = "sem resposta"
		if REQ then
			local ok, res = pcall(REQ, { Url = url, Method = "GET", Headers = { ["Accept"] = "application/json" } })
			if ok and type(res) == "table" and type(res.Body) == "string" and res.Body ~= "" then
				if (res.StatusCode or 200) == 429 then
					lastErr = "muitas buscas, espere alguns segundos"
				else
					return res.Body
				end
			elseif not ok then
				lastErr = tostring(res)
			end
		end
		for _, m in ipairs({ "HttpGet", "HttpGetAsync" }) do
			local ok, res = pcall(function()
				return game[m](game, url)
			end)
			if ok and type(res) == "string" and res ~= "" then
				return res
			elseif not ok then
				lastErr = tostring(res)
			end
		end
		return nil, (tostring(lastErr):gsub("^.-:%d+: ", ""))
	end
	Ext.httpGet = httpGet

	-- teleporte com motivo visível e plano B
	local pendingFallback
	local pendingJoin -- linha da lista que o usuário escolheu (para marcar indisponível se falhar)
	local joinBusyUntil = 0
	local function teleport(placeId, jobId, noFallback)
		pcall(function()
			local q = asFn(queue_on_teleport, "queue_on_teleport") or (type(syn) == "table" and asFn(syn.queue_on_teleport))
			if q then
				q('loadstring(game:HttpGet("' .. G.UPDATE_URL .. '"))()')
			end
		end)
		local ok, err
		if jobId then
			pendingFallback = (not noFallback and placeId == game.PlaceId) and placeId or nil
			ok, err = pcall(function()
				TeleportService:TeleportToPlaceInstance(placeId, jobId, LocalPlayer)
			end)
		end
		if not jobId or (not ok and not noFallback) then
			ok, err = pcall(function()
				TeleportService:Teleport(placeId, LocalPlayer)
			end)
		end
		if not ok then
			toast(T("Não deu para entrar") .. ": " .. tostring(err):gsub("^.-:%d+: ", ""), C.Warn)
		end
		return ok
	end
	Ext.teleport = teleport

	local TELEPORT_WHY = {
		GameFull = "servidor cheio",
		GameEnded = "servidor encerrado",
		GameNotFound = "servidor não encontrado",
		Unauthorized = "sem permissão para entrar",
		Flooded = "muitas tentativas, espere alguns segundos",
		IsTeleporting = "já há uma entrada em andamento",
	}
	track(TeleportService.TeleportInitFailed:Connect(function(plr, result, msg)
		if plr ~= LocalPlayer then
			return
		end
		local why = TELEPORT_WHY[result and result.Name or ""]
		toast(T("Não deu para entrar") .. ": " .. (why and T(why) or tostring(msg ~= "" and msg or result)), C.Warn)
		-- entrada escolhida na lista: marca esse servidor e libera os outros
		local pj = pendingJoin
		if pj and result ~= Enum.TeleportResult.IsTeleporting then
			pendingJoin = nil
			joinBusyUntil = 0
			pcall(pj.markUnavailable)
		end
		-- servidor cheio/fechado: tenta um servidor qualquer do mesmo jogo
		if pendingFallback then
			local pid = pendingFallback
			pendingFallback = nil
			task.delay(1.5, function()
				pcall(function()
					TeleportService:Teleport(pid, LocalPlayer)
				end)
			end)
		end
	end))

	-- "ingresso" do servidor atual
	local ticket = Ext.card(body, 1, 150)
	ticket.BackgroundColor3 = C.Surface:Lerp(A, 0.05)
	text({ Text = "SERVIDOR ATUAL", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -36, 0, 14), Parent = ticket })
	local gameL = text({ Text = "", Font = F.Heavy, TextSize = 20, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(1, -150, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd, Parent = ticket })
	local jobL = text({ Text = "", Font = F.Bold, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 58), Size = UDim2.new(1, -150, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = ticket })
	-- picote do ingresso
	for k = 0, 20 do
		make("Frame", { Position = UDim2.new(k / 21, 8, 0, 86), Size = UDim2.fromOffset(8, 2), BackgroundColor3 = C.Stroke, BorderSizePixel = 0, Parent = ticket })
	end
	local cols = {}
	for k, lbl in ipairs({ "JOGADORES", "PING", "ESTABILIDADE", "ONLINE HÁ" }) do
		local x = (k - 1) / 4
		text({ Text = lbl, Font = F.Bold, TextSize = 10, TextColor3 = C.Dim, Position = UDim2.new(x, 18, 0, 100), Size = UDim2.new(0.25, -18, 0, 12), Parent = ticket })
		cols[k] = text({ Text = "—", Font = F.Heavy, TextSize = 16, Position = UDim2.new(x, 18, 0, 116), Size = UDim2.new(0.25, -18, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = ticket })
	end
	local regionPill, regionL = Pill(ticket, "", A, 18)
	regionPill.AnchorPoint = Vector2.new(1, 0)
	regionPill.Position = UDim2.new(1, -18, 0, 34)

	-- servidores públicos (precisa de HttpGet do executor)
	-- o campo ping da lista é um valor em cache do Roblox (não é a sua latência); 0 ou ausente = sem dado
	local function validPing(sv)
		return type(sv.ping) == "number" and sv.ping > 0 and sv.ping or nil
	end
	local function fetchServers(maxPages)
		local all, seen = {}, {}
		local cursor = nil
		for page = 1, maxPages or 3 do
			local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
			if cursor then
				url ..= "&cursor=" .. HttpService:UrlEncode(cursor)
			end
			if page > 1 then
				task.wait(0.35) -- evita o limite de requisições (429) do Roblox
			end
			local bodyText, herr = httpGet(url)
			if not bodyText then
				task.wait(2)
				bodyText, herr = httpGet(url)
			end
			if not bodyText then
				if #all > 0 then
					break
				end
				return nil, T("Não consegui falar com o Roblox") .. " (" .. tostring(herr) .. ")"
			end
			local ok2, data = pcall(function()
				return HttpService:JSONDecode(bodyText)
			end)
			if ok2 and type(data) == "table" and type(data.errors) == "table" and data.errors[1] and #all == 0 then
				return nil, T("O Roblox recusou a busca") .. ": " .. tostring(data.errors[1].message or "?")
			end
			if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then
				break
			end
			for _, sv in ipairs(data.data) do
				if type(sv) == "table" and type(sv.id) == "string" and sv.id ~= game.JobId and not seen[sv.id] and type(sv.playing) == "number" and type(sv.maxPlayers) == "number" and sv.playing < sv.maxPlayers then
					seen[sv.id] = true
					all[#all + 1] = sv
				end
			end
			cursor = type(data.nextPageCursor) == "string" and data.nextPageCursor or nil
			if not cursor then
				break
			end
		end
		return all
	end

	local resultsCard, resultsList, resultsEmpty
	local function join(sv, rowState)
		if os.clock() < joinBusyUntil then
			toast(T("Já está entrando num servidor, aguarde"), C.Warn)
			return
		end
		joinBusyUntil = os.clock() + 12
		pendingJoin = rowState
		toast(T("Entrando no servidor…"), A)
		-- entrada escolhida na lista não cai em servidor aleatório se falhar (noFallback)
		if not teleport(game.PlaceId, sv.id, rowState ~= nil) then
			joinBusyUntil = 0
			pendingJoin = nil
			return
		end
		if rowState then
			task.delay(12, function()
				if pendingJoin == rowState then
					pendingJoin = nil
				end
			end)
		end
	end
	local MAX_SHOWN = 10
	local function showResults(title, servers, autoJoin)
		for _, c in ipairs(resultsList:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		resultsCard.kicker.Text = T(title)
		resultsEmpty.Visible = #servers == 0
		resultsEmpty.Text = T("Nenhum servidor livre encontrado")
		for k, sv in ipairs(servers) do
			if k > MAX_SHOWN then
				break
			end
			local row = make("Frame", { LayoutOrder = k, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = resultsList }, { corner(12) })
			local sc = make("UIScale", { Scale = 0.9, Parent = row })
			task.delay(k * 0.05, function()
				tween(sc, 0.4, { Scale = 1 }, EASE.Back)
			end)
			text({ Text = "#" .. k, Font = F.Heavy, TextSize = 14, TextColor3 = A, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 34, 1, 0), Parent = row })
			local pv = validPing(sv)
			local pingTxt = pv and (math.floor(pv + 0.5) .. " ms est.") or "— ms"
			text({ Text = pingTxt .. "  ·  " .. sv.playing .. "/" .. sv.maxPlayers .. " " .. T("jogadores"), Font = F.Bold, TextSize = 13, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -170, 1, 0), Parent = row })
			local btn = Button(row, { text = "Entrar", style = "filled", accent = A, size = UDim2.fromOffset(92, 30), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -8, 0.5, 0), textSize = 12 })
			local dead = false
			local rowState = {}
			function rowState.markUnavailable()
				dead = true
				btn.SetStyle("danger", "Indisponível")
				row.BackgroundTransparency = 0.45
			end
			btn.Activated:Connect(function()
				if dead then
					toast(T("Servidor indisponível"), C.Warn)
					return
				end
				join(sv, rowState)
			end)
		end
		-- leva a tela até a lista (só na busca feita pelo botão da aba)
		if not autoJoin and #servers > 0 then
			task.delay(0.15, function()
				if resultsCard.frame and resultsCard.frame.Parent and body.Parent then
					local y = body.CanvasPosition.Y + (resultsCard.frame.AbsolutePosition.Y - body.AbsolutePosition.Y) - 8
					tween(body, 0.4, { CanvasPosition = Vector2.new(0, math.max(0, y)) }, EASE.Quad)
				end
			end)
		end
	end

	local searching = false
	local function search(kind, autoJoin)
		if searching then
			return
		end
		searching = true
		toast(T("Procurando servidores…"), A)
		task.spawn(function()
			local okF, servers, err = pcall(fetchServers, kind == "ping" and 6 or 2)
			searching = false
			if not okF then
				toast(T("Não foi possível listar os servidores"), C.Warn)
				return
			end
			if not servers then
				toast(err or T("Não foi possível listar os servidores"), C.Warn)
				return
			end
			local title = kind == "ping" and "MENOR PING ESTIMADO · LISTA PÚBLICA" or "SERVIDORES MAIS VAZIOS"
			if #servers == 0 then
				showResults(title, servers, autoJoin)
				toast(T("Nenhum outro servidor com vaga agora"), C.Sub)
				return
			end
			if kind == "ping" then
				table.sort(servers, function(a, b)
					local pa, pb = validPing(a) or 9999, validPing(b) or 9999
					if pa ~= pb then
						return pa < pb
					end
					if a.playing ~= b.playing then
						return a.playing < b.playing
					end
					return a.id < b.id
				end)
			else
				table.sort(servers, function(a, b)
					if a.playing ~= b.playing then
						return a.playing < b.playing
					end
					return a.id < b.id
				end)
			end
			showResults(title, servers, autoJoin)
			if autoJoin then
				if kind == "ping" and not validPing(servers[1]) then
					toast(T("Sem ping estimado confiável; escolha um servidor manualmente"), C.Warn)
				else
					if kind == "ping" then
						toast(T("Entrando pelo menor ping estimado; o resultado real pode variar"), C.Warn)
					end
					join(servers[1])
				end
			else
				toast(T("Escolha um servidor na lista abaixo"), A)
			end
		end)
	end
	-- botões da aba só listam; quem chama de fora (aba Rede, troca automática) continua entrando sozinho
	Ext.searchServers = function(kind)
		return search(kind, true)
	end

	-- quatro ações em blocos
	local grid = make("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = body,
	}, { make("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 92), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local TILES = {
		{ "Reentrar", "Volta para este mesmo servidor", function()
			toast(T("Reentrando…"), A)
			if #Players:GetPlayers() <= 1 or game.JobId == "" then
				teleport(game.PlaceId, nil)
			else
				teleport(game.PlaceId, game.JobId)
			end
		end },
		{ "Menor ping", "Ordena por ping estimado da lista pública, não pela sua latência real", function()
			search("ping", false)
		end },
		{ "Mais vazio", "Entra no servidor com menos gente", function()
			search("empty", false)
		end },
		{ "Copiar link", "Para um amigo entrar no mesmo servidor", function()
			if not Env.setclipboard then
				toast("Precisa de executor (setclipboard)", C.Warn)
				return
			end
			local link = "roblox://experiences/start?placeId=" .. game.PlaceId .. "&gameInstanceId=" .. game.JobId
			pcall(Env.setclipboard, link)
			toast("Link do servidor copiado", A)
		end },
	}
	for k, t in ipairs(TILES) do
		local b = make("TextButton", { LayoutOrder = k, Text = "", AutoButtonColor = false, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = grid }, { corner(16) })
		local bst = stroke(C.Stroke, 1, 0)
		bst.Parent = b
		local sc = make("UIScale", { Parent = b })
		local icon = make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = C.Surface:Lerp(A, 0.25), BorderSizePixel = 0, Parent = b }, { corner(8) })
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = A, BorderSizePixel = 0, Rotation = k * 22, Parent = icon }, { corner(k == 1 and "full" or 3) })
		text({ Text = t[1], Font = F.Heavy, TextSize = 16, Position = UDim2.fromOffset(52, 18), Size = UDim2.new(1, -64, 0, 20), Parent = b })
		text({ Text = t[2], TextSize = 12, TextColor3 = C.Sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 52), Size = UDim2.new(1, -32, 0, 32), Parent = b })
		b.MouseEnter:Connect(function()
			tween(bst, 0.2, { Color = A })
		end)
		b.MouseLeave:Connect(function()
			tween(bst, 0.25, { Color = C.Stroke })
			tween(sc, 0.2, { Scale = 1 })
		end)
		b.InputBegan:Connect(function(i)
			if isPress(i) then
				tween(sc, 0.1, { Scale = 0.96 }, EASE.Quad)
			end
		end)
		b.InputEnded:Connect(function(i)
			if isPress(i) then
				tween(sc, 0.4, { Scale = 1 }, EASE.Back)
			end
		end)
		b.Activated:Connect(t[3])
	end

	-- resultados da busca
	local rc = Ext.card(body, 3, 0, true)
	pad(18, 16, 18, 16).Parent = rc
	list(Enum.FillDirection.Vertical, 8).Parent = rc
	resultsCard = { kicker = Ext.kicker(rc, "MELHORES SERVIDORES", A, 1), frame = rc }
	resultsList = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = rc }, { list(Enum.FillDirection.Vertical, 6) })
	resultsEmpty = text({ LayoutOrder = 3, Text = "Toque em Menor ping ou Mais vazio para buscar", TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 20), Parent = rc })

	text({
		LayoutOrder = 4,
		Text = "A lista de servidores vem do próprio Roblox. O ping exibido é um valor estimado/em cache, não uma medição da sua conexão com aquele servidor. Ao trocar de servidor o painel abre sozinho de novo quando o executor permite.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
	})

	G.TabTick[G.TI.server] = function()
		gameL.Text = Ext.gameName ~= "" and Ext.gameName or T("Este jogo")
		jobL.Text = "ID: " .. (Ext.streamer and "••••••••" or (game.JobId ~= "" and string.sub(game.JobId, 1, 18) .. "…" or T("servidor de teste")))
		local ping = getPing()
		cols[1].Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		cols[2].Text = ping and (math.floor(ping + 0.5) .. " ms") or "—"
		local st, sc = Ext.stability()
		cols[3].Text, cols[3].TextColor3 = st, sc
		cols[4].Text = formatDuration(Workspace.DistributedGameTime)
		regionL.Text = (serverEstimate(ping))
	end
end)

--------------------------------------------------------------------------
-- ABA · VISUAL
--------------------------------------------------------------------------
G.SHOT_HOLDS = { 2, 3, 5 }
Ext.run(function()
	local tab, body = TABS[G.TI.visual], G.Bodies[G.TI.visual]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- prévia: céu conforme horário e estilo
	local preview = Ext.card(body, nextOrder(), 96)
	preview.BackgroundColor3 = C.White
	local previewGrad = make("UIGradient", { Rotation = 90, Parent = preview })
	local sun = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = C.Butter, BorderSizePixel = 0, Parent = preview }, { corner("full") })
	local hill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = C.Bg, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = preview }, { corner(16) })
	local previewL = text({ Text = "", Font = F.Bold, TextSize = 12, TextColor3 = C.Text, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 26), Parent = hill })
	local SKYCOL = {
		{ C.Peach, C.Blush }, { rgb(150, 196, 236), rgb(220, 236, 250) }, { C.Gold, C.Peach },
		{ C.Salmon, rgb(120, 90, 140) }, { rgb(24, 26, 44), rgb(60, 54, 90) },
	}
	local function paintPreview()
		local t = Active.vis_time and Ext.time or 2
		local cols = SKYCOL[t]
		local top, bottom = cols[1], cols[2]
		if Active.vis_sky then
			local SKYPREV = {
				{ rgb(120, 170, 230), rgb(210, 228, 245) }, { C.Salmon, C.Gold }, { rgb(90, 190, 220), rgb(200, 240, 235) },
				{ rgb(80, 150, 230), rgb(200, 225, 250) }, { rgb(20, 16, 40), rgb(90, 50, 110) },
			}
			top, bottom = SKYPREV[Ext.sky][1], SKYPREV[Ext.sky][2]
		end
		if Active.vis_shader then
			local sw = Ext.SHADERS[Ext.shader].swatch
			top = top:Lerp(sw[1], 0.3)
			bottom = bottom:Lerp(sw[2], 0.3)
		end
		previewGrad.Color = ColorSequence.new(top, bottom)
		local x = ({ 0.2, 0.5, 0.7, 0.85, 0.5 })[t]
		local y = ({ 40, 24, 38, 56, 30 })[t]
		tween(sun, 0.6, { Position = UDim2.new(x, 0, 0, y), BackgroundColor3 = t == 5 and C.Apricot or C.Butter })
		local parts = {}
		parts[#parts + 1] = Active.vis_time and T(Ext.TIMES[Ext.time].name) or T("Horário do jogo")
		if Active.vis_sky then
			parts[#parts + 1] = T(Ext.SKIES[Ext.sky].name)
		end
		if Active.vis_shader then
			parts[#parts + 1] = T(Ext.SHADERS[Ext.shader].name)
		end
		if Active.vis_fullbright then
			parts[#parts + 1] = "Fullbright"
		end
		previewL.Text = table.concat(parts, "  ·  ")
	end
	table.insert(G.Refreshers, paintPreview)

	local lastCat
	for _, opt in ipairs(G.VISUAL_OPTIONS) do
		if opt.cat == "CÂMERA" or opt.cat == "JOGADORES" or opt.cat == "SKIN" then
			-- essas opções ficam em EXPLOITS › Universal (sub-abas Câmera e Visual)
		elseif opt.locked then
			Ext.hidden["G.VISUAL_OPTIONS"] = (Ext.hidden["G.VISUAL_OPTIONS"] or 0) + 1
		else
			if opt.cat ~= lastCat then
				lastCat = opt.cat
				Section(body, nextOrder(), opt.cat, A)
			end
			optionRow(body, nextOrder(), opt, A, function(v)
				setOptions({ [opt.id] = v })
			end)
		end
	end

	-- galeria de visuais
	Section(body, nextOrder(), "GALERIA", A)
	local LOOK = { G.ById.vis_time, G.ById.vis_fullbright, G.ById.vis_sky, G.ById.vis_shader }
	local BUILTIN = {
		{ name = "Pôr do sol", cap = { on = { "vis_time", "vis_sky", "vis_shader" }, choices = { vis_time = 4, vis_sky = 2, vis_shader = 1 } } },
		{ name = "Noite neon", cap = { on = { "vis_time", "vis_sky", "vis_shader" }, choices = { vis_time = 5, vis_sky = 5, vis_shader = 4 } } },
		{ name = "Tropical", cap = { on = { "vis_time", "vis_sky", "vis_shader" }, choices = { vis_time = 3, vis_sky = 3, vis_shader = 2 } } },
		{ name = "Dia limpo", cap = { on = { "vis_time", "vis_sky", "vis_shader" }, choices = { vis_time = 2, vis_sky = 4, vis_shader = 2 } } },
		{ name = "Cinema", cap = { on = { "vis_time", "vis_shader" }, choices = { vis_time = 3, vis_shader = 3 } } },
	}
	local galleryWrap = make("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, {
		make("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 76), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function lookTile(k, look, custom)
		local b = make("TextButton", { LayoutOrder = k, Text = "", AutoButtonColor = false, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = galleryWrap }, { corner(14) })
		local bst = stroke(C.Stroke, 1, 0)
		bst.Parent = b
		local sc = make("UIScale", { Parent = b })
		-- amostra de cor do visual
		local ch = look.cap.choices or {}
		local t = ch.vis_time or 2
		local swatch = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = b }, { corner(12) })
		local c1, c2 = SKYCOL[t][1], SKYCOL[t][2]
		if ch.vis_shader and Ext.SHADERS[ch.vis_shader] then
			c1 = c1:Lerp(Ext.SHADERS[ch.vis_shader].swatch[1], 0.35)
		end
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(c1, c2), Parent = swatch })
		text({ Text = custom and look.name or T(look.name), Font = F.Bold, TextSize = 14, Position = UDim2.fromOffset(76, 18), Size = UDim2.new(1, -112, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
		text({ Text = custom and "Salvo por você" or "Visual pronto", TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(76, 38), Size = UDim2.new(1, -112, 0, 14), Parent = b })
		b.Activated:Connect(function()
			Ext.applyList(LOOK, look.cap)
			burst(b, UDim2.fromOffset(38, 38), 6, 30)
			toast(T("Visual") .. " " .. (custom and look.name or T(look.name)) .. " " .. T("aplicado"), A)
		end)
		b.MouseEnter:Connect(function()
			tween(bst, 0.2, { Color = A })
		end)
		b.MouseLeave:Connect(function()
			tween(bst, 0.25, { Color = C.Stroke })
		end)
		b.InputBegan:Connect(function(i)
			if isPress(i) then
				tween(sc, 0.1, { Scale = 0.96 }, EASE.Quad)
			end
		end)
		b.InputEnded:Connect(function(i)
			if isPress(i) then
				tween(sc, 0.4, { Scale = 1 }, EASE.Back)
			end
		end)
		if custom then
			local del = make("TextButton", { Text = "×", Font = F.Bold, TextSize = 18, TextColor3 = C.Dim, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(28, 28), Parent = b })
			del.Activated:Connect(function()
				for i2, g in ipairs(Ext.Gallery) do
					if g == look then
						table.remove(Ext.Gallery, i2)
						break
					end
				end
				Ext.rebuildGallery()
				scheduleSave()
				toast("Visual apagado da galeria", C.Sub)
			end)
		end
	end
	function Ext.rebuildGallery()
		for _, c in ipairs(galleryWrap:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for k, look in ipairs(BUILTIN) do
			lookTile(k, look, false)
		end
		for k, look in ipairs(Ext.Gallery) do
			if type(look) == "table" and type(look.cap) == "table" then
				lookTile(100 + k, look, true)
			end
		end
	end
	Ext.rebuildGallery()

	local saveRow = Row(body, nextOrder(), { title = "Salvar visual atual", desc = "Horário, céu, shader e fullbright", accent = A, rightWidth = 260, pressable = false })
	local nameBox = make("TextBox", {
		Text = "",
		PlaceholderText = T("Nome do visual"),
		PlaceholderColor3 = C.Dim,
		Font = F.Semi,
		TextSize = 13,
		TextColor3 = C.Text,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -112, 0.5, 0),
		Size = UDim2.fromOffset(140, 34),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = saveRow.frame,
	}, { corner(10), pad(10, 0, 10, 0) })
	Button(saveRow.frame, { text = "Salvar", style = "filled", accent = A, size = UDim2.fromOffset(88, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -16, 0.5, 0) }).Activated:Connect(function()
		local name = string.gsub(nameBox.Text, "^%s+", "")
		if name == "" then
			name = T("Meu visual") .. " " .. (#Ext.Gallery + 1)
		end
		table.insert(Ext.Gallery, { name = string.sub(name, 1, 24), cap = Ext.captureList(LOOK) })
		nameBox.Text = ""
		Ext.rebuildGallery()
		scheduleSave()
		toast(T("Visual salvo na galeria") .. ": " .. name, A)
	end)

	-- print limpa
	Section(body, nextOrder(), "MODO PRINT", A)
	text({
		LayoutOrder = nextOrder(),
		Text = "Segure o botão flutuante sem mover: tudo some por alguns segundos e você tira a print pelo celular.",
		TextSize = 12, TextColor3 = C.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 18), Parent = body,
	})
	local modeRow = Row(body, nextOrder(), { title = "Modo da print", desc = "Cinema liga gráficos no máximo e shader enquanto está escondido", accent = A, rightWidth = 200, pressable = false })
	Ext.shotModeSeg = Segmented(modeRow.frame, {
		items = { "Normal", "Cinema" },
		index = Prefs.shotMode,
		accent = A,
		size = UDim2.fromOffset(170, 32),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
		onChange = function(i)
			Prefs.shotMode = i
			scheduleSave()
		end,
	})
	local holdRow = Row(body, nextOrder(), { title = "Segurar o botão por", desc = "Tempo segurando até esconder tudo", accent = A, rightWidth = 150, pressable = false })
	Ext.shotHoldStepper = Stepper(holdRow.frame, {
		choices = { 1, 2, 3 },
		index = Prefs.shotHold,
		fmt = function(v)
			return G.SHOT_HOLDS[v] .. " s"
		end,
		onChange = function(v)
			Prefs.shotHold = v
			scheduleSave()
		end,
	}, A, 16)
	local hideRow = Row(body, nextOrder(), { title = "Esconder tudo por", desc = "Tempo para você tirar a print", accent = A, rightWidth = 150, pressable = false })
	Ext.shotHideStepper = Stepper(hideRow.frame, {
		choices = { 1, 2, 3 },
		index = Prefs.shotHide,
		fmt = function(v)
			return Ext.SHOT_HIDES[v] .. " s"
		end,
		onChange = function(v)
			Prefs.shotHide = v
			scheduleSave()
		end,
	}, A, 16)
	local nowRow = Row(body, nextOrder(), { title = "Esconder agora", desc = "Fecha o menu e esconde tudo; depois volta sozinho", accent = A, rightWidth = 140, pressable = false })
	Button(nowRow.frame, { text = "Esconder", style = "filled", accent = A, size = UDim2.fromOffset(112, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -16, 0.5, 0) }).Activated:Connect(function()
		if Ext.takeShot then
			Ext.takeShot()
		end
	end)
end)

--------------------------------------------------------------------------
-- ABA EXPLOITS · UNIVERSAL (sub-abas Visual, Movement e Câmera)
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.universal], G.Bodies[G.TI.universal]
	local page = G.Pages[G.TI.universal]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- a barra de sub-abas fica fixa em cima da lista; a lista desce para abrir espaço
	local barY = body.Position.Y.Offset
	body.Position = UDim2.fromOffset(0, barY + 50)
	body.Size = UDim2.new(1, 0, 1, -(barY + 50))

	-- cada sub-aba guarda as próprias linhas; trocar de sub-aba só mostra e esconde
	local lists = { {}, {}, {}, {} }
	local function collect(k, build)
		local before = {}
		for _, c in ipairs(body:GetChildren()) do
			before[c] = true
		end
		build()
		for _, c in ipairs(body:GetChildren()) do
			if not before[c] and c:IsA("GuiObject") then
				table.insert(lists[k], c)
			end
		end
	end
	local function buildCat(cat)
		local lastCat
		for _, opt in ipairs(G.VISUAL_OPTIONS) do
			if opt.cat == cat then
				if opt.locked then
					Ext.hidden["G.VISUAL_OPTIONS"] = (Ext.hidden["G.VISUAL_OPTIONS"] or 0) + 1
				else
					if opt.cat ~= lastCat then
						lastCat = opt.cat
						Section(body, nextOrder(), opt.cat, A)
					end
					optionRow(body, nextOrder(), opt, A, function(v)
						setOptions({ [opt.id] = v })
					end)
				end
			end
		end
	end

	-- VISUAL: ESP separado em Outline, Highlight, Box, Nametag e Lines, cada um com cor e opacidade
	collect(1, function()
		Ext.hlSteppers = {}
		for _, f in ipairs({ { "vis_team", "TEAM CHECK" }, { "vis_xray", "XRAY" } }) do
			Section(body, nextOrder(), f[2], A)
			optionRow(body, nextOrder(), G.ById[f[1]], A, function(v)
				setOptions({ [f[1]] = v })
			end)
		end
		for _, f in ipairs({
			{ "vis_outline", "o", "OUTLINE" }, { "vis_highlight", "f", "HIGHLIGHT" }, { "vis_box", "b", "BOX" },
			{ "vis_name", "n", "NAMETAG" }, { "vis_lines", "l", "LINES" },
		}) do
			local id, k = f[1], f[2]
			Section(body, nextOrder(), f[3], A)
			optionRow(body, nextOrder(), G.ById[id], A, function(v)
				setOptions({ [id] = v })
			end)
			local colorRow = Row(body, nextOrder(), { title = "Cor", desc = "Escolha a cor deste efeito", accent = A, rightWidth = 150, pressable = false })
			Ext.hlSteppers[k .. "Color"] = Stepper(colorRow.frame, {
				choices = { 1, 2, 3, 4, 5, 6, 7, 8 },
				index = Ext.hl[k .. "Color"],
				fmt = function(v)
					return T(Ext.HL_COLORS[v][1])
				end,
				onChange = function(v)
					Ext.hl[k .. "Color"] = v
					Ext.hlRestyle()
					scheduleSave()
				end,
			}, A, 16)
			local alphaRow = Row(body, nextOrder(), { title = "Opacidade", desc = "Quanto o efeito aparece", accent = A, rightWidth = 150, pressable = false })
			Ext.hlSteppers[k .. "Alpha"] = Stepper(alphaRow.frame, {
				choices = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 },
				index = Ext.hl[k .. "Alpha"],
				fmt = function(v)
					return math.floor(Ext.HL_ALPHA[v] * 100 + 0.5) .. "%"
				end,
				onChange = function(v)
					Ext.hl[k .. "Alpha"] = v
					Ext.hlRestyle()
					scheduleSave()
				end,
			}, A, 16)
		end
	end)

	-- MOVEMENT: WalkSpeed e Fly em caixas com controle deslizante; Infinite Jump e NoClip em caixas simples
	local function moveCard(id, icon, slider)
		local opt = G.ById[id]
		local card = Ext.toggleCard(body, nextOrder(), {
			title = opt.title,
			desc = opt.desc,
			accent = A,
			icon = icon,
			slider = slider,
			onToggle = function(v)
				local other = id == "mv_fly" and "mv_cfly" or (id == "mv_cfly" and "mv_fly" or nil)
				if v and other and Active[other] then
					setOptions({ [other] = false, [id] = true })
				else
					setOptions({ [id] = v })
				end
			end,
		})
		G.OptionRows[id] = card
		return card
	end
	local function sliderCfg(id, label, key, min, max)
		return {
			label = label,
			min = min,
			max = max,
			step = 1,
			value = Ext.mv[key],
			onChange = function(v)
				Ext.mv[key] = v
				local t, kind = statusOf(id)
				G.OptionRows[id].SetStatus(t, kindColor(kind, A))
			end,
		}
	end
	collect(2, function()
		Section(body, nextOrder(), "VELOCIDADE", A)
		moveCard("mv_speed", "zap", sliderCfg("mv_speed", "Quantia de boost", "speed", 16, 300))
		Section(body, nextOrder(), "VOO", A)
		moveCard("mv_fly", "plane", sliderCfg("mv_fly", "Fly speed", "flySpeed", 10, 300))
		moveCard("mv_cfly", "move", sliderCfg("mv_cfly", "CFly speed", "cflySpeed", 10, 300))
		Section(body, nextOrder(), "OUTROS", A)
		moveCard("mv_jump", "arrowup")
		moveCard("mv_noclip", "ghost")
	end)

	-- CÂMERA: FOV, câmera sem colisão e zoom
	collect(3, function()
		buildCat("CÂMERA")
	end)

	-- SKIN CHANGER: preview do seu avatar real à esquerda, Headless e Korblox à direita
	collect(4, function()
		Section(body, nextOrder(), "SKIN", A)
		local card = Ext.card(body, nextOrder(), 232)
		-- preview 3D. O boneco fica dentro de um WorldModel: fora do Workspace ou de um WorldModel as juntas e os
		-- acessórios do rig não montam e as peças ficam espalhadas (e a câmera só enquadra pontinhos)
		local vp = make("ViewportFrame", {
			Position = UDim2.fromOffset(14, 14),
			Size = UDim2.fromOffset(204, 204),
			BackgroundColor3 = C.Surface2,
			BorderSizePixel = 0,
			Ambient = Color3.fromRGB(190, 190, 190),
			LightColor = Color3.new(1, 1, 1),
			Parent = card,
		}, { corner(12) })
		local empty = text({ Text = "Carregando avatar...", TextSize = 12, TextColor3 = C.Dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = vp })
		local cam = make("Camera", { FieldOfView = 30, Parent = vp })
		vp.CurrentCamera = cam
		local wm = make("WorldModel", { Parent = vp })
		local model, center, angle, ver, dist = nil, Vector3.zero, 0, 0, 12
		local function shown()
			local o = vp
			while o and o ~= Gui do
				if o:IsA("GuiObject") and not o.Visible then
					return false
				end
				o = o.Parent
			end
			return o == Gui and Gui.Enabled
		end
		-- reserva se a API de avatar não responder: clona o personagem vivo, sem ferramentas
		local function fallbackRig()
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (hum and hum.Health > 0) then
				return nil
			end
			local was = char.Archivable
			char.Archivable = true
			local ok, clone = pcall(function()
				return char:Clone()
			end)
			char.Archivable = was
			if not (ok and clone) then
				return nil
			end
			for _, d in ipairs(clone:GetChildren()) do
				if d:IsA("Tool") or d:IsA("BackpackItem") then
					d:Destroy()
				end
			end
			return clone
		end
		-- enquadramento só pelas peças do corpo (R15 e R6): acessórios e peças extras do jogo não entram na caixa
		local BODY = {}
		for _, n in ipairs({ "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand",
			"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
			"RightUpperLeg", "RightLowerLeg", "RightFoot", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
			BODY[n] = true
		end
		local function bodyBox(rig)
			local lo, hi
			for _, p in ipairs(rig:GetChildren()) do
				if p:IsA("BasePart") and BODY[p.Name] then
					local h = p.Size * 0.5
					for _, sx in ipairs({ -1, 1 }) do
						for _, sy in ipairs({ -1, 1 }) do
							for _, sz in ipairs({ -1, 1 }) do
								local v = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
								lo = lo and lo:Min(v) or v
								hi = hi and hi:Max(v) or v
							end
						end
					end
				end
			end
			if lo and hi then
				return (lo + hi) * 0.5, hi - lo
			end
			return Vector3.zero, Vector3.zero
		end
		-- a câmera gira em volta do boneco parado; a luz acompanha a câmera para o rosto nunca ficar no escuro
		local function aim()
			local pos = center + Vector3.new(math.sin(angle) * dist, 0.4, -math.cos(angle) * dist)
			cam.CFrame = CFrame.lookAt(pos, center)
			vp.LightDirection = cam.CFrame.LookVector + Vector3.new(0, -0.3, 0)
		end
		-- só o HumanoidRootPart fica ancorado: o resto precisa da física do WorldModel para as juntas e acessórios montarem
		local function prepare(rig)
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Highlight") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.CanCollide = false
					pcall(function()
						d.LocalTransparencyModifier = 0
					end)
				end
			end
			local root = rig:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = true
				root.Transparency = 1
			end
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
		local function rebuild()
			ver += 1
			local my = ver
			task.spawn(function()
				task.wait(0.15)
				if my ~= ver or Destroyed then
					return
				end
				if not model then
					empty.Text = T("Carregando avatar...")
					empty.Visible = true
				end
				local src = "conta"
				local rig = Ext.skinRig()
				if not rig then
					src = "personagem"
					rig = fallbackRig()
				end
				if rig then
					-- espera malhas e texturas carregarem antes de mostrar
					local list = {}
					for _, d in ipairs(rig:GetDescendants()) do
						if d:IsA("MeshPart") or d:IsA("SpecialMesh") or d:IsA("Decal") or d:IsA("Texture")
							or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
							table.insert(list, d)
						end
					end
					local done = false
					task.spawn(function()
						pcall(function()
							game:GetService("ContentProvider"):PreloadAsync(list)
						end)
						done = true
					end)
					local t0 = os.clock()
					while not done and os.clock() - t0 < 8 do
						task.wait(0.1)
					end
				end
				if my ~= ver or Destroyed then
					if rig then
						rig:Destroy()
					end
					return
				end
				if not rig then
					if model then
						model:Destroy()
						model = nil
					end
					empty.Text = T("Avatar indisponível neste executor")
					empty.Visible = true
					return
				end
				prepare(rig)
				rig:PivotTo(CFrame.new())
				rig.Parent = wm
				-- espera a física montar juntas e acessórios; só mede o corpo quando ele tem altura de gente
				local size = Vector3.zero
				local c = center
				for i = 1, 40 do
					RunService.Heartbeat:Wait()
					c, size = bodyBox(rig)
					if i >= 5 and size.Y >= 2 then
						break
					end
				end
				if my ~= ver or Destroyed then
					rig:Destroy()
					return
				end
				if model then
					model:Destroy()
				end
				model = rig
				center = c
				dist = (math.max(size.Y, size.X) * 0.5) / math.tan(math.rad(cam.FieldOfView * 0.5)) * 1.15 + size.Z * 0.5
				angle = 0
				aim()
				empty.Visible = false
				warn(string.format("[Silly Optimizer] preview da skin: fonte=%s · caixa do corpo=%.1fx%.1fx%.1f", src, size.X, size.Y, size.Z))
			end)
		end
		Ext.skinRefresh = rebuild
		track(RunService.RenderStepped:Connect(function(dt)
			if model and shown() then
				angle += dt * 0.9
				aim()
			end
		end))
		rebuild()

		local side = make("Frame", {
			Position = UDim2.fromOffset(232, 14),
			Size = UDim2.new(1, -246, 1, -28),
			BackgroundTransparency = 1,
			Parent = card,
		}, { list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
		for i, id in ipairs({ "sk_headless", "sk_korblox" }) do
			optionRow(side, i, G.ById[id], A, function(v)
				setOptions({ [id] = v })
			end)
		end
	end)

	local function show(k)
		for j, list in ipairs(lists) do
			for _, f in ipairs(list) do
				f.Visible = j == k
			end
		end
	end
	local bar
	bar = Ext.subBar({
		items = {
			{ id = "visual", name = "Visual", glyph = "eye", pic = "eye" },
			{ id = "movement", name = "Movement", glyph = "move", pic = "move" },
			{ id = "camera", name = "Câmera", glyph = "camera", pic = "camera" },
			{ id = "skin", name = "Skin changer", glyph = "people", pic = "users" },
		},
		itemW = 138,
		accent = A,
		parent = page,
		position = UDim2.fromOffset(20, barY),
		visible = true,
		onChange = function(k)
			bar.Set(k)
			show(k)
		end,
	})
	show(1)
end)

--------------------------------------------------------------------------
-- ABA · ÁUDIO
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.audio], G.Bodies[G.TI.audio]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local audioUI = {}

	-- cartão do equalizador com barras animadas
	local eqCard = Ext.card(body, nextOrder(), 132)
	eqCard.BackgroundColor3 = C.Surface:Lerp(A, 0.05)
	text({ Text = "EQUALIZADOR", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(200, 14), Parent = eqCard })
	local eqName = text({ Text = "", Font = F.Heavy, TextSize = 20, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(0.5, -18, 0, 24), Parent = eqCard })
	local voiceL = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 60), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = eqCard })
	audioUI.eqStep = Stepper(eqCard, {
		choices = { 1, 2, 3, 4, 5 },
		index = Audio.eq,
		width = 150,
		fmt = function(v)
			return T(Audio.EQ[v].name)
		end,
		onChange = function(v)
			Audio.eq = v
			Audio.refresh()
			Hooks.changed()
			toast(T("Equalizador") .. ": " .. T(Audio.EQ[v].name), A)
		end,
	}, A, 0)
	audioUI.eqStep.frame.AnchorPoint = Vector2.new(0, 0)
	audioUI.eqStep.frame.Position = UDim2.fromOffset(18, 86)
	local barsHolder = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -18), Size = UDim2.fromOffset(170, 96), BackgroundTransparency = 1, Parent = eqCard })
	local bars = {}
	for k, lbl in ipairs({ "Graves", "Médios", "Agudos" }) do
		local x = (k - 1) * 58
		local trackF = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x, 1, -18), Size = UDim2.fromOffset(40, 74), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = barsHolder }, { corner(10) })
		local fill = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = A, BorderSizePixel = 0, Parent = trackF }, { corner(10) })
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(A:Lerp(C.White, 0.25), A), Parent = fill })
		text({ Text = lbl, Font = F.Bold, TextSize = 10, TextColor3 = C.Dim, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x - 6, 1, 0), Size = UDim2.fromOffset(52, 14), Parent = barsHolder })
		bars[k] = fill
	end
	local function paintEq(bounce)
		local preset = Audio.EQ[Audio.eq]
		local h = preset.bars or { 0.5, 0.5, 0.5 }
		for k, f in ipairs(bars) do
			if bounce then
				f.Size = UDim2.fromScale(1, 0.1)
			end
			tween(f, 0.6 + k * 0.08, { Size = UDim2.fromScale(1, h[k]) }, EASE.Back)
		end
		eqName.Text = T(preset.name)
		voiceL.Text = Audio.voiceCount > 0 and (Audio.voiceCount .. " " .. T("vozes no servidor")) or T("Sem voice novo neste servidor")
	end
	Ext.TabEnter = Ext.TabEnter or {}
	Ext.TabEnter[G.TI.audio] = function()
		Audio.applyVoice()
		paintEq(true)
	end

	-- mixer
	Section(body, nextOrder(), "MIXER", A)
	local LEVELS = { 0, 25, 50, 75, 100, 125, 150, 200 }
	local function levelIndex(m)
		local best, bi = 99, 5
		for i, v in ipairs(LEVELS) do
			if math.abs(v / 100 - m) < best then
				best, bi = math.abs(v / 100 - m), i
			end
		end
		return bi
	end
	local MIX = {
		{ "music", "Música", "Trilha sonora do jogo" },
		{ "effects", "Efeitos", "Sons de ação, objetos e personagens" },
		{ "ambient", "Ambiente", "Vento, chuva, natureza e fundo" },
		{ "ui", "Interface", "Cliques e sons de menu" },
		{ "voice", "Voz", "Voice chat dos outros (jogos com voice novo)" },
	}
	audioUI.mix = {}
	local function mixStatus(r, m)
		if m == 0 then
			r.SetStatus(T("Mudo"), C.Warn)
		elseif m == 1 then
			r.SetStatus(T("Original"), C.Dim)
		elseif m > 1 then
			r.SetStatus(T("Mais alto que o original"), A)
		else
			r.SetStatus(T("Mais baixo que o original"), A)
		end
		r.SetOn(m ~= 1)
	end
	for _, mx in ipairs(MIX) do
		local key = mx[1]
		local r = Row(body, nextOrder(), { title = mx[2], desc = mx[3], accent = A, status = true, rightWidth = 150, pressable = false })
		local st = Stepper(r.frame, {
			choices = LEVELS,
			index = levelIndex(Audio.mult[key]),
			fmt = function(v)
				return v .. "%"
			end,
			onChange = function(v)
				Audio.mult[key] = v / 100
				Audio.refresh()
				mixStatus(r, Audio.mult[key])
				Hooks.changed()
			end,
		}, A, 16)
		audioUI.mix[key] = { row = r, step = st }
		mixStatus(r, Audio.mult[key])
	end

	-- realces
	Section(body, nextOrder(), "REALCES", A)
	local BOOSTS = { 150, 200, 300 }
	local function boostRow(key, title, desc)
		local idx = 2
		local r
		r = SwitchRow(body, nextOrder(), {
			title = title,
			desc = desc,
			accent = A,
			status = true,
			initial = Audio.mult[key] > 1,
			stepper = {
				choices = BOOSTS,
				index = idx,
				fmt = function(v)
					return v .. "%"
				end,
				onChange = function(v, i)
					idx = i
					if r.switch.value then
						Audio.mult[key] = v / 100
						Audio.refresh()
						Hooks.changed()
					end
				end,
			},
			onToggle = function(v)
				Audio.mult[key] = v and BOOSTS[idx] / 100 or 1
				Audio.refresh()
				Hooks.changed()
				toast(T(title) .. " " .. T(v and "ligado" or "desligado"), v and A or C.Sub)
			end,
		})
		return r
	end
	audioUI.steps = boostRow("steps", "Realçar passos", "Ouça quem está chegando")
	audioUI.combat = boostRow("combat", "Realçar sons de combate", "Tiros, golpes e explosões mais altos")
	local savedMusic = 1
	audioUI.noMusic = SwitchRow(body, nextOrder(), {
		title = "Remover música",
		desc = "Tira só a trilha sonora, o resto continua",
		accent = A,
		status = true,
		initial = Audio.mult.music == 0,
		onToggle = function(v)
			if v then
				savedMusic = Audio.mult.music > 0 and Audio.mult.music or 1
				Audio.mult.music = 0
			else
				Audio.mult.music = savedMusic
			end
			Audio.refresh()
			Hooks.changed()
		end,
	})
	audioUI.limiter = SwitchRow(body, nextOrder(), {
		title = "Abafar sons muito altos",
		desc = "Evita estouros e sustos de volume",
		accent = A,
		status = true,
		initial = Audio.limiter,
		onToggle = function(v)
			Audio.limiter = v
			Audio.refresh()
			Hooks.changed()
		end,
	})

	text({
		LayoutOrder = nextOrder(),
		Text = "O Roblox não informa o tipo de cada som: passos, combate e música são identificados pelo nome e pelo lugar do som. Funciona na maioria dos jogos.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
	})

	-- sincroniza a aba com o estado (perfis, carregar, outras abas)
	function Ext.syncAudioUI()
		for key, m in pairs(audioUI.mix) do
			m.step.Set(levelIndex(Audio.mult[key]), true)
			mixStatus(m.row, Audio.mult[key])
		end
		audioUI.eqStep.Set(Audio.eq, true)
		audioUI.steps.Set(Audio.mult.steps > 1)
		audioUI.combat.Set(Audio.mult.combat > 1)
		audioUI.noMusic.Set(Audio.mult.music == 0)
		audioUI.limiter.Set(Audio.limiter)
		for _, r in ipairs({ audioUI.steps, audioUI.combat, audioUI.noMusic, audioUI.limiter }) do
			local on = r.switch.value
			r.SetStatus(T(on and "Ativo" or "Desligado"), on and A or C.Dim)
		end
		paintEq(false)
	end
	table.insert(G.Refreshers, Ext.syncAudioUI)
end)

--------------------------------------------------------------------------
-- ABA · PROTEÇÃO
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.protect], G.Bodies[G.TI.protect]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- escudo com estado geral
	local card = Ext.card(body, nextOrder(), 120)
	local shield = make("Frame", { Position = UDim2.fromOffset(22, 22), Size = UDim2.fromOffset(64, 76), BackgroundTransparency = 1, Parent = card })
	local rings = {}
	for k = 1, 2 do
		rings[k] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = A, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = shield }, { corner("full") })
	end
	local body_ = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Off, BorderSizePixel = 0, Parent = shield }, { corner(20) })
	local check1 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -8, 0.5, 6), Size = UDim2.fromOffset(5, 16), Rotation = -45, BackgroundColor3 = C.Bg, BorderSizePixel = 0, Parent = body_ }, { corner("full") })
	local check2 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 6, 0.5, 0), Size = UDim2.fromOffset(5, 30), Rotation = 40, BackgroundColor3 = C.Bg, BorderSizePixel = 0, Parent = body_ }, { corner("full") })
	local stateL = text({ Text = "", Font = F.Heavy, TextSize = 22, Position = UDim2.fromOffset(108, 26), Size = UDim2.new(1, -270, 0, 26), Parent = card })
	local countL = text({ Text = "", TextSize = 13, TextColor3 = C.Sub, Position = UDim2.fromOffset(108, 56), Size = UDim2.new(1, -270, 0, 16), Parent = card })
	local allBtn = Button(card, { text = "Ligar todas", style = "filled", accent = A, size = UDim2.fromOffset(136, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -18, 0.5, 0) })
	allBtn.Activated:Connect(function()
		local map = {}
		local anyOff = countActive(G.PROTECT_LIST) < #G.PROTECT_LIST
		for _, opt in ipairs(G.PROTECT_LIST) do
			map[opt.id] = anyOff
		end
		setOptions(map)
		toast(anyOff and "Todas as proteções ligadas" or "Proteções desligadas", anyOff and A or C.Sub)
	end)
	local pulses = {}
	local lastOn
	local function paint()
		local n = countActive(G.PROTECT_LIST)
		local on = n > 0
		stateL.Text = T(on and "Protegido" or "Sem proteção")
		countL.Text = n .. " " .. T("de") .. " " .. #G.PROTECT_LIST .. " " .. T("proteções ativas")
		allBtn.SetStyle(n < #G.PROTECT_LIST and "filled" or "tinted", n < #G.PROTECT_LIST and "Ligar todas" or "Desligar todas")
		if on ~= lastOn then
			lastOn = on
			tween(body_, 0.4, { BackgroundColor3 = on and A or C.Off })
			for _, t in ipairs(pulses) do
				t:Cancel()
			end
			table.clear(pulses)
			if on and not Prefs.reduceMotion then
				for k, r in ipairs(rings) do
					r.Size = UDim2.fromOffset(64, 64)
					r.BackgroundTransparency = 0.5
					local tw = TweenService:Create(r, TweenInfo.new(1.8, EASE.Quad, DIR.Out, -1, false, (k - 1) * 0.9), { Size = UDim2.fromOffset(112, 112), BackgroundTransparency = 1 })
					tw:Play()
					pulses[#pulses + 1] = tw
				end
			else
				for _, r in ipairs(rings) do
					r.BackgroundTransparency = 1
				end
			end
		end
	end
	table.insert(G.Refreshers, paint)
	Ext.TabEnter = Ext.TabEnter or {}
	Ext.TabEnter[G.TI.protect] = function()
		check1.Size = UDim2.fromOffset(5, 0)
		check2.Size = UDim2.fromOffset(5, 0)
		tween(check1, 0.3, { Size = UDim2.fromOffset(5, 16) }, EASE.Quad)
		task.delay(0.2, function()
			tween(check2, 0.35, { Size = UDim2.fromOffset(5, 30) }, EASE.Back)
		end)
	end

	local lastCat
	for _, opt in ipairs(G.PROTECT_LIST) do
		if opt.locked then
			Ext.hidden["G.PROTECT_LIST"] = (Ext.hidden["G.PROTECT_LIST"] or 0) + 1
		else
			local cat = opt.cat == "PRIVACIDADE" and "PRIVACIDADE" or "PROTEÇÃO"
			if cat ~= lastCat then
				lastCat = cat
				Section(body, nextOrder(), cat, A)
			end
			optionRow(body, nextOrder(), opt, A, function(v)
				setOptions({ [opt.id] = v })
			end)
		end
	end

	text({
		LayoutOrder = nextOrder(),
		Text = "Sobre anti-kick: bloquear o kick do próprio jogo é burlar a moderação, então não é feito aqui. O Reconectar sozinho te devolve ao jogo se você cair.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
	})
end)

--------------------------------------------------------------------------
-- SALVAR / CARREGAR
--------------------------------------------------------------------------
G.Loading = false
G.savePending = false

local function writeSave(forceRuntimeSnapshot, runtimeOnly)
	local data = {
		version = 4,
		prefs = table.clone(Prefs),
		remember = Prefs.remember,
		games = (function()
			local n = Ext.sessionPingN or 0
			if n > 0 and Ext.GKEY and type(Ext.Games) == "table" then
				local e = type(Ext.Games[Ext.GKEY]) == "table" and Ext.Games[Ext.GKEY] or {}
				Ext.Games[Ext.GKEY] = e
				local b = Ext.pingBase or { sum = 0, n = 0 }
				-- guarda só uma média “comprimida” para o arquivo não crescer
				local total, cnt = b.sum + (Ext.sessionPingSum or 0), b.n + n
				if cnt > 2000 then
					total, cnt = total / cnt * 2000, 2000
				end
				e.ping = { sum = total, n = cnt }
			end
			return Ext.Games
		end)(),
		profiles = Ext.Profiles,
		gallery = Ext.Gallery,
	}
	if Prefs.remember or forceRuntimeSnapshot == true then
		data.preset = State.preset and State.preset.id or nil
		data.options = {}
		for _, opt in ipairs(OPTIONS) do
			if Active[opt.id] then
				table.insert(data.options, opt.id)
			end
		end
		data.farm = {}
		for id in pairs(G.FarmIds) do
			data.farm[id] = Active[id] == true
		end
		data.movement = {}
		for _, opt in ipairs(G.MOVEMENT_OPTIONS or {}) do
			data.movement[opt.id] = Active[opt.id] == true
		end
		data.choices = {}
		for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.MOVEMENT_OPTIONS, G.NETWORK_OPTIONS }) do
			for _, opt in ipairs(l) do
				if opt.choices then
					data.choices[opt.id] = opt.choices[opt.choiceIndex]
				end
			end
		end
		data.overlays = G.OverlayOn
		data.hudPos = { Hud.Position.X.Offset, Hud.Position.Y.Offset }
		data.visual = Ext.captureList(G.VISUAL_OPTIONS)
		data.hl = Ext.hl
		data.audio = Audio.capture()
		data.protect = Ext.captureList(G.PROTECT_LIST)
		data.network = Ext.captureList(G.NETWORK_OPTIONS)
	end
	if Env.canSave and not (runtimeOnly == true and not Prefs.remember) then
		local ok, json = pcall(function()
			return HttpService:JSONEncode(data)
		end)
		if ok then pcall(Env.writefile, G.SAVE_FILE, json) end
	end
	return data
end

scheduleSave = function()
	if G.Loading or not Env.canSave or G.savePending then
		return
	end
	G.savePending = true
	task.delay(0.5, function()
		G.savePending = false
		if not Destroyed then
			writeSave()
		end
	end)
end

local function loadSave()
	local data = G.SaveData
	if type(data) ~= "table" or (not Prefs.remember and not G.RestartHydrate) then
		return
	end
	G.Loading = true
	if type(data.hl) == "table" then
		for k, v in pairs(data.hl) do
			if Ext.hl[k] ~= nil and type(v) == "number" then
				Ext.hl[k] = v
			end
		end
	end
	if type(data.overlays) == "table" then
		for id, v in pairs(data.overlays) do
			if G.OverlayOn[id] ~= nil then
				G.OverlayOn[id] = v == true
				G.OverlayRows[id].Set(v == true)
			end
		end
		G.HudControls.syncMaster()
	end
	if type(data.hudPos) == "table" and type(data.hudPos[1]) == "number" and type(data.hudPos[2]) == "number" then
		Hud.Position = UDim2.fromOffset(data.hudPos[1], data.hudPos[2])
	end
	local preset
	-- nomes antigos (antes da v6.4): extreme virou high, potato virou extreme
	if (tonumber(data.version) or 0) < 4 then
		if data.preset == "extreme" then
			data.preset = "high"
		elseif data.preset == "potato" then
			data.preset = "extreme"
		end
	end
	for _, p in ipairs(G.PRESETS) do
		if p.id == data.preset then
			preset = p
		end
	end
	if preset then
		applyPreset(preset)
	end
	-- O preset é restaurado para manter sua identificação, mas o mapa de opções
	-- salvo depois dele prevalece para preservar exatamente o estado ativo anterior.
	if type(data.options) == "table" then
		local map = {}
		for _, opt in ipairs(OPTIONS) do map[opt.id] = false end
		for _, id in ipairs(data.options) do
			if G.ById[id] and not G.FarmIds[id] and not G.ById[id].locked then
				map[id] = true
			end
		end
		setOptions(map)
	end
	-- Restaurar escolhas depois do preset impede que ele sobrescreva ajustes finos.
	if type(data.choices) == "table" then
		for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.MOVEMENT_OPTIONS, G.NETWORK_OPTIONS }) do
			for _, opt in ipairs(l) do
				local v = opt.choices and data.choices[opt.id]
				if v ~= nil then setChoice(opt, v) end
			end
		end
	end
	if type(data.farm) == "table" then
		local map = {}
		for id in pairs(G.FarmIds) do map[id] = data.farm[id] == true end
		setOptions(map)
	end
	if type(data.movement) == "table" then
		local map = {}
		for _, opt in ipairs(G.MOVEMENT_OPTIONS or {}) do map[opt.id] = data.movement[opt.id] == true end
		setOptions(map)
	end
	if type(data.visual) == "table" then
		Ext.applyList(G.VISUAL_OPTIONS, data.visual)
	end
	if type(data.protect) == "table" then
		Ext.applyList(G.PROTECT_LIST, data.protect)
	end
	if type(data.network) == "table" then
		Ext.applyList(G.NETWORK_OPTIONS, data.network)
	end
	if type(data.audio) == "table" then
		Audio.load(data.audio)
	end
	G.Loading = false
	G.RestartHydrate = false
end

--------------------------------------------------------------------------
-- ABRIR / FECHAR + BOTÃO FLUTUANTE
--------------------------------------------------------------------------
G.isOpen = false
G.openSerial = 0

local function fitWindow()
	local vp = viewportSize()
	local s = math.min(1, (vp.X - 24) / G.WIN_W, (vp.Y - 24) / G.WIN_H)
	G.FitScale.Scale = math.max(0.30, s)
end

local Fab = make("Frame", {
	Name = "Fab",
	Size = UDim2.fromOffset(56, 56),
	Position = UDim2.new(1, -76, 0.5, -28),
	BackgroundTransparency = 1,
	ZIndex = 6,
	Parent = Gui,
})
G.FabPop = make("UIScale", { Scale = 0, Parent = Fab })
local FabUI = {}
-- Botão flutuante: tile quadrado arredondado + símbolo Sparkles vetorial em PNG tintável.
-- A arte tem três brilhos em diagonal; o fundo, aro e glow são derivados do tema ativo.
local function fabThemeColors()
	if Prefs.theme == "charcoal" then
		return C.Text, C.Sub, C.Surface2, C.Peach
	elseif Prefs.theme == "glass" then
		return C.Peach, C.Gold, C.Bg:Lerp(C.Surface, 0.55), C.Coral
	elseif Prefs.theme == "rose" then
		return C.Blush, C.Pink, C.Surface2, C.Rose
	end
	return C.Salmon, C.Peach, C.Surface2, C.Gold
end

FabUI.ring = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = select(2, fabThemeColors()),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = Fab,
})
FabUI.ringCorner = corner(18)
FabUI.ringCorner.Parent = FabUI.ring

G.FabBtn = make("TextButton", {
	Name = "FabButton",
	Text = "",
	AutoButtonColor = false,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Surface2,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Parent = Fab,
})
FabUI.buttonCorner = corner(18)
FabUI.buttonCorner.Parent = G.FabBtn
FabUI.fillGrad = make("UIGradient", { Rotation = 135, Parent = G.FabBtn })
FabUI.outerGlow = stroke(select(2, fabThemeColors()), 7, 0.78)
FabUI.outerGlow.Parent = G.FabBtn
FabUI.stroke = stroke(C.White, 1.7, 0.12)
FabUI.stroke.Parent = G.FabBtn
FabUI.grad = make("UIGradient", { Rotation = 45, Color = G.BRAND, Parent = FabUI.stroke })

-- Duas camadas do mesmo atlas: a maior, translúcida, forma o halo; a frontal mantém o símbolo nítido.
FabUI.glow, FabUI.glowReady = Ext.icon(G.FabBtn, "fab_sparkles", 48, select(2, fabThemeColors()))
FabUI.mark, FabUI.markReady = Ext.icon(G.FabBtn, "fab_sparkles", 37, select(1, fabThemeColors()))
if FabUI.glow then
	FabUI.glow.Name = "FabSparklesGlow"
	FabUI.glow.ImageTransparency = 0.58
end
if FabUI.mark then
	FabUI.mark.Name = "FabSparklesMark"
end
-- Fallback só para ambientes sem carregamento de assets locais; o Delta usa o PNG aprovado.
if not FabUI.mark then
	FabUI.mark = sparkleShape(G.FabBtn, 24, select(1, fabThemeColors()))
	FabUI.mark.Position = UDim2.fromScale(0.5, 0.5)
end
if not FabUI.glow then
	FabUI.glow = sparkleShape(G.FabBtn, 29, select(2, fabThemeColors()))
	FabUI.glow.Position = UDim2.fromScale(0.5, 0.5)
	FabUI.glow.ZIndex = 1
end
FabUI.press = make("UIScale", { Parent = G.FabBtn })

G.FabBtn.MouseEnter:Connect(function()
	tween(FabUI.press, 0.2, { Scale = 1.06 })
end)
G.FabBtn.MouseLeave:Connect(function()
	tween(FabUI.press, 0.25, { Scale = 1 })
end)
G.FabBtn.InputBegan:Connect(function(i)
	if isPress(i) then
		tween(FabUI.press, 0.1, { Scale = 0.9 }, EASE.Quad)
	end
end)
G.FabBtn.InputEnded:Connect(function(i)
	if isPress(i) then
		tween(FabUI.press, 0.45, { Scale = 1 }, EASE.Back)
	end
end)

local function fabRipple()
	if Prefs.reduceMotion then
		return
	end
	FabUI.ring.Size = UDim2.fromScale(1, 1)
	FabUI.ring.BackgroundTransparency = 0.55
	TweenService:Create(FabUI.ring, TweenInfo.new(0.6, EASE.Quad), { Size = UDim2.fromScale(1.9, 1.9), BackgroundTransparency = 1 }):Play()
end

setOpen = function(v)
	if v == G.isOpen or Destroyed then
		return
	end
	G.isOpen = v
	syncLiquidGlass(v)
	if G.InputShield then G.InputShield.Visible = v end
	if G.SpectateOverlay then G.SpectateOverlay.Visible = G.SpectateActive == true and not v end
	G.openSerial += 1
	local my = G.openSerial
	fabRipple()
	local iconColor, glowColor = fabThemeColors()
	local activeColor = v and glowColor or iconColor
	for _, symbol in ipairs({ FabUI.glow, FabUI.mark }) do
		tween(symbol, 0.32, { Rotation = v and 7 or 0 }, EASE.Back)
		if symbol:IsA("ImageLabel") then
			tween(symbol, 0.32, { ImageColor3 = activeColor }, EASE.Back)
		else
			for _, part in ipairs(symbol:GetDescendants()) do
				if part:IsA("Frame") then tween(part, 0.32, { BackgroundColor3 = activeColor }, EASE.Back) end
			end
		end
	end
	tween(FabUI.grad, 0.6, { Rotation = v and 225 or 45 })
	if v then
		fitWindow()
		if not Root.Visible then
			G.AnimScale.Scale = 0.92
			G.Holder.Position = UDim2.fromOffset(0, 16)
		end
		Root.Visible = true
		-- A janela usa Frame opaco; somente escala e posição são animadas.
		tween(G.AnimScale, 0.5, { Scale = 1 }, EASE.Back)
		tween(G.Holder, 0.45, { Position = UDim2.new() })
		for _, s in ipairs(G.Shadows) do
			tween(s.frame, 0.35, { BackgroundTransparency = s.shown })
		end
		if Hooks.changed then
			Hooks.changed()
		end
		if G.TabTick[G.CurrentTab] then
			G.TabTick[G.CurrentTab]()
		end
		task.delay(0.05, function()
			clampInside(Root, 80)
		end)
	else
		-- Fecha com escala/posicao, sem alterar a opacidade do conteudo.
		tween(G.AnimScale, 0.2, { Scale = 0.95 }, EASE.Quad, DIR.In)
		tween(G.Holder, 0.2, { Position = UDim2.fromOffset(0, 10) }, EASE.Quad, DIR.In)
		for _, s in ipairs(G.Shadows) do
			tween(s.frame, 0.18, { BackgroundTransparency = 1 })
		end
		task.delay(Prefs.reduceMotion and 0 or 0.21, function()
			if G.openSerial == my and not G.isOpen and not Destroyed then
				Root.Visible = false
			end
		end)
	end
end
G.SetOpen = setOpen

local function snapFab(instant)
	local vp = viewportSize()
	local sz = G.FAB_SIZES and G.FAB_SIZES[Prefs.fabSize] or Fab.Size.X.Offset
	local p = Fab.Position
	local px = p.X.Scale * vp.X + p.X.Offset
	local py = p.Y.Scale * vp.Y + p.Y.Offset
	local x = (px + sz / 2) < vp.X / 2 and 14 or (vp.X - sz - 14)
	local y = math.clamp(py, G.TopInset + 8, math.max(G.TopInset + 8, vp.Y - sz - 14))
	if instant then
		Fab.Position = UDim2.fromOffset(x, y)
	else
		tween(Fab, 0.5, { Position = UDim2.fromOffset(x, y) }, EASE.Back)
	end
end
-- tela girou / mudou de tamanho: o botão volta para dentro
track(Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	task.defer(snapFab, true)
end))

-- círculo que enche enquanto você segura o botão (print limpa)
FabUI.charge = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0, 0),
	BackgroundColor3 = select(2, fabThemeColors()),
	BackgroundTransparency = 0.52,
	BorderSizePixel = 0,
	ZIndex = 0,
	Parent = G.FabBtn,
})
FabUI.chargeCorner = corner(18)
FabUI.chargeCorner.Parent = FabUI.charge

G.FAB_SIZES, G.FAB_ALPHA = { 46, 56, 66 }, { 1, 0.8, 0.6, 0.4 }
function Ext.applyFab()
	local sz = G.FAB_SIZES[Prefs.fabSize] or 56
	tween(Fab, 0.35, { Size = UDim2.fromOffset(sz, sz) }, EASE.Back)
	local radius = math.max(14, math.floor(sz * 0.30 + 0.5))
	local iconSize = math.floor(sz * 0.62 + 0.5)
	local glowSize = math.floor(sz * 0.83 + 0.5)
	local iconColor, glowColor, surfaceColor, rimColor = fabThemeColors()
	local a = G.FAB_ALPHA[Prefs.fabAlpha] or 1

	G.FabBtn.BackgroundColor3 = surfaceColor
	G.FabBtn.BackgroundTransparency = 1 - 0.96 * a
	FabUI.buttonCorner.CornerRadius = UDim.new(0, radius)
	FabUI.ringCorner.CornerRadius = UDim.new(0, radius)
	FabUI.chargeCorner.CornerRadius = UDim.new(0, radius)
	FabUI.ring.BackgroundColor3 = glowColor
	FabUI.charge.BackgroundColor3 = glowColor

	FabUI.fillGrad.Color = ColorSequence.new({
		CSK(0, surfaceColor:Lerp(glowColor, 0.13)),
		CSK(0.52, C.Surface:Lerp(iconColor, 0.08)),
		CSK(1, surfaceColor:Lerp(rimColor, 0.12)),
	})
	FabUI.fillGrad.Transparency = NumberSequence.new({ NSK(0, 0.12), NSK(0.5, 0.02), NSK(1, 0.14) })
	FabUI.outerGlow.Color = glowColor
	FabUI.outerGlow.Transparency = 1 - 0.25 * a
	FabUI.outerGlow.Thickness = math.max(4, sz * 0.105)
	FabUI.stroke.Color = rimColor
	FabUI.stroke.Transparency = 1 - 0.88 * a
	FabUI.grad.Color = G.BRAND

	FabUI.mark.Size = UDim2.fromOffset(iconSize, iconSize)
	FabUI.mark.Position = UDim2.fromScale(0.5, 0.5)
	FabUI.glow.Size = UDim2.fromOffset(glowSize, glowSize)
	FabUI.glow.Position = UDim2.fromScale(0.5, 0.5)
	if FabUI.mark:IsA("ImageLabel") then
		FabUI.mark.ImageColor3 = iconColor
		FabUI.mark.ImageTransparency = 1 - a
	else
		for _, part in ipairs(FabUI.mark:GetDescendants()) do
			if part:IsA("Frame") then part.BackgroundColor3 = iconColor; part.BackgroundTransparency = 1 - a end
		end
	end
	if FabUI.glow:IsA("ImageLabel") then
		FabUI.glow.ImageColor3 = glowColor
		FabUI.glow.ImageTransparency = 1 - (0.43 * a)
	else
		for _, part in ipairs(FabUI.glow:GetDescendants()) do
			if part:IsA("Frame") then part.BackgroundColor3 = glowColor; part.BackgroundTransparency = 1 - (0.43 * a) end
		end
	end
	FabUI.charge.BackgroundTransparency = 1 - (0.48 * a)
	task.delay(0.4, function()
		if not Destroyed then
			snapFab()
		end
	end)
end

local fabHold = { token = 0, fired = false }
G.FabBtn.InputBegan:Connect(function(i)
	if not isPress(i) or i.UserInputState ~= Enum.UserInputState.Begin then
		return
	end
	if i.UserInputType == Enum.UserInputType.Touch then
		task.defer(function()
			-- dedo que só passou por cima não conta
			if not startedInside(G.FabBtn, i) then
				fabHold.token += 1
			end
		end)
	end
	fabHold.token += 1
	local my = fabHold.token
	fabHold.fired = false
	local startPos = Fab.Position
	local dur = G.SHOT_HOLDS[Prefs.shotHold] or 5
	task.spawn(function()
		task.wait(0.4) -- toque rápido não mostra a carga
		if fabHold.token ~= my then
			return
		end
		FabUI.charge.Size = UDim2.fromScale(0, 0)
		local tw = TweenService:Create(FabUI.charge, TweenInfo.new(dur - 0.4, EASE.Linear), { Size = UDim2.fromScale(1, 1) })
		tw:Play()
		local t0 = os.clock()
		while fabHold.token == my and os.clock() - t0 < dur - 0.4 do
			if Fab.Position ~= startPos then
				fabHold.token += 1 -- arrastou: cancela
				break
			end
			task.wait()
		end
		tw:Cancel()
		FabUI.charge.Size = UDim2.fromScale(0, 0)
		if fabHold.token == my and not Destroyed then
			fabHold.fired = true
			if Ext.takeShot then
				Ext.takeShot()
			end
		end
	end)
end)
G.FabBtn.InputEnded:Connect(function(i)
	if isPress(i) and not fabHold.fired then
		fabHold.token += 1
	end
end)

makeDraggable(G.FabBtn, Fab, function(moved)
	if moved then
		snapFab()
	elseif fabHold.fired then
		fabHold.fired = false -- a print já foi tirada: não abre o menu
	else
		setOpen(not G.isOpen)
	end
end)

-- modo print: esconde menu, HUD e interfaces por alguns segundos para você tirar
-- a print pelo próprio celular/PC; depois volta tudo sozinho
function Ext.takeShot()
	if Ext.shotBusy then
		return
	end
	Ext.shotBusy = true
	task.spawn(function()
		local cinema = Prefs.shotMode == 2
		local secs = Ext.SHOT_HIDES[Prefs.shotHide] or 5
		local wasOpen = G.isOpen
		if wasOpen then
			setOpen(false)
			task.wait(0.25)
		end
		Gui.Enabled = false
		if G.BlackGui then
			G.BlackGui.Enabled = false
		end
		local coreTypes = {
			Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack,
			Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health,
		}
		local coreState = {}
		for _, t in ipairs(coreTypes) do
			pcall(function()
				coreState[t] = StarterGui:GetCoreGuiEnabled(t)
				StarterGui:SetCoreGuiEnabled(t, false)
			end)
		end
		pcall(function()
			StarterGui:SetCore("TopbarEnabled", false)
		end)
		local hidden = {}
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled and g ~= Gui then
					hidden[#hidden + 1] = g
					g.Enabled = false
				end
			end
		end
		local cin, snapshot, prevQ = {}, nil, nil
		if cinema then
			snapshot = Ext.captureTweaks(true)
			local all = {}
			for _, o in ipairs(OPTIONS) do
				all[o.id] = o.manualOnly and Active[o.id] == true or false
			end
			setOptions(all)
			pcall(function()
				prevQ = settings().Rendering.QualityLevel
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
			end)
			if not Active.vis_shader then
				Ext.makeShader(Ext.SHADERS[3], cin)
			end
		end
		task.wait(secs)
		for _, e in ipairs(cin) do
			pcall(function()
				e:Destroy()
			end)
		end
		if cinema then
			if prevQ then
				pcall(function()
					settings().Rendering.QualityLevel = prevQ
				end)
			end
			Ext.applyTweaks(snapshot, true)
		end
		for _, g in ipairs(hidden) do
			pcall(function()
				g.Enabled = true
			end)
		end
		for t, v in pairs(coreState) do
			pcall(function()
				StarterGui:SetCoreGuiEnabled(t, v)
			end)
		end
		pcall(function()
			StarterGui:SetCore("TopbarEnabled", true)
		end)
		if G.BlackGui then
			G.BlackGui.Enabled = true
		end
		Gui.Enabled = true
		Ext.shotBusy = false
		if wasOpen then
			setOpen(true)
		end
	end)
end
makeDraggable(G.DragStrip, Root, function(moved)
	if moved then
		clampInside(Root, 80)
	end
end)
makeDraggable(G.Brand, Root, function(moved)
	if moved then
		clampInside(Root, 80)
	end
end)

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local ok, key = pcall(function()
		return Enum.KeyCode[Prefs.keybind]
	end)
	if ok and input.KeyCode == key then
		setOpen(not G.isOpen)
	end
end))

track(Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fitWindow()
	task.defer(function()
		if Root.Visible then
			clampInside(Root, 80)
		end
		clampInside(Hud)
		snapFab()
	end)
end))

--------------------------------------------------------------------------
-- ABA 5 · CONFIGURAÇÕES
--------------------------------------------------------------------------
G.ConfigRows = {}
Ext.run(function()
	local tab, body = TABS[G.TI.config], G.Bodies[G.TI.config]
	local A = tab.accent
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	Section(body, nextOrder(), "GERAL", A)
	G.ConfigRows.remember = SwitchRow(body, nextOrder(), {
		title = "Lembrar minhas escolhas",
		desc = Env.canSave and "Reaplica presets, ajustes, farm e HUD ao executar de novo"
			or "Indisponível: precisa de executor (writefile)",
		accent = A,
		initial = Prefs.remember,
		locked = not Env.canSave,
		onLocked = function()
			toast("Precisa de executor com writefile", C.Warn)
		end,
		onToggle = function(v)
			Prefs.remember = v
			scheduleSave()
			toast(v and "Suas escolhas serão lembradas" or "Escolhas não serão mais lembradas", v and A or C.Sub)
		end,
	})
	G.ConfigRows.openOnStart = SwitchRow(body, nextOrder(), {
		title = "Abrir o menu ao iniciar",
		desc = "Mostra esta janela logo depois do carregamento",
		accent = A,
		initial = Prefs.openOnStart,
		onToggle = function(v)
			Prefs.openOnStart = v
			scheduleSave()
		end,
	})
	local langRow = Row(body, nextOrder(), {
		title = "Idioma",
		desc = "Muda na próxima vez que você executar o script",
		accent = A,
		rightWidth = 200,
		pressable = false,
	})
	G.ConfigRows.lang = Segmented(langRow.frame, {
		items = { "Português", "English" },
		index = Prefs.lang == "en" and 2 or 1,
		accent = A,
		size = UDim2.fromOffset(180, 32),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
		onChange = function(i)
			Prefs.lang = i == 2 and "en" or "pt"
			scheduleSave()
			toast(i == 2 and "Language changes the next time you run the script" or "O idioma muda na próxima execução", A)
		end,
	})
	G.ConfigRows.notify = SwitchRow(body, nextOrder(), {
		title = "Notificações",
		desc = "Avisos no topo da tela ao salvar e aplicar (erros sempre aparecem)",
		accent = A,
		initial = Prefs.notify,
		onToggle = function(v)
			Prefs.notify = v
			scheduleSave()
		end,
	})
	G.ConfigRows.reduceMotion = SwitchRow(body, nextOrder(), {
		title = "Reduzir animações",
		desc = "Troca transições por mudanças instantâneas",
		accent = A,
		initial = Prefs.reduceMotion,
		onToggle = function(v)
			Prefs.reduceMotion = v
			scheduleSave()
		end,
	})
	local keyRow = Row(body, nextOrder(), {
		title = "Atalho do teclado",
		desc = Env.touch and "No celular, use o botão flutuante" or "Tecla que abre e fecha o menu",
		accent = A,
		rightWidth = 160,
		pressable = false,
	})
	local keyIndex = table.find(G.KEY_LIST, Prefs.keybind) or 1
	G.ConfigRows.key = Stepper(keyRow.frame, {
		choices = G.KEY_LIST,
		index = keyIndex,
		width = 132,
		fmt = function(v)
			return G.KEY_NAMES[v] or v
		end,
		onChange = function(v)
			Prefs.keybind = v
			refreshKeyCap()
			scheduleSave()
		end,
	}, A, 16)
	keyRow.frame.Visible = not Env.touch -- no celular não existe teclado

	Section(body, nextOrder(), "COMPATIBILIDADE", A)
	local function infoRow(title, desc, ok, label)
		local r = Row(body, nextOrder(), { title = title, desc = desc, accent = A, rightWidth = 150, pressable = false })
		Pill(r.frame, label or (ok and "Disponível" or "Indisponível"), ok and C.Good or C.Dim, 16)
	end
	local envName = Env.studio and "Roblox Studio" or Env.executor or ((Env.setfpscap or Env.writefile) and "Executor" or "Cliente")
	infoRow("Ambiente de execução", "Onde o Silly Optimizer está rodando", true, envName)
	infoRow("Limitar FPS", "Função setfpscap do executor", Env.setfpscap ~= nil)
	infoRow("Salvar escolhas", "Funções writefile e readfile", Env.canSave)
	infoRow("Interface protegida", "gethui esconde o menu de outros scripts", Env.gethui ~= nil)
	infoRow("Ajustes por FFlag", "Função setfflag (rede, FPS e avançados)", Env.setfflag ~= nil)
	infoRow("Propriedades escondidas", "Função sethiddenproperty", Env.sethiddenproperty ~= nil)
	infoRow("Ícones desenhados", "Função getcustomasset", Env.getcustomasset ~= nil)

	local repRow = Row(body, nextOrder(), { title = "Relatório de erros", desc = "Copia o que não funcionou para você me mandar", accent = A, rightWidth = 130, pressable = false })
	Button(repRow.frame, { text = "Copiar", style = "tinted", accent = A, size = UDim2.fromOffset(100, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -16, 0.5, 0) }).Activated:Connect(function()
		local lines = { "Silly Optimizer v" .. VERSION .. " · " .. tostring(Env.executor or (Env.studio and "Studio" or "?")) .. " · place " .. tostring(game.PlaceId) }
		local fns = {}
		for _, k in ipairs({ "setfpscap", "writefile", "gethui", "setfflag", "getfflag", "sethiddenproperty", "getcustomasset", "setclipboard" }) do
			fns[#fns + 1] = k .. "=" .. (Env[k] and "sim" or "não")
		end
		lines[#lines + 1] = table.concat(fns, " ")
		local okId, idn = pcall(function()
			local f = asFn(getthreadidentity, "getthreadidentity") or asFn(getidentity, "getidentity")
			return f and f()
		end)
		lines[#lines + 1] = "identity=" .. tostring(okId and idn or "?")
		local hid = {}
		for k, v in pairs(Ext.hidden) do
			hid[#hid + 1] = k .. ":" .. v
		end
		lines[#lines + 1] = "escondidas " .. table.concat(hid, " ")
		for id, e in pairs(Ext.errLog or {}) do
			lines[#lines + 1] = id .. " -> " .. e
		end
		for id, st in pairs(G.Stat) do
			if Active[id] and (st.failed or 0) > 0 then
				lines[#lines + 1] = id .. " -> " .. st.failed .. " falhas" .. (st.why and (" (" .. tostring(st.why) .. ")") or "")
			end
		end
		local txt = table.concat(lines, "\n")
		if Env.setclipboard and pcall(Env.setclipboard, txt) then
			toast(T("Relatório copiado"), A)
		else
			warn(txt)
			toast(T("Sem setclipboard · relatório no console (F9)"), C.Warn)
		end
	end)

	Section(body, nextOrder(), "SISTEMA", A)
	local logRow = Row(body, nextOrder(), {
		title = "Novidades da versão",
		desc = "Veja o que mudou na v" .. VERSION,
		accent = A,
		rightWidth = 140,
		pressable = false,
	})
	Button(logRow.frame, {
		text = "Ver novidades",
		style = "tinted",
		accent = A,
		size = UDim2.fromOffset(120, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	}).Activated:Connect(function()
		if Ext.openChangelog then
			Ext.openChangelog()
		end
	end)
	local resetRow = Row(body, nextOrder(), {
		title = "Restaurar tudo",
		desc = "Desliga presets, ajustes, farm, visual, áudio e proteções",
		accent = A,
		rightWidth = 140,
		pressable = false,
	})
	Button(resetRow.frame, {
		text = "Restaurar",
		style = "ghost",
		size = UDim2.fromOffset(110, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	}).Activated:Connect(function()
		Ext.restoreEverything()
		toast("Tudo restaurado", C.Sub)
	end)

	-- reset de fábrica: apaga o que foi salvo e volta tudo ao padrão
	local factoryRow = Row(body, nextOrder(), {
		title = "Reset de fábrica",
		desc = "Apaga perfis, presets por jogo, galeria e preferências",
		accent = C.Warn,
		rightWidth = 140,
		pressable = false,
	})
	local factoryArmed = 0
	local factoryBtn = Button(factoryRow.frame, {
		text = "Resetar",
		style = "danger",
		size = UDim2.fromOffset(110, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	})
	factoryBtn.Activated:Connect(function()
		if factoryArmed == 0 then
			factoryArmed += 1
			local my = factoryArmed
			factoryBtn.SetStyle("dangerFilled", "Confirmar")
			task.delay(3, function()
				if factoryArmed == my and not Destroyed then
					factoryArmed = 0
					factoryBtn.SetStyle("danger", "Resetar")
				end
			end)
			return
		end
		factoryArmed = 0
		factoryBtn.SetStyle("danger", "Resetar")
		Ext.restoreEverything()
		table.clear(Ext.Profiles)
		table.clear(Ext.Games)
		table.clear(Ext.Gallery)
		local defaults = {
			remember = false, openOnStart = true, reduceMotion = false, keybind = "RightShift",
			hudVisible = true, hudLayout = 1, hudSize = 2, notify = true, fabSize = 2, fabAlpha = 1,
			shotMode = 1, shotHold = 3, shotHide = 2,
		}
		for k, v in pairs(defaults) do
			Prefs[k] = v
		end
		table.clear(Prefs.hiddenPresets)
		for k, o in pairs(G.OverlayOn) do
			G.OverlayOn[k] = k == "fps" or k == "ping"
			G.OverlayRows[k].Set(G.OverlayOn[k])
		end
		G.HudControls.syncMaster()
		if Env.delfile then
			pcall(Env.delfile, G.SAVE_FILE)
		end
		if Ext.applyPrefsToUI then
			Ext.applyPrefsToUI()
		end
		if Ext.rebuildGallery then
			Ext.rebuildGallery()
		end
		Hooks.changed()
		toast("Reset de fábrica concluído", C.Sub)
	end)
	local closeRow = Row(body, nextOrder(), {
		title = "Fechar o Silly Optimizer",
		desc = "Devolve tudo ao normal e remove o menu da tela",
		accent = C.Warn,
		rightWidth = 140,
		pressable = false,
	})
	local confirmArmed = 0
	local closeBtn = Button(closeRow.frame, {
		text = "Fechar",
		style = "danger",
		size = UDim2.fromOffset(110, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	})
	closeBtn.Activated:Connect(function()
		if confirmArmed > 0 then
			if destroyAll then
				destroyAll()
			end
			return
		end
		confirmArmed += 1
		local my = confirmArmed
		closeBtn.SetStyle("dangerFilled", "Confirmar")
		task.delay(3, function()
			if confirmArmed == my and not Destroyed then
				confirmArmed = 0
				closeBtn.SetStyle("danger", "Fechar")
			end
		end)
	end)

	text({
		LayoutOrder = nextOrder(),
		Text = "Silly Optimizer v" .. VERSION .. " · leve no celular e no PC",
		TextSize = 11,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 36),
		Parent = body,
	})
end)

local function applyPrefsToUI()
	G.ConfigRows.remember.Set(Prefs.remember)
	G.ConfigRows.openOnStart.Set(Prefs.openOnStart)
	G.ConfigRows.reduceMotion.Set(Prefs.reduceMotion)
	G.ConfigRows.notify.Set(Prefs.notify)
	G.ConfigRows.lang.Set(Prefs.lang == "en" and 2 or 1, true)
	G.ConfigRows.key.Set(table.find(G.KEY_LIST, Prefs.keybind) or 1, true)
	G.HudControls.visible.Set(Prefs.hudVisible)
	G.HudControls.layout.Set(Prefs.hudLayout, true)
	G.HudControls.size.Set(Prefs.hudSize, true)
	Ext.shotModeSeg.Set(Prefs.shotMode, true)
	Ext.shotHoldStepper.Set(Prefs.shotHold, true)
	if Ext.shotHideStepper then
		Ext.shotHideStepper.Set(Prefs.shotHide, true)
	end
	for k, st in pairs(Ext.hlSteppers) do
		st.Set(Ext.hl[k], true)
	end
	refreshKeyCap()
	applyHudPrefs()
	Ext.applyFab()
	if Ext.syncAudioUI then
		Ext.syncAudioUI()
	end
end
Ext.applyPrefsToUI = applyPrefsToUI

-- desliga tudo de todas as abas (Restaurar tudo / Reset de fábrica)
function Ext.restoreEverything()
	local map = {}
	for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.MOVEMENT_OPTIONS, G.PROTECT_LIST, G.NETWORK_OPTIONS }) do
		for _, opt in ipairs(l) do
			map[opt.id] = false
		end
	end
	State.preset = nil
	setOptions(map)
	for k in pairs(Audio.mult) do
		Audio.mult[k] = 1
	end
	Audio.limiter, Audio.eq = false, 1
	Audio.refresh()
	if Ext.syncAudioUI then
		Ext.syncAudioUI()
	end
	Hooks.changed()
end

--------------------------------------------------------------------------
-- ATUALIZAÇÃO GERAL
--------------------------------------------------------------------------
local function refreshBadges()
	local nOpt = countActive(OPTIONS)
	local nVis, nExp = 0, 0
	for _, opt in ipairs(G.VISUAL_OPTIONS) do
		if Active[opt.id] then
			if opt.cat == "CÂMERA" or opt.cat == "JOGADORES" or opt.cat == "SKIN" then
				nExp += 1
			else
				nVis += 1
			end
		end
	end
	nExp += countActive(G.MOVEMENT_OPTIONS)
	local nPro = countActive(G.PROTECT_LIST)
	local nNet = countActive(G.NETWORK_OPTIONS)
	local audioOn = Audio.needed() or Audio.mult.voice ~= 1
	local optimize = State.preset and State.preset.name or (nOpt > 0 and tostring(nOpt) or "")
	if G.FarmSince then
		optimize = optimize ~= "" and (optimize .. " · Farm") or "Farm"
	end
	if nNet > 0 then
		optimize = optimize ~= "" and (optimize .. " · " .. nNet .. " rede") or (nNet .. " rede")
	end
	local values = {
		optimize = optimize,
		visual = nVis > 0 and tostring(nVis) or "",
		custom = nExp > 0 and tostring(nExp) or "",
		audio = audioOn and "ON" or "",
		server = (Ext.friendsInGame or 0) > 0 and tostring(Ext.friendsInGame) or "",
		protect = nPro > 0 and tostring(nPro) or "",
	}
	for gi, ui in ipairs(G.MainUI) do
		local v = values[GROUPS[gi].id] or ""
		if ui.badgeText.Text ~= v then
			ui.badgeText.Text = v
		end
		local hasBadge = v ~= ""
		ui.badge.Visible = hasBadge
		local labelX = ui.labelX or (50 + 42)
		local labelWidthOffset = ui.labelWidthOffset or -(labelX + 8)
		if hasBadge then
			-- Reutiliza a posição calculada junto ao tile; o texto nunca invade a área do ícone.
			ui.label.Position = UDim2.fromOffset(labelX, 1)
			ui.label.Size = UDim2.new(1, labelWidthOffset, 0, 20)
			ui.badge.Position = UDim2.fromOffset(labelX, G.TAB_H - 12)
			ui.badge.AnchorPoint = Vector2.new(0, 0.5)
			ui.badge.BackgroundColor3 = C.Surface:Lerp(GROUPS[gi].accent, 0.16)
		else
			ui.label.Position = UDim2.fromOffset(labelX, 0)
			ui.label.Size = UDim2.new(1, labelWidthOffset, 1, 0)
		end
	end
end

Hooks.changed = function()
	if Destroyed then
		return
	end
	syncRows()
	refreshBadges()
	for _, f in ipairs(G.Refreshers) do
		f()
	end
	scheduleSave()
end

local function Tick()
	if Destroyed then
		return
	end
	-- amostras de ping para a estabilidade do servidor
	local ping = getPing()
	if ping then
		Ext.sessionPingSum = (Ext.sessionPingSum or 0) + ping
		Ext.sessionPingN = (Ext.sessionPingN or 0) + 1
		table.insert(Ext.pings, ping)
		if #Ext.pings > 24 then
			table.remove(Ext.pings, 1)
		end
	end
	if Ext.homeSpin then
		local spin = G.isOpen and G.CurrentTab == G.TI.home and not Prefs.reduceMotion
		if spin ~= Ext.homeSpinning then
			Ext.homeSpinning = spin
			if spin then
				Ext.homeSpin:Play()
			else
				Ext.homeSpin:Pause()
			end
		end
	end
	if Hud.Visible then
		updateHud()
	end
	if G.isOpen then
		syncRows()
		if G.TabTick[G.CurrentTab] then
			G.TabTick[G.CurrentTab]()
		end
	end
end

Ext.run(function()
	local acc, frames = 0, 0
	track(RunService.RenderStepped:Connect(function(dt)
		acc += dt
		frames += 1
		if acc >= 0.5 then
			G.fpsValue = frames / acc
			G.frameMs = acc / frames * 1000
			acc, frames = 0, 0
			Tick()
		end
	end))
end)

--------------------------------------------------------------------------
-- JANELAS SOBREPOSTAS: painel rápido (engrenagem) e novidades
--------------------------------------------------------------------------
-- base comum: fundo escurecido + cartão que aparece com escala
function Ext.modal(w, h, accent)
	local overlay = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Black,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 45,
		Parent = Gui,
	})
	local card = make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = C.Bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = overlay,
	}, { corner(22), stroke(C.Stroke, 1, 0) })
	-- bloqueia o clique de "fechar" dentro do cartão
	make("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = card })
	local fit = make("UIScale", { Parent = card })
	make("Frame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = card }, {
		make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.84, 1) }),
	})
	local api = { overlay = overlay, card = card, open = false }
	function api.Show()
		local vp = viewportSize()
		local target = math.max(0.5, math.min(1, (vp.X - 24) / w, (vp.Y - 24) / h))
		api.open = true
		overlay.Visible = true
		tween(overlay, 0.25, { BackgroundTransparency = 0.45 })
		tween(card, 0.25, { GroupTransparency = 0 })
		card.Position = UDim2.new(0.5, 0, 0.5, 18)
		tween(card, 0.45, { Position = UDim2.fromScale(0.5, 0.5) }, EASE.Back)
		fit.Scale = target * 0.94
		tween(fit, 0.45, { Scale = target }, EASE.Back)
	end
	function api.Hide()
		api.open = false
		tween(overlay, 0.2, { BackgroundTransparency = 1 })
		tween(card, 0.18, { GroupTransparency = 1 })
		task.delay(Prefs.reduceMotion and 0 or 0.2, function()
			if not api.open then
				overlay.Visible = false
			end
		end)
	end
	overlay.Activated:Connect(api.Hide)
	-- botão fechar
	local close = make("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner("full") })
	for _, rot in ipairs({ 45, -45 }) do
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 2), Rotation = rot, BackgroundColor3 = C.Sub, BorderSizePixel = 0, Parent = close }, { corner("full") })
	end
	close.Activated:Connect(api.Hide)
	return api
end

-- NOVIDADES -------------------------------------------------------------------
Ext.run(function()
	-- O changelog possui estado próprio: não depende de variáveis de outras páginas.
	local o = 0
	local items = {}
	local m = Ext.modal(520, 430, C.Coral)
	text({
		Text = "NOVIDADES",
		Font = F.Bold,
		TextSize = 19,
		TextColor3 = C.Text,
		Position = UDim2.fromOffset(22, 18),
		Size = UDim2.new(1, -70, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = m.card,
	})
	text({
		Text = "O que mudou no Silly Optimizer",
		Font = F.Medium,
		TextSize = 12,
		TextColor3 = C.Sub,
		Position = UDim2.fromOffset(22, 47),
		Size = UDim2.new(1, -44, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = m.card,
	})
	local scroll = make("ScrollingFrame", {
		Name = "ChangelogList",
		Position = UDim2.fromOffset(20, 78),
		Size = UDim2.new(1, -40, 1, -142),
		BackgroundColor3 = C.Surface,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Dim,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = m.card,
	}, { corner(12), stroke(C.Stroke, 1, 0) })
	make("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = scroll,
	})
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 7),
		Parent = scroll,
	})
	local CHANGELOG = {
		{ v = "1.2", items = {
			"Patch visual: quatro ícones exclusivos para a barra de Desempenho — Presets com grade e Sparkle, Ajustes com sliders e Sparkle, Rede com Wi-Fi e Farm com broto; símbolos tintáveis pelo tema adicionados ao atlas compartilhado",
			"Patch visual: botão flutuante redesenhado com três Sparkles arredondados em diagonal, tile quadrado com cantos suaves, glow interno e cores adaptadas aos quatro temas",
			"Ícones de Desempenho, Visual, Áudio, Servidor, Proteção e Scripts substituídos pelos seis pictogramas aprovados, em tiles quadrados arredondados e tintáveis pelos temas",
			"Sub-abas horizontais agora reservam a altura real dos botões mais uma margem inferior, sem encobrir a faixa colorida dos títulos",
			"Cabeçalhos e conteúdo das páginas com sub-abas começam alinhados abaixo da navegação, tanto no PC quanto no celular",
			"Altura, posição e espaçamento das barras horizontais passaram a usar medidas compartilhadas para evitar divergência entre páginas",
			"Tema Clássico ficou um pouco mais escuro: fundo, lateral, superfícies, cartões e contornos ajustados sem alterar Carvão ou Liquid Glass",
			"Créditos dos ícones laterais: UIcons by Flaticon — https://www.flaticon.com/uicons",
		} },
		{ v = "1.1", items = {
			"Cabeçalhos de todas as páginas, exceto Home, voltaram à faixa colorida original em largura total, sem cartão separado",
			"Motivos decorativos originais restaurados; a aba Murder voltou a exibir a faca no título",
			"Home nova preservada; Players, Temas e Configurações receberam cabeçalhos posicionados abaixo das barras de navegação",
			"A ação Restaurar padrão continua disponível em Presets e o motivo decorativo da página não é mais ocultado",
			"Cabeçalho compartilhado por uma única função e atribuição global acidental sem uso removida",
			"Histórico de versões anterior à 1.0 restaurado neste changelog",
		} },
		{ v = "1.0", items = {
			"Nova etapa do Silly Optimizer: versão 1.0",
			"Métricas da página Presets voltaram ao formato de barras verticais inspirado na aba Rede",
			"Família tipográfica Builder Sans restaurada, com fallback compatível",
			"Tema Clássico ajustado para grafite neutro e melhor contraste",
		} },
		{ v = "9.5", items = {
			"Presets gráficos, presets salvos por jogo e perfis gerados não alteram Esconder acessórios dos outros nem Pausar animações dos outros; os dois controles ficam sob decisão manual em Ajustes",
			"Ajustes agora mostra todas as 32 opções cadastradas; recursos sem suporte aparecem desabilitados e identificados, em vez de desaparecerem",
			"Contadores e barra de progresso usam apenas o total disponível neste executor e informam separadamente quantas opções estão sem suporte",
			"Seletores de valor de opções incompatíveis também ficam bloqueados, evitando alterações em controles que não podem ser aplicados",
		} },
		{ v = "9.4", items = {
			"Ícones dos cartões de Otimizações ativas e Rede agora ficam centralizados dentro das caixas e maiores",
			"Selo ATIVO dos presets movido para o canto superior direito, sem cobrir a descrição; indicador redundante removido",
			"Ação Restaurar padrão removida do rodapé e disponibilizada como botão compacto no canto superior direito do cabeçalho Presets",
		} },
		{ v = "9.2", items = {
			"Gráfico de FPS separado do Tick geral: renderização da curva acompanha cada frame enquanto a página Presets está aberta",
			"Amostras derivadas do frame-time real com suavização temporal, sem limitar leituras baixas ou fabricar FPS",
			"Curva contínua com interpolação, segmentos sobrepostos e extremidade destacada para eliminar aparência pontilhada e cortes",
			"Deslocamento horizontal contínuo entre amostras e escala vertical suavizada para evitar saltos visuais",
		} },
		{ v = "9.1", items = {
			"Página Presets reorganizada em três blocos: comparação Antes/Agora, grade de presets 2x2 e benchmark do jogo",
			"Métrica compara o FPS de referência do benchmark com o FPS atual; a curva contínua usa amostras reais feitas enquanto a aba está aberta",
			"Removida a repetição de Competitivo e Desempenho do painel de métricas; os perfis para aplicar agora ficam dentro do benchmark",
			"Soft, Medium, High e Extreme usam as ilustrações flat da referência aprovada, sem ícones 3D",
			"Benchmark mantém iniciar, cancelar, salvar, aplicar perfis e definir automação ao entrar no jogo",
			"Ajustes e Rede continuam com suas páginas e funcionalidades próprias",
		} },
		{ v = "9.0", items = {
			"A página Presets recebeu um comparativo próprio de FPS: estado original, perfil Competitivo e perfil Desempenho, usando somente medições reais do benchmark deste jogo",
			"Gráfico suave liga os três pontos medidos sem inventar histórico, ping ou valores estimados",
			"Quatro cartões Soft, Medium, High e Extreme foram redesenhados em grade compacta com ícones PNG exclusivos em alta resolução e estado ativo destacado",
			"Benchmark reorganizado sem duplicar as métricas; iniciar, cancelar, salvar ajustes e aplicar automaticamente continuam disponíveis",
			"Ajustes e Rede mantêm suas páginas e funcionalidades próprias, sem receber o visual da página Presets",
		} },
		{ v = "8.9", items = {
			"Players agora organiza os detalhes em fluxo vertical com altura automática; as ações não se sobrepõem nem ultrapassam o painel",
			"Lista de jogadores compactada e canvas recalculado com base na escala real dos cartões, garantindo acesso ao último jogador",
			"Rolagem do painel de detalhes só é habilitada quando o conteúdo realmente excede a área disponível",
			"Texto explicativo de teleporte removido; ações locais de teleporte e espectador permanecem silenciosas",
			"Troca de tema reconstrói a interface e restaura opções, Movimento, escolhas e preset sem reaplicar o automático por cima da sessão",
		} },
		{ v = "8.8", items = {
			"A troca de tema agora reinicia a interface de forma controlada, aplicando a paleta desde a criação dos componentes e evitando sobras de cores/recortes",
			"Snapshot temporário preserva opções ativas, escolhas, HUD, preferências, aba atual e estado da janela durante a reinicialização, inclusive sem salvamento persistente",
			"A aba Players removeu o texto de aviso de teleporte, ampliou o espaçamento dos botões e usa margem rolável inferior maior na lista",
			"Notificações de início/fim de espectador e de teleporte local foram removidas",
		} },
		{ v = "8.7", items = {
			"Liquid Glass refinado como vidro fumê quase preto, com camadas mais escuras, reflexo quente mais visível e bordas neutras; sem dominante azul",
			"Acentos decorativos concentrados em coral queimado e dourado fosco; cores semânticas de estado permanecem preservadas",
			"Removido o BlurEffect global que desfocava também o cenário fora da janela; transparência e película escura agora ficam restritas ao painel",
			"Painel de detalhes de Players usa rolagem interna com margem adicional para textos longos; cartões e painéis permanecem recortados dentro dos limites",
			"Canvas da lista mantém margem inferior extra e sincroniza o limite de rolagem após mudanças de jogadores",
		} },
		{ v = "8.6", items = {
			"Configurações voltou à quarta posição da navegação horizontal original da Home; o botão separado no canto superior direito foi removido",
			"Liquid Glass redesenhado com painéis realmente translúcidos, contornos frios, reflexo superior e escurecimento suave do cenário",
			"BlurEffect nativo recebe o atributo SillyFx e não é desligado pela opção interna de desativar pós-processamento",
			"Blur e película de fundo aparecem apenas com Liquid Glass aberto e são removidos gradualmente ao fechar ou trocar de tema",
			"Cores e transparências originais dos contornos são restauradas ao sair do Liquid Glass",
		} },
		{ v = "8.5", items = {
			"Configurações agora têm um botão próprio no canto superior direito da navegação Home, separado de Home, Players e Temas",
			"Botão X da janela removido; o botão flutuante continua sendo o controle principal para abrir e fechar o painel",
			"Novo tema Liquid Glass escuro com superfícies translúcidas, contornos suaves e BlurEffect nativo ativado apenas enquanto a janela está aberta",
			"Transparências do tema Liquid Glass são restauradas ao trocar para Clássico ou Carvão, sem acumular alterações entre temas",
		} },
		{ v = "8.4", items = {
			"A aba Players usa um viewport fixo sem ScrollingFrame externo: somente a lista recebe gestos de rolagem",
			"Canvas da lista recalculado a partir da borda real do último cartão, com margem inferior e sincronização após o layout do Roblox",
			"Barra vertical reservada fora da área dos cartões, evitando que o indicador de scroll fique sobre os jogadores",
			"Painel da lista recortado dentro dos limites para impedir conteúdo vazando ou ficando parcialmente fora da caixa",
		} },
		{ v = "8.3", items = {
			"Lista Players reconstruída como lista incremental: cartões existentes são preservados, sem apagar e recriar tudo a cada entrada/saída",
			"Rolagem da lista independente e responsiva à altura real do painel, com canvas calculado pelo total de cartões e acesso à última linha",
			"Atualização suave de cartões com reposicionamento animado, preservação da posição de rolagem e remoção gradual de jogadores que saem",
			"Amigos identificados por GetFriendsInServerAsync (com fallback IsFriendsWithAsync), priorizados no topo e destacados com contorno dourado e selo AMIGO",
			"Ação local para ir até outro jogador, solicitando streaming da região antes do deslocamento; o servidor do jogo ainda pode bloquear ou corrigir a posição",
			"Espectador reforçado com reaplicação do CameraSubject, acompanhamento de respawn e solicitações periódicas de streaming para regiões distantes",
		} },
		{ v = "8.2", items = {
			"Ícone de Temas redesenhado como pincel de pintura real, com cabo, virola metálica e cerdas separadas; PNG e fallback usam o mesmo conceito",
			"Cores semânticas de desempenho separadas da paleta decorativa: FPS, ping e estabilidade continuam verde/amarelo/vermelho no tema Carvão",
			"Troca de tema otimizada com registro de elementos de UI, mapeamento de cores pré-calculado e atualização incremental em lotes menores",
			"Cache do ícone de Temas atualizado para v5 e arquivos antigos removidos somente após o novo asset carregar",
		} },
		{ v = "8.1", items = {
			"Troca de tema executada em lotes por frame, com cache de cores e sem varredura pesada no callback de toque",
			"Ícone de Temas substituído por um pincel reconhecível em PNG vetorial limpo, com fallback manual equivalente",
			"Barra lateral ampliada e reorganizada para exibir Silly Optimizer, Performance Toolkit, versão e Desempenho sem truncamento",
			"Selos de estado do menu lateral separados da linha do nome para evitar sobreposição de texto",
			"Espectador ganhou uma proteção adicional para encerrar automaticamente se o jogador-alvo for removido da hierarquia",
			"Navegação de Configurações reposicionada abaixo da barra Home para eliminar sobreposição em PC e celular",
			"Cabeçalho e menu lateral receberam largura adicional e hierarquia de marca maior para evitar cortes em Desempenho e Silly Optimizer",
			"Ícone de Temas redesenhado como pincel sólido e reconhecível, com nova chave de cache para substituir o desenho anterior",
		} },
		{ v = "8.0", items = {
			"Mascote da faixa de boas-vindas substituída pelo emblema de coelho com textura de giz enviado como referência",
			"Engrenagem restaurada em Configurações e pincel aplicado à navegação de Temas",
			"Sub-abas horizontais ampliadas no PC e no celular, com expansão animada, seleção arredondada e rótulos legíveis",
			"Selo de preset reposicionado abaixo do nome da categoria para eliminar sobreposição e corte de texto",
			"Título e descrição do cabeçalho lateral ajustados para permanecer dentro da caixa",
			"Ações de inspecionar avatar, amizade e bloqueio minimizam o painel antes de abrir a interface nativa do Roblox",
			"Espectador agora minimiza o painel e mostra um controle compacto independente para encerrar a câmera observadora",
			"Lista Players ganhou avatares e cartões maiores, largura melhor distribuída e canvas sincronizado ao conteúdo real da lista",
			"Escudo modal transparente bloqueia entradas no jogo atrás do painel enquanto a interface está aberta, sem bind global de toque",
			"Temas Clássico e Carvão agora aplicam a paleta imediatamente, incluindo superfícies, ícones laterais e sub-abas",
			"Botão Encerrar foi adicionado ao status da Home com confirmação por segundo toque",
			"Ícone de coelho incorporado em PNG transparente otimizado e cache antigo da mascote removido após substituição",
		} },
		{ v = "7.9", items = {
			"Home voltou a manter perfil, status do sistema e avisos em uma coluna fixa à direita, inclusive no layout de toque",
			"HomeNav ficou apenas com Home, Players, Temas e Configurações; Geral, Perfis e Botão passaram para a navegação interna de Configurações",
			"Tema Clássico restaura a paleta salmão/rosa/dourado; tema Carvão mantém a opção monocromática e ambos podem ser aplicados em tempo real",
			"Sub-abas horizontais ganharam áreas maiores, cantos arredondados e expansão/recolhimento animados",
			"Players não lista mais o próprio usuário; ping/plataforma foram removidos e o painel de ações permanece à direita",
			"Lista Players ganhou linhas maiores e canvas calculado; a própria ScrollingFrame recebe gestos sem bind global de toque que interfira na câmera",
			"Aba Amigos recebeu cartões, avatares, estados e botões com melhor hierarquia visual",
			"Removida a captura global de toque do ContextActionService; gestos de jogo fora da lista permanecem sem interceptação",
		} },
		{ v = "7.8", items = {
			"Interface atualizada para tema carvão/cinza inspirado em painéis Discord, sem azul dominante",
			"Gotham passou a ser a família tipográfica principal em toda a interface",
			"Ícones de categorias, sub-abas e cabeçalhos redesenhados em traço linear monocromático, incluindo Rede",
			"Sub-abas horizontais agora expandem o nome apenas da página selecionada e recolhem as demais em ícones",
			"Home mantém o perfil e o status em uma coluna fixa à direita também no celular",
			"Home ganhou a sub-aba Players com lista dinâmica, busca e painel de ações locais",
			"Recomendação duplicada de preset e dicas genéricas removidas da Home; status de HUD redundante removido",
			"Amizade e bloqueio usam prompts oficiais do Roblox; espectador altera somente a câmera local",
			"Miniaturas de jogadores usam cache por usuário e resolução para evitar requisições repetidas ao pesquisar",
			"Fallback do ícone de Rede também foi desenhado para ambientes sem assets locais",
			"Ping e plataforma de outros jogadores são marcados como indisponíveis quando o cliente não recebe esses dados",
		} },
		{ v = "7.7", items = {
			"Emblema abstrato original em textura de giz substitui a mascote anterior na Home",
			"Imagem transparente otimizada para 160 px e cache atualizado para evitar carregar a arte antiga",
		} },
		{ v = "7.6", items = {
			"Oito ícones laterais redesenhados manualmente em estilo minimalista, com traço uniforme e maior área de leitura",
			"Desempenho voltou ao ícone de batimento cardíaco e Áudio recebeu um headset minimalista",
			"Botão flutuante voltou a usar apenas Sparkles, sem letra ou monograma, mantendo as animações",
		} },
		{ v = "7.5", items = {
			"Camada visual consolidada: fallback lateral alinhado aos pictogramas e escala tipográfica centralizada para toque",
			"Oito ícones laterais substituídos por pictogramas ilustrados, coloridos e com proporções consistentes",
			"Imagens da mascote e dos ícones redimensionadas e comprimidas para reduzir o tamanho do script",
			"Fallback vetorial do menu lateral alinhado aos mesmos oito conceitos dos ícones ilustrados",
			"Referências de ícones sem uso removidas e arquivos antigos laterais/mascote limpos quando há suporte a delfile",
		} },
		{ v = "7.2", items = {
			"Home redesenhada com métricas de FPS, ping médio e estabilidade em destaque",
			"Atalhos da Home agora levam a recursos internos: HUD, Farm, Amigos e Botão flutuante",
			"Idade da conta Roblox restaurada no perfil, exibindo os dias de existência da conta",
			"Nova mascote em estilo coelho abstrato com textura de giz preto e branco",
			"Símbolo Sparkles reforçado com um segundo brilho ornamental, sem usar uma letra S simples",
			"Tipografia, descrições, dicas e avisos da Home ampliados para melhorar a leitura",
		} },
		{ v = "7.0", items = {
			"Nova opção Anti-crash na aba Proteção: bloqueia spam de efeitos, sons e explosões",
			"Novo CFly (Fly por CFrame) no Movement, com slider de velocidade próprio",
		} },
		{ v = "6.9", items = {
			"Nova sub-aba Movement em EXPLOITS › Universal: WalkSpeed, Fly, Infinite Jump e NoClip",
			"Sub-abas do Universal reordenadas: Visual, Movement e Câmera",
			"Novo controle deslizante preciso: arraste, ajuste fino puxando para longe da barra, botões - e + e campo numérico",
			"Novos ícones de movimento, voo, pulo e NoClip",
		} },
		{ v = "6.8", items = {
			"Universal ganhou sub-abas próprias: Câmera e Visual",
			"Opções de câmera (FOV, câmera sem colisão e zoom) saíram da aba Visual e agora ficam em EXPLOITS › Universal › Câmera",
			"Destaque de jogadores virou Wallhack (ESP) e agora fica em EXPLOITS › Universal › Visual",
			"Aba Visual ficou só com o ambiente: horário, céu, shaders, fullbright e galeria",
			"Novo ícone de câmera",
		} },
		{ v = "6.7", items = {
			"Destaque de jogadores agora aparece através das paredes e de longe",
			"Aba EXPLOITS ganhou sub-abas horizontais: Universal e Murder",
			"Murder em sub-aba própria, com ícone de faca e o script do Murder Mystery 2",
			"Nova sub-aba Universal: as opções entram nas próximas versões",
		} },
		{ v = "6.6", items = {
			"Botão flutuante sempre dentro da tela e sem o X pequeno: o botão abre e fecha",
			"Arrastar a câmera por cima do HUD ou do botão não puxa mais eles junto",
			"FFlags que não existem na sua versão do Roblox não aparecem mais",
			"Servidor: reentrar, mais vazio e menor ping com mais compatibilidade e motivo do erro",
			"Amigos online em qualquer experiência e convite direto para um amigo",
			"Home nova com informações do seu aparelho e preset recomendado",
		} },
		{ v = "6.5.1", items = {
			"Opções que seu executor não suporta ficam escondidas (sem lista cheia de Indisponível)",
			"Quando algo falha, mostra o motivo real e gera um relatório em Configurações",
			"Procura as funções do executor também no getgenv",
		} },
		{ v = "6.5", items = {
			"Nova aba Rede: ping ao vivo, gráfico, ajustes por FFlag e limites por distância",
			"Desbloqueio de FPS por FFlag e opções avançadas de executor",
			"Presets Soft, Medium, High e Extreme (Extreme substitui o Potato)",
			"Céus reais com várias opções e modo print que esconde tudo",
			"Ícones desenhados e áreas de toque separadas (sem desligar sem querer)",
			"Sistema de key e aviso de atualização",
		} },
		{ v = "6.4", items = {
			"Áudio virou aba própria na lateral, sem ficar escondido",
			"Ícones refeitos: cheios, arredondados e fáceis de reconhecer",
			"Ícones também nas sub-abas horizontais",
			"Print: esconder a interface para tirar pelo próprio celular",
		} },
		{ v = "6.3", items = {
			"Menu lateral com 6 abas, ícones e botões maiores",
			"Sub-abas horizontais dentro de Otimização, Personalizar, Servidor e Configurações",
			"Nova sub-aba Amigos: quem está online, entrar no servidor e convidar",
			"Perfis e botão flutuante agora ficam em Configurações (sem engrenagem no botão)",
			"Troca de abas sem páginas encavaladas",
		} },
		{ v = "6.2", items = {
			"Corrigido o erro \"Out of local registers\" no Delta e em outros executores",
		} },
		{ v = "6.1", items = {
			"Modo leve no celular: a interface não usa mais CanvasGroup no mobile",
			"Se algo der errado ao abrir, aparece um aviso na tela com o motivo",
		} },
		{ v = "6.0", items = {
			"Aba Home com sua conta, Premium, servidor, desempenho e amigos jogando",
			"Benchmark que monta presets Competitivo e Desempenho para cada jogo",
			"Preset salvo por jogo, aplicado sozinho quando você entra",
			"Aba Server: reentrar, menor ping, mais vazio e copiar link",
			"Aba Visual: horário, céu, shaders, fullbright, FOV, câmera e destaque de jogadores",
			"Galeria de visuais e print limpa segurando o botão flutuante",
			"Aba Áudio: mixer, realce de passos e combate, equalizador e voice",
			"Aba Proteção: anti-fling, anti-lag de efeitos e modo streamer",
			"Engrenagem no botão flutuante: perfis, tamanho e opacidade",
			"Distância de renderização, acessórios dos outros e FPS desbloqueado",
			"Limpar memória, idioma Português/English e reset de fábrica",
			"Correção para executores em que a interface não aparecia",
		} },
		{ v = "5.0", items = {
			"Visual novo, tela de carregamento e animações",
			"Ajustes com estado claro, busca e filtros",
			"HUD personalizável e aba Configurações",
		} },
	}
	local m = Ext.modal(440, 460, C.Coral)
	local tile = brandTile(m.card, 44, 13, 24)
	tile.Position = UDim2.fromOffset(22, 22)
	text({ Text = "Novidades", Font = F.Heavy, TextSize = 22, Position = UDim2.fromOffset(78, 22), Size = UDim2.new(1, -140, 0, 26), Parent = m.card })
	text({ Text = "Silly Optimizer v" .. VERSION, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(78, 48), Size = UDim2.new(1, -140, 0, 16), Parent = m.card })
	local scroll = make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 84),
		Size = UDim2.new(1, 0, 1, -146),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Coral,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = m.card,
	}, { pad(22, 0, 22, 10), list(Enum.FillDirection.Vertical, 8) })
	local items = {
	}
	for gi, group in ipairs(CHANGELOG) do
		o += 1
		local h = make("Frame", { LayoutOrder = o, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = scroll })
		Ext.chip(h, 1, "v" .. group.v .. (gi == 1 and ("  ·  " .. T("ATUAL")) or ""), gi == 1 and C.Coral or C.Dim)
		for _, it in ipairs(group.items) do
			o += 1
			local row = make("Frame", { LayoutOrder = o, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll })
			make("Frame", { Position = UDim2.fromOffset(2, 6), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = gi == 1 and C.Coral or C.Dim, BorderSizePixel = 0, Parent = row }, { corner("full") })
			local l = text({ Text = it, TextSize = 13, TextColor3 = gi == 1 and C.Text or C.Sub, TextWrapped = true, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -18, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = row })
			items[#items + 1] = l
		end
	end
	local ok = Button(m.card, { text = "Entendi", style = "filled", accent = C.Coral, size = UDim2.new(1, -44, 0, 38), anchor = Vector2.new(0.5, 1), position = UDim2.new(0.5, 0, 1, -16) })
	ok.Activated:Connect(m.Hide)
	function Ext.openChangelog()
		m.Show()
		-- itens entram em cascata
		if not Prefs.reduceMotion then
			for k, l in ipairs(items) do
				if k > 12 then
					break
				end
				l.TextTransparency = 1
				task.delay(0.15 + k * 0.04, function()
					tween(l, 0.3, { TextTransparency = 0 })
				end)
			end
		end
		burst(m.card, UDim2.fromOffset(44, 44), 6, 40)
	end
end)

-- CONFIGURAÇÕES › PERFIS e › BOTÃO ---------------------------------------------
Ext.run(function()
	local A = TABS[G.TI.profiles].accent
	local body = G.Bodies[G.TI.profiles]
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- partes que um perfil pode guardar
	local PARTS = {
		{ id = "tweaks", name = "Ajustes" }, { id = "farm", name = "Farm" }, { id = "visual", name = "Visual" },
		{ id = "audio", name = "Áudio" }, { id = "protect", name = "Proteção" }, { id = "hud", name = "HUD" },
		{ id = "network", name = "Rede" },
	}
	local function capturePart(id)
		if id == "tweaks" then
			return Ext.captureTweaks()
		elseif id == "farm" then
			return Ext.captureList(G.FarmList)
		elseif id == "visual" then
			local c = Ext.captureList(G.VISUAL_OPTIONS)
			c.hl = table.clone(Ext.hl)
			return c
		elseif id == "audio" then
			return Audio.capture()
		elseif id == "protect" then
			return Ext.captureList(G.PROTECT_LIST)
		elseif id == "network" then
			return Ext.captureList(G.NETWORK_OPTIONS)
		elseif id == "hud" then
			return { overlays = table.clone(G.OverlayOn), visible = Prefs.hudVisible, layout = Prefs.hudLayout, size = Prefs.hudSize }
		end
		return nil
	end
	local function applyPart(id, cap)
		if type(cap) ~= "table" then
			return
		end
		if id == "tweaks" then
			Ext.applyTweaks(cap)
		elseif id == "farm" then
			Ext.applyList(G.FarmList, cap)
		elseif id == "visual" then
			if type(cap.hl) == "table" then
				for k, v in pairs(cap.hl) do
					if Ext.hl[k] ~= nil and type(v) == "number" then
						Ext.hl[k] = v
					end
				end
				Ext.hlRestyle()
			end
			Ext.applyList(G.VISUAL_OPTIONS, cap)
		elseif id == "audio" then
			Audio.load(cap)
		elseif id == "protect" then
			Ext.applyList(G.PROTECT_LIST, cap)
		elseif id == "network" then
			Ext.applyList(G.NETWORK_OPTIONS, cap)
		elseif id == "hud" then
			for k, v in pairs(type(cap.overlays) == "table" and cap.overlays or {}) do
				if G.OverlayOn[k] ~= nil then
					G.OverlayOn[k] = v == true
					G.OverlayRows[k].Set(v == true)
				end
			end
			Prefs.hudVisible = cap.visible ~= false
			Prefs.hudLayout = type(cap.layout) == "number" and cap.layout or 1
			Prefs.hudSize = type(cap.size) == "number" and cap.size or 2
			G.HudControls.syncMaster()
		end
	end

	Section(body, nextOrder(), "PERFIS", A)
	local profList = make("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, { list(Enum.FillDirection.Vertical, 6) })
	local function partsText(p)
		local names = {}
		for _, part in ipairs(PARTS) do
			if type(p.data) == "table" and p.data[part.id] ~= nil then
				names[#names + 1] = T(part.name)
			end
		end
		return table.concat(names, ", ")
	end
	local refreshProfiles
	refreshProfiles = function()
		for _, c in ipairs(profList:GetChildren()) do
			if c:IsA("Frame") or c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		if #Ext.Profiles == 0 then
			text({ LayoutOrder = 1, Text = "Nenhum perfil salvo ainda. Configure as abas e salve abaixo.", TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 32), Parent = profList })
		end
		for k, p in ipairs(Ext.Profiles) do
			if type(p) == "table" then
				local row = make("Frame", { LayoutOrder = k, Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = profList }, { corner(12), stroke(C.Stroke, 1, 0) })
				text({ Text = tostring(p.name or "?"), Font = F.Bold, TextSize = 14, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -150, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				text({ Text = partsText(p), TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -150, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				Button(row, { text = "Aplicar", style = "filled", accent = A, size = UDim2.fromOffset(84, 30), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -46, 0.5, 0), textSize = 12 }).Activated:Connect(function()
					for _, part in ipairs(PARTS) do
						if type(p.data) == "table" and p.data[part.id] ~= nil then
							applyPart(part.id, p.data[part.id])
						end
					end
					if Ext.applyPrefsToUI then
						Ext.applyPrefsToUI()
					end
					Hooks.changed()
					burst(row, UDim2.new(1, -88, 0.5, 0), 6, 30)
					toast(T("Perfil") .. " " .. tostring(p.name) .. " " .. T("aplicado"), A)
				end)
				local del = make("TextButton", { Text = "×", Font = F.Bold, TextSize = 18, TextColor3 = C.Dim, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(30, 30), Parent = row })
				del.Activated:Connect(function()
					table.remove(Ext.Profiles, k)
					refreshProfiles()
					scheduleSave()
					toast("Perfil apagado", C.Sub)
				end)
			end
		end
	end

	-- salvar perfil: nome + quais abas entram
	local saveCard = make("Frame", { LayoutOrder = nextOrder(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = body }, {
		corner(14), stroke(C.Stroke, 1, 0), pad(14, 14, 14, 14), list(Enum.FillDirection.Vertical, 10),
	})
	text({ LayoutOrder = 1, Text = "Salvar configuração atual", Font = F.Bold, TextSize = 14, Size = UDim2.new(1, 0, 0, 18), Parent = saveCard })
	text({ LayoutOrder = 2, Text = "Escolha quais abas entram no perfil:", TextSize = 12, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 16), Parent = saveCard })
	local chipWrap = make("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = saveCard })
	Ext.wrapList(chipWrap, 6)
	local selected = {}
	for k, part in ipairs(PARTS) do
		selected[part.id] = true
		local chip = make("TextButton", {
			LayoutOrder = k,
			Text = T(part.name),
			Font = F.Bold,
			TextSize = 12,
			TextColor3 = C.Ink,
			AutoButtonColor = false,
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = A,
			BorderSizePixel = 0,
			Parent = chipWrap,
		}, { corner("full"), pad(12, 0, 12, 0) })
		chip.Activated:Connect(function()
			selected[part.id] = not selected[part.id]
			local on = selected[part.id]
			tween(chip, 0.2, { BackgroundColor3 = on and A or C.Surface2, TextColor3 = on and C.Ink or C.Sub })
		end)
	end
	local nameRow = make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = saveCard })
	local nameBox = make("TextBox", {
		Text = "",
		PlaceholderText = T("Nome do perfil (ex.: Ranked)"),
		PlaceholderColor3 = C.Dim,
		Font = F.Semi,
		TextSize = 13,
		TextColor3 = C.Text,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -118, 1, 0),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = nameRow,
	}, { corner(10), pad(12, 0, 10, 0) })
	Button(nameRow, { text = "Salvar perfil", style = "filled", accent = A, size = UDim2.fromOffset(110, 36), anchor = Vector2.new(1, 0), position = UDim2.new(1, 0, 0, 0), textSize = 12 }).Activated:Connect(function()
		local data = {}
		local any = false
		for _, part in ipairs(PARTS) do
			if selected[part.id] then
				data[part.id] = capturePart(part.id)
				any = true
			end
		end
		if not any then
			toast("Escolha pelo menos uma aba", C.Warn)
			return
		end
		local name = string.gsub(nameBox.Text, "^%s+", "")
		if name == "" then
			name = T("Perfil") .. " " .. (#Ext.Profiles + 1)
		end
		name = string.sub(name, 1, 24)
		table.insert(Ext.Profiles, { name = name, data = data })
		nameBox.Text = ""
		refreshProfiles()
		scheduleSave()
		if not Env.canSave then
			toast("Perfil salvo só nesta sessão (sem writefile)", C.Warn)
		else
			toast(T("Perfil") .. " " .. name .. " " .. T("salvo"), A)
		end
	end)

	-- botão flutuante
	-- daqui para baixo: sub-aba Botão
	body = G.Bodies[G.TI.fab]
	order = 0
	Section(body, nextOrder(), "BOTÃO FLUTUANTE", A)
	local sizeRow = Row(body, nextOrder(), { title = "Tamanho", desc = "Tamanho do botão na tela", accent = A, rightWidth = 140, pressable = false })
	local sizeStep = Stepper(sizeRow.frame, {
		choices = { 1, 2, 3 },
		index = Prefs.fabSize,
		fmt = function(v)
			return T(({ "Pequeno", "Médio", "Grande" })[v])
		end,
		onChange = function(v)
			Prefs.fabSize = v
			Ext.applyFab()
			scheduleSave()
		end,
	}, A, 16)
	local alphaRow = Row(body, nextOrder(), { title = "Opacidade", desc = "Deixe o botão mais discreto", accent = A, rightWidth = 140, pressable = false })
	local alphaStep = Stepper(alphaRow.frame, {
		choices = { 1, 2, 3, 4 },
		index = Prefs.fabAlpha,
		fmt = function(v)
			return math.floor(G.FAB_ALPHA[v] * 100 + 0.5) .. "%"
		end,
		onChange = function(v)
			Prefs.fabAlpha = v
			Ext.applyFab()
			scheduleSave()
		end,
	}, A, 16)

	-- quais presets aparecem na aba Presets
	Section(body, nextOrder(), "PRESETS NA TELA", A)
	local presetRows = {}
	for _, p in ipairs(G.PRESETS) do
		presetRows[p.id] = SwitchRow(body, nextOrder(), {
			title = p.name,
			desc = "Mostrar este preset na aba Presets",
			accent = p.accent,
			initial = not Prefs.hiddenPresets[p.id],
			onToggle = function(v)
				Prefs.hiddenPresets[p.id] = (not v) or nil
				Hooks.changed()
				scheduleSave()
			end,
		})
	end

	text({
		LayoutOrder = nextOrder(),
		Text = "Segure o botão flutuante sem mover para tirar uma print limpa. O modo e o tempo ficam em Personalizar › Visual.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
	})
	Ext.OnShow = Ext.OnShow or {}
	Ext.OnShow[G.TI.profiles] = refreshProfiles
	Ext.OnShow[G.TI.fab] = function()
		sizeStep.Set(Prefs.fabSize, true)
		alphaStep.Set(Prefs.fabAlpha, true)
		for id, r in pairs(presetRows) do
			r.Set(not Prefs.hiddenPresets[id])
		end
	end
	refreshProfiles()
end)

--------------------------------------------------------------------------
-- ABA MURDER (textos e link ficam em G.Custom, perto da lista TABS)
--------------------------------------------------------------------------
Ext.run(function()
	local tab, body = TABS[G.TI.murder], G.Bodies[G.TI.murder]
	local A = tab.accent
	local busy = false
	Section(body, 1, G.Custom.section, A)
	local r = Row(body, 2, { title = G.Custom.optName, desc = G.Custom.optDesc, accent = A, rightWidth = 130, pressable = false })
	Button(r.frame, { text = G.Custom.btnText, style = "tinted", accent = A, size = UDim2.fromOffset(100, 34), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -16, 0.5, 0) }).Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok, err = pcall(function()
				local src = game:HttpGet(G.Custom.url)
				local fn = assert(loadstring(src))
				fn()
			end)
			busy = false
			if ok then
				toast(G.Custom.optName .. " ✓", A)
			else
				warn("[Silly Optimizer] " .. tostring(err))
				toast("Falhou: veja o console (F9)", C.Warn)
			end
		end)
	end)
end)

--------------------------------------------------------------------------
-- LIMPEZA
--------------------------------------------------------------------------
G.CleanedUp = false
destroyAll = function()
	if G.CleanedUp then
		return
	end
	G.CleanedUp = true
	Destroyed = true
	if G.StopPlayerSpectate then pcall(G.StopPlayerSpectate, false) end
	for _, c in ipairs(Connections) do
		c:Disconnect()
	end
	table.clear(Connections)
	for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.MOVEMENT_OPTIONS, G.PROTECT_LIST, G.NETWORK_OPTIONS }) do
		for _, opt in ipairs(l) do
			clearWatchers(opt.id)
			if Active[opt.id] then
				Active[opt.id] = false
				if opt.custom then
					pcall(opt.custom.off)
				end
			end
			restore(opt, true)
		end
	end
	if G.BlackGui then
		G.BlackGui:Destroy()
		G.BlackGui = nil
	end
	if G.LiquidBlur then
		pcall(function() G.LiquidBlur:Destroy() end)
		G.LiquidBlur = nil
	end
	Gui:Destroy()
	if type(_G.__SillyOptimizer) == "table" and _G.__SillyOptimizer.owner == Gui then
		_G.__SillyOptimizer = nil
	end
end

if Destroyed then
	-- outra execução pediu para fechar enquanto esta carregava
	destroyAll()
	return
end
_G.__SillyOptimizer = { Destroy = destroyAll, owner = Gui }

-- Reinicialização local e determinística: preserva efeitos/opções ativos,
-- preferências, aba atual e estado aberto/fechado. Não baixa outra versão.
requestThemeReload = function(themeId)
	if not THEME_PALETTES[themeId] or Destroyed then return end
	Prefs.theme = themeId
	Prefs.lastVersion = VERSION -- a reinicialização de tema não reabre o changelog
	local snapshot = writeSave(true, true)
	_G.__SillyOptimizerRestartEnvelope = {
		data = snapshot,
		ui = {
			currentTab = TABS[G.CurrentTab] and TABS[G.CurrentTab].id or "themes",
			wasOpen = G.isOpen == true,
		},
	}
	destroyAll()
	task.defer(function()
		local ok, err = xpcall(SillyMain, function(e)
			return debug.traceback(tostring(e), 2)
		end)
		if not ok then
			warn("[Silly Optimizer] Falha ao reiniciar após trocar o tema: " .. tostring(err))
			if SillyAbort then pcall(SillyAbort) end
		end
	end)
end

--------------------------------------------------------------------------
-- INÍCIO
--------------------------------------------------------------------------
Splash.step("Montando interface", 0.72)
selectTab(G.TI.home, true)
Splash.step("Carregando preferências", 0.88)
loadSave()
Ext.run(function()
	local e = type(Ext.Games) == "table" and Ext.GKEY and Ext.Games[Ext.GKEY]
	local pg = type(e) == "table" and e.ping
	Ext.pingBase = (type(pg) == "table" and type(pg.sum) == "number" and type(pg.n) == "number") and { sum = pg.sum, n = pg.n } or { sum = 0, n = 0 }
end)
applyPrefsToUI()
if G.RestartUiState and type(G.RestartUiState.currentTab) == "string" then
	local restoreIndex = G.TI[G.RestartUiState.currentTab]
	if restoreIndex then selectTab(restoreIndex, true) end
end
-- preset automático só é aplicado em uma inicialização normal. Na troca de
-- tema, o snapshot da sessão já contém os ajustes atuais e deve prevalecer.
if not G.IsThemeRestart then
	Ext.run(function()
		local e = Ext.Games[Ext.GKEY]
		if type(e) == "table" and e.auto and type(e[e.auto]) == "table" then
			Ext.applyTweaks(e[e.auto])
			Ext.autoApplied = e.auto
		end
	end)
end
Hooks.changed()
updateHud()
if Ext.refreshGameCard then
	Ext.refreshGameCard()
end
Splash.finish()

-- KEY ------------------------------------------------------------------------
Ext.run(function()
	local KEY = "buu"
	if Destroyed or Prefs.keyOk == KEY then
		return
	end
	local done = false
	local overlay = make("Frame", { Name = "KeyGate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Black, BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, ZIndex = 60, Parent = Gui })
	local card = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 236),
		BackgroundColor3 = C.Bg, BorderSizePixel = 0, Parent = overlay,
	}, { corner(26), stroke(C.Stroke, 1, 0) })
	local sc = make("UIScale", { Scale = 0.9, Parent = card })
	make("Frame", { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = C.Salmon, BorderSizePixel = 0, Parent = card },
		{ corner(26), make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }) })
	local ic = Ext.icon(card, "key", 30, C.Salmon)
	if ic then
		ic.AnchorPoint = Vector2.new(0.5, 0)
		ic.Position = UDim2.new(0.5, 0, 0, 24)
	end
	text({ Text = "Digite a key", Font = F.Heavy, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(20, 62), Size = UDim2.new(1, -40, 0, 24), Parent = card })
	local msg = text({ Text = "Para liberar o Silly Optimizer", TextSize = 12, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(20, 88), Size = UDim2.new(1, -40, 0, 16), Parent = card })
	local box = make("TextBox", {
		Text = "", PlaceholderText = T("Key"), PlaceholderColor3 = C.Dim, Font = F.Semi, TextSize = 15, TextColor3 = C.Text,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(24, 120), Size = UDim2.new(1, -48, 0, 42),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = card,
	}, { corner(12), pad(12, 0, 12, 0) })
	local boxStroke = stroke(C.Stroke, 1, 0)
	boxStroke.Parent = box
	local enter = Button(card, { text = "Entrar", style = "filled", accent = C.Salmon, size = UDim2.new(1, -48, 0, 42), anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 174) })
	TweenService:Create(sc, TweenInfo.new(0.45, EASE.Back), { Scale = 1 }):Play()

	local function shake()
		local x = card.Position
		for _, dx in ipairs({ -10, 9, -7, 5, -3, 0 }) do
			card.Position = x + UDim2.fromOffset(dx, 0)
			task.wait(0.035)
		end
		card.Position = x
	end
	local function try()
		if done then
			return
		end
		local k = string.lower((box.Text:gsub("%s", "")))
		if k == KEY then
			done = true
			Prefs.keyOk = KEY
			scheduleSave()
			boxStroke.Color = C.Good
			msg.Text = T("Key correta")
			msg.TextColor3 = C.Good
			burst(card, UDim2.fromOffset(150, 40), 10, 60)
			task.wait(0.35)
			TweenService:Create(sc, TweenInfo.new(0.3, EASE.Quint), { Scale = 1.06 }):Play()
			TweenService:Create(overlay, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.delay(0.3, function()
				overlay:Destroy()
			end)
		else
			boxStroke.Color = C.Warn
			msg.Text = T("Key incorreta")
			msg.TextColor3 = C.Warn
			task.spawn(shake)
		end
	end
	enter.Activated:Connect(try)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			try()
		end
	end)
	while not done and not Destroyed do
		task.wait(0.1)
	end
	task.wait(0.3)
end)

if not Destroyed then
	task.wait(0.15)
	fitWindow()
	TweenService:Create(G.FabPop, TweenInfo.new(0.55, EASE.Back), { Scale = 1 }):Play()
	task.delay(0.3, fabRipple)
	if G.RestartUiState then
		local reopen = G.RestartUiState.wasOpen ~= false
		task.delay(0.15, function()
			if not Destroyed then setOpen(reopen) end
		end)
	elseif Prefs.openOnStart then
		task.delay(0.1, function()
			setOpen(true)
		end)
	end
	if not G.IsThemeRestart then
		local hint = Env.touch and T("toque no botão flutuante para abrir") or (T(G.KEY_NAMES[Prefs.keybind] or Prefs.keybind) .. " " .. T("abre o menu"))
		toast(T("Silly Optimizer pronto") .. " · " .. hint, C.Salmon)
	end
	if Ext.autoApplied and not G.IsThemeRestart then
		local names = { competitive = "Competitivo", performance = "Desempenho", custom = "Meu preset" }
		task.delay(0.8, function()
			toast(T("Preset deste jogo aplicado") .. ": " .. T(names[Ext.autoApplied] or ""), C.Salmon)
		end)
	end
	-- aviso de atualização (compara com a versão publicada no GitHub)
	task.delay(3, function()
		local ok, src = pcall(function()
			return game:HttpGet(G.UPDATE_URL)
		end)
		if Destroyed or not ok or type(src) ~= "string" then
			return
		end
		local remote = src:match('local%s+VERSION%s*=%s*"([%d%.]+)"')
		local function newer(a, b)
			local pa, pb = {}, {}
			for n in a:gmatch("%d+") do
				pa[#pa + 1] = tonumber(n)
			end
			for n in b:gmatch("%d+") do
				pb[#pb + 1] = tonumber(n)
			end
			for i = 1, math.max(#pa, #pb) do
				local x, y = pa[i] or 0, pb[i] or 0
				if x ~= y then
					return x > y
				end
			end
			return false
		end
		if remote and newer(remote, VERSION) then
			Ext.updateVersion = remote
			toast(T("Atualização disponível") .. ": v" .. remote .. " · " .. T("execute o loadstring de novo"), C.Gold)
		end
	end)
	-- novidades na primeira execução de uma versão nova
	if Prefs.lastVersion ~= VERSION then
		Prefs.lastVersion = VERSION
		scheduleSave()
		task.delay(Prefs.openOnStart and 1.2 or 0.6, function()
			if not Destroyed and Ext.openChangelog then
				Ext.openChangelog()
			end
		end)
	end
end

end -- SillyMain

local okMain, errMain = xpcall(SillyMain, function(e)
	return debug.traceback(tostring(e), 2)
end)
if not okMain then
	warn("[Silly Optimizer] " .. tostring(errMain))
	if SillyAbort then
		pcall(SillyAbort)
	end
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "Silly Optimizer",
			Text = "Erro ao iniciar: " .. string.sub(tostring(errMain), 1, 160),
			Duration = 25,
		})
	end)
	-- painel de erro próprio (a notificação do Roblox às vezes não aparece em executores)
	pcall(function()
		local g = Instance.new("ScreenGui")
		g.Name = "SillyOptimizerError"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 1001
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0)
		f.Position = UDim2.new(0.5, 0, 0, 70)
		f.Size = UDim2.new(0.9, 0, 0, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.BackgroundColor3 = Color3.fromRGB(28, 29, 33)
		f.BorderSizePixel = 0
		f.Parent = g
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
		local p = Instance.new("UIPadding", f)
		p.PaddingLeft, p.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
		p.PaddingTop, p.PaddingBottom = UDim.new(0, 14), UDim.new(0, 14)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, -40, 0, 0)
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.TextWrapped = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Font = Enum.Font.GothamMedium
		t.TextSize = 13
		t.TextColor3 = Color3.fromRGB(242, 243, 245)
		t.Text = "Silly Optimizer não abriu. Mande um print desta mensagem:\n\n" .. string.sub(tostring(errMain), 1, 700)
		t.Parent = f
		local x = Instance.new("TextButton")
		x.Text = "X"
		x.Font = Enum.Font.GothamBold
		x.TextSize = 16
		x.TextColor3 = Color3.fromRGB(255, 166, 154)
		x.BackgroundTransparency = 1
		x.AnchorPoint = Vector2.new(1, 0)
		x.Position = UDim2.new(1, 10, 0, -6)
		x.Size = UDim2.fromOffset(32, 32)
		x.Parent = f
		x.Activated:Connect(function()
			g:Destroy()
		end)
		local parent
		if type(gethui) == "function" then
			local ok, ui = pcall(gethui)
			if ok and typeof(ui) == "Instance" then
				parent = ui:IsA("LayerCollector") and ui.Parent or ui
			end
		end
		local okSet = parent and pcall(function()
			g.Parent = parent
		end)
		if not okSet then
			g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		end
	end)
end

