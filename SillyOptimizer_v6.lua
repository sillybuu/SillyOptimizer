--[[
	Silly Optimizer  ·  v7.9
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

local VERSION = "7.9"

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
-- TEMA  (fundo preto estilo Discord + pastéis: salmão, pêssego, amarelo queimado, rosa)
--------------------------------------------------------------------------
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local C = {
	Bg = rgb(13, 13, 19),
	Side = rgb(19, 19, 28),
	Surface = rgb(27, 27, 39),
	Surface2 = rgb(39, 39, 54),
	Stroke = rgb(57, 55, 75),
	Text = rgb(246, 244, 249),
	Sub = rgb(190, 187, 202),
	Dim = rgb(139, 136, 154),
	Off = rgb(67, 65, 82),
	Ink = rgb(45, 24, 35),
	White = rgb(255, 255, 255),
	Black = rgb(0, 0, 0),

	Salmon = rgb(255, 166, 154),
	Peach = rgb(255, 190, 148),
	Gold = rgb(240, 198, 116),
	Pink = rgb(255, 178, 210),
	Apricot = rgb(246, 210, 182),
	Butter = rgb(250, 220, 146),
	Rose = rgb(246, 164, 192),
	Blush = rgb(255, 200, 214),
	Terra = rgb(236, 166, 136),
	Coral = rgb(255, 178, 168),

	Good = rgb(156, 226, 180),
	Warn = rgb(255, 150, 128),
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
	Heavy = pickFont("GothamBlack", "GothamBold"),
	Bold = pickFont("GothamBold", "Gotham"),
	Semi = pickFont("GothamMedium", "Gotham"),
	Reg = pickFont("Gotham", "SourceSans"),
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
	theme = "classic", -- "classic" = paleta pastel original; "charcoal" = cinza monocromático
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

-- A paleta escolhida é aplicada antes de montar a interface para manter todas as páginas consistentes.
if Prefs.theme == "charcoal" then
	local charcoal = {
		Bg = rgb(12, 13, 14), Side = rgb(16, 17, 19), Surface = rgb(23, 24, 26),
		Surface2 = rgb(31, 33, 36), Stroke = rgb(47, 49, 53), Text = rgb(240, 241, 243),
		Sub = rgb(177, 180, 185), Dim = rgb(126, 130, 136), Off = rgb(70, 73, 78), Ink = rgb(18, 19, 21),
		Salmon = rgb(190, 194, 199), Peach = rgb(178, 183, 189), Gold = rgb(198, 198, 190),
		Pink = rgb(193, 190, 196), Apricot = rgb(186, 189, 193), Butter = rgb(194, 192, 184),
		Rose = rgb(190, 187, 193), Blush = rgb(202, 198, 200), Terra = rgb(185, 181, 178),
		Coral = rgb(211, 190, 185), Good = rgb(127, 207, 160), Warn = rgb(224, 132, 121),
	}
	for key, value in pairs(charcoal) do C[key] = value end
end
G.BRAND = ColorSequence.new({ CSK(0, C.Gold), CSK(0.5, C.Salmon), CSK(1, C.Pink) })
G.PASTELS = { C.Salmon, C.Peach, C.Gold, C.Pink, C.Apricot }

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
	["AJUSTES DE REDE · FFLAG"] = "NETWORK TWEAKS · FFLAG",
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
	["DESEMPENHO AGORA"] = "PERFORMANCE NOW",
	["otimização ativa"] = "optimization on",
	["otimizações ativas"] = "optimizations on",
	["FEITO PARA ESTE JOGO"] = "MADE FOR THIS GAME",
	["O benchmark testa o que pesa aqui e monta dois presets: Competitivo (visão limpa) e Desempenho (mais FPS). Texturas e materiais ficam com você."] = "The benchmark tests what is heavy here and builds two presets: Competitive (clean view) and Performance (more FPS). Textures and materials are up to you.",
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
	server = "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",
	shield = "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",
	gear = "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",
	layers = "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",
	sliders = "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",
	moon = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAONElEQVR42u1da5QcxXX+vp7ZXWmmH7MrsnpEwsIPxCvgEAwoDkacYONjWw+Dg33CAcwzOQI7gGzlJAach7EtGcJxZMfEDjLEBnIwQRJgE4PkgyE4CgRCCI4fmIcCWoTk3Znu6pmRVjN182MXHwULpma2Z6Znt76fu9Xdt+b7+ta91VV1AQsLCwsLCwsLCwsLCwsLCwsLCwsLCwsLCwsLCwsLCwsLi2kF9qLRY2NjQV9f33EiUotj76kFC1ixVE5zAYyNjQXZbPYjQn4UgmUA+ib/pYRYF7juF0hqS+k0E0AYhieBXA3yIxDk3qQnGwLP+6SldBoIQEQcpdRKAT8NYKnpZdrh8YOu+5Sl1RxO2gyKomhFqOKnBLy7CfIBgE5dVllKm0M2LYYUi+XfdjL6ywKcMgW3NNdS2mMCGB0d9bP9/Z+D6NUAMlMazyjPW0p7SABhGJ8ByDcgWJTQLe+1lPZADCAiA6FSXwblfjAx8p/1ff+nltKUe4Bisbg4iuN/huD4hPOZ71s6Uy4ApdSpWnAXBIck7lWAH1o6UzwEhGF8rhY8ACRPPgD0Oc6PLJ0pFUAUxVeBciuA/jY94tV8Pj9i6UyhAEKlrhbIDWhp1pH3gXjCwP8/Y6lMoQBKUfSnEPx1CwP6S4SsDHx3OXTjuQESv7BUpkwAJaX+mOAXm+eeG2u18WN8379nMrqf3+gaDXnBUpmiLCCKopUi+EqzlwlxScFz7zxgvoCRiuc09ADivGKpTIkHKMbxcQLnNjQ3rfssIScVPO/OA/+4Z8+evIlISV20VKZAAGEYDjkamwHJN5G/PwzRJx9sFm/27Nk5k3vUSWWp7LIARIRg5hZAFjcT5Qeee0YQBGMH+28mk+kzuUtGZNxS2WUBRFF8OSDLm7hki+/lzyK5940aVHt0zeKME0AURUuEWGf+4uNB33M/SvJN39z+et3oza6T/ZbKLglARBwBbyYw25D8J/dVq2eS3NeoablcLhsOAZ6lsksCCJW6CMC7DZu/0pfJrBgeHo5NGs+dO7cCoN5YhM6gpbILAigWiwWC1xk230/I2blcbqfxSEEKgFGDNHCepbILAmCm788B/IZZuifX+r7/r82PMRhp7AF4qKWywwIYrVQWEvIJ01w/8Lz1ramMLxn04h2Wyg4LILu//mcAZhmQX6Xoi1vetUN5zkBhx1gqOyiAOI7ngrjQ7AXG54MgeLblLAP4iUGzBXEc2zigUwKo1+Vyk7cfkB2+614/JQNF/tukndZ6qaWzAwIQkX4Ql5o1dq55s5k+E3ie9xSAWsNHkadaOjsggDCOVwIYNmj6U9/P3z5VA0lWQfyXwVjxPktnBwRAEbOxH/wiyXoiVoo8bNDqyFKp9DZLaRsFoJQaBni6QdNXPC9/R2JWimwz6ozjnGUpbaMA6sAqmKwiEtzc6ENPM6hWqw8BMIgleI6ltI0CoMhKszixvjFJI+fNm1cGuNUgZTy2VCr/jqW1DQIQkVkCnmbQ9NFCoZD4Ik0CdxnmjastrW0QQCmOlxp98hXe3Q5Da7XxzQJUGwtFzrGTQm0QgAO8x8xT1O5ph6FDQ0MhiU0GTQdqGldZapOPAX7XoM3zhULhuTYa+3XD4WK19QJJC0BwQuMmbOsOXc/zfkjgaQNj81rLX1h6ExLAaKWyCMBQ45vpR9ttsAhvMNMrLi7G8TstxQkIIDOujzSaJ3CcJ9ptsO/n7wD4oonZjsZNIpKxNE9RAMyIyYKLWiGf/0m7DSa5n9CGy9DkJKXKV1qapygAwyVXO0xW+iYUC9wCwOg8IIF8rhjHx1mqp+IBKAsNIu8dnTKaZI2QtYbNBxwtd46OjvqW7tazgEMM3rSdnTTc9/17AX7XsPnh2b7+b4mIYylvRQDCgkGrX3baeNG1TwAsGzZfESq1zlLekgcw2O0rnd+hWygUXoDgM8ZDB/ipKIrXWNqbHwIa7r0TB13Zoev7+Q0QbDP2GpAvhUpdZqlvTgCNd+mKdKVYA0mdzTrnAdht3BfBBusJmhNAzYCIvm51Ip/Pj4jDc2Cwj/A1cwVyfSmKrp/pgaFhEGjwGVaY62ZHCq67leDaprwHuCZS8aaZnCKaTQQRBgGeFLrdGd93/4bAN5q8bEW2r/8/Zup3A1P3N9aogTZbKt52eJ67GuB9TV72DkfL9iiK1s60bweOYaNXDSKrRWnoEMma7+XPJvCDJi8dEHBdpMo/KpXKx1sBHPh2Ey8Z/PRvT0unSFbj2F3eTHp4wFB2Ih39WBSpr5fL5flWAACoaVKKpZCmH2zBAlZ8310OsJUqIhkBLqlp/YtSFF0/nYVg+jXw50a5Yg2pCqRIVn0vf2YLgeFr2U+O4JpaXb9QiuKNYRieON0EYHQM28iI5PJuHKHR6Z/EZwPP+6s0djSK4qsEsh5TLEwF4McC+TZF7gqCoK2HVCuljhaRDwB8mwh26Qw3J10X0fgcvjBSzwA4usHdHgw8L7WbNEtx/PvUcjuSy1h+BuIBDTykM5nH5uRyL0/lZsVicbGTzZ5MwTIB3wfIYb/mk4iv+K57RVJlco0FUIrijYRc8OYeE9XAc+eQrKZVBOVyeX5N61sheG8bbr+HwDMAnhXiZYrsBDCmHSf+/0Oq+BSZQ3K+TFRMO5zAMTBYdzk5L3N1wfOu66gAoii6SMB/aGyd84EgyN+f5nFPRBhF8eUgv9DMucYpgirH7rwkqqYbz4NrrY3yalKvSn3gQ0oQeBt0ff8xLWYJ3YbnuiqRZW7GApjc79cwGxDgLBHpiaNbBwcHXwx8dwVEfwhmZxGlCdmOCmCSXpMlWHOUUh/spV8yCILv+p57LCEXAeyF6iPjtVrt6Y4LgIDRxk8h/6jn8mGy5vv+Rt/LL4HwXMLgWJruRTHbhoaGwo4GgZPBk6NUvEOAhQ01ADmq10u5RlF0igCXgjwTglx6+Of5QeD+Y+c9AKkBftukqYbzafQ4fN9/JPD9c2vj4/MhPB/gvSZb1NuMeN++SmJb8JsuyBCG4dtB5+cG1+4XXV/SjsMiuomREcnl85VTwfrpgPN7gLwT7SuIeZAgmzcXfPfirgkAAEKl/gWCMwzM/Vbg++dhGkNEBsKw8luOUz9WwznCgbxVIIcKuIAT+ykG3iBbqjrAqIA7QclCYHS0jWjnhEIh/0R3BRDG7wfFZLJHQ/TSIAgewwzFyIjkcrlw4HVZR/XAAzRDpR4wnJl8JPC99yRpH1tUPZWK/1MAg8kIedz3vKWJnRk4zVBS6iyK4flH4nwwCPLfS/L5La2IJSmapiVh+a4oKn/SUn3QeGqIgg2Gr93jvp9LfIq95SXRgeveDeJJs6xFrlNKHWkp/7Wf/6sA5hu+/ddMVlBJhwBIitBsGTaB2SK4Q0RmWdJ/NcdwAYiPGQ7UDwaB+/22SHAqFxdcd5vA6OQuCHBcqMp/Z6mfKK+rwa8aNq85aN+pZ1MvG1fPXmm6Q5eQC8Iw/pOZTH4cx3Mdjc3GZfYgf+t53jOpFcDg4OwdEFxtPnbIDVEUfXgmkr9r1658Xet7myiv+3y1Urm2nTYlUppVRJxIxQ8BOMXwkr3icHnBdbfOFPJFZFYUx/c0sRJJO8Rpnuc93E67EtkYSVKLrp8PoGR4ySyKbCnF8ekzhnylNjWzDI3g+naTn5gH+FVwo9SZzsSkhul99xLyh77vb5qu5I+NjQVOtm8LgWZK2jzqe+4ykrV225fo1uhBz7ubYDP1AWcJ+J0wjK+YltF+sbg4k+17tEnyd2UzztmdID9xDzDp7jKRKm8BpMlVQbzF9/Kr07yiuBmUSvF76cjtMDhg64BUuUrRpwVB8O+dsjPxwxFI1vftrXwMRJNfrOTjSsXblVJH9/h4nw1D9Zd05P5myAdQB3FuJ8lviwd4DUqpYS14BMDhTV66l+A1npe/sdc+ICmljtYi3wT4rqZ1Q1xW8LyvddpmtvPmo5XKomyt/hCAt7Zg2ZPQ+rIgCLb3Qn6fy7mfEcgatLA4hOCnfN+9oRu2s90PmBTB1hY8wcSwSPyT1OvXtLMOwRTcfV+o1McBfpbAb7bUP+GaIHBv7FYf2ImHKKWGNfA901UvB0ENkNsc8kue5/04BcTPDuP4fArXHmT/nnGfCLnU9/1vdrMv7NSDdu/e7Q7Myt0ByIem8ttD8ANx8PeB697TqcOpX0MURUs0nAsJubDJAO/1CEXz7ELBfaDbYmaH35yMUuXrZOKg56k+uyjgJgd6cxx725LYJ/dGpANYKcAfADwhgVv+jJBVaVkyz248NIqiVQJuBDCY0C33Efg3ETxCyuP1et/Tg4Ozmz69fGL9XuUoZPQJFDkZwDKAb0nwx/7O/v3jF8+ZMydKSxzDbj14bKx6aDZbu1WAZW16REzgeQH/V4A9gB6jcK9QFIU5kgMi4gI4BMQCCBaDWNim30QRcqXv+zenLZBlNx8uIk4UxZeB+DwAF9MRgq1a1y4ZHBx8MY3mMQ1GjFYqi/pq9RsFmE7Fn0cgXBsE7m1pNpJpMqao1DJHZH0LM2lp+knLELlx377quuHh4Tj11qZwcoVKqRVCXgvB8b1EvEDflCHXe563u2esTrNxE1/U9BUA3482fLhK6Ad8WUO+RpGbgiAYQ4+BvWBkqVQ6jMxcAMp5SaZlU8A4gPsJucXzvPs69e1+xgrgdcPDyRrOhwlZDuCIjo7tkK2EbNFaby4UCsXpEKmyl42fmEuonwbIuwGcKMBRAJIqXPEqIE+A3O4AD7uuu73TU89WAM17iP5yubykJnKEI3KYkAuhMRfAEBwMiqCfQB7AOIjyRCEMlgD8EiI7hbID5HNZ8n9c190FCwsLCwsLCwsLCwsLCwsLCwuL6YL/A216e+X9PyuAAAAAAElFTkSuQmCC",
	eye = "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",
	layout = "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",
	globe = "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",
	users = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAANfElEQVR42u2de5RcRZ3Hv7/qnsnM9K17LzN5sCxKOEgwiC5B5bUsOq7oxhdCFESRFVYOUQ/sKhwh6xMVN7oLR/EVcBGNgoIHCKJBUHkoYATXBw8PZndWFgIkGWam76MzmZnu+u4fPe6GaOjqx+309NTn77pdVb/ft55d9SvA4XA4HA6Hw+FwOBwOh8PhcDgcDofD4XA4HA6Hw+FwOBwOh8Mx5xFngmwZHx8P8vn8SYBaBmDMGLkrCAZ+JSJ0AmgQkrk43nGESGWYlBVQWAZifwg8EP0AioAUQY5A4VEC9+SAO7XW29tZziiKXg9R6wEM7mb1x2GwvtyTu2JoYGCLE4AlcRwfYoCzBfJ2AH9R5+dGgLtI+brvF64TkeksyzoxUVqhcmYTgN7nSDYtwNW5nLq4UCg87QSwB5IkWU7iEwROBqBaUOktJD7r+95XRKScSeuPk5sBvMlW2xRcFHjeunYPDR0tAJJ9SVL6KMHza7Skxn4feEiBq33fvy8DAUQA/DrdcUulPP3OwcHBaN4LIIqigwF1HQQrMs6qTPBjgdZrRcS0UABTDYr2d+V87u+GBgaeaIedVYc6/0iIuq8NzgeAvEAuiZL0uyT7Wti2ft3gh4fmy+an4+OTz5+XAphIkmEodSeAhW0eC0+O03QDyZYMNRRe1sTXS3P58m3FYnGfeSWAYrF0hCI2gBjYO5MOvDaO0/Ukm7ZLqPX1hHy2iZ94oSh1DUmZFwIoFov7iOIN9U+cWt4VnBolyUWt+KnQ9y40gmEIrgUw3kBhVsZx6bx5MQmM4mQDgBMb+HQbBHeQfFBBPW2EkwIsJHmgQI4FcBSAXL0TQwFf0crVAcneOC6tgvDDAA6tw0Wlcl4tz2pS2BECmEiSkxVxQ52f/QxUa31/4DYRqewpUalU2q9cNudA8I8AgjqWiA8H2lvR6n0CkvkoST4okIsB5C2/+mbg+2d0pQBI9sZJshmQA2xHCwjeE2j9nXrySdN0Sdnwy1LdTLJVwblBoL+YzZCXniAKNwEsWCSvgGZ5EAT/2XVzgCRJzqjD+SM0lZfV63wA8DxvW+jrVRR8uNrALVqH4MJWrQr+ZH4Qej+iwokAZiyS56DU+7pyEkjIByy7qi3lfG44DMORJmfnl1DwEcthYP84Lp2aVd1Dz/uJQP7Z0lCnk+zpKgFEUXQUgOUWSWdI89ZWTYRCrS8R2M45+PdZ2kDrwmUgbDaNhqJS6fju6gFETrETPy8PgmBTSyuu5H0AihZdz3CSJIuyM4EYEX7MqswGJ3SXACivslkGKeBfWp2153nbQFxuY6MK8MpsewH9AxA1ezcDHt01AhgdHdUQvMRiHL7O9/2xLMqQz6srAFQs5h/HZdsRigHwfYtyHNY1AujpGTjEJn8Fc1NWZSgUCk8BeMAi6fLsLSI2Q9zQ6Oio7o4hIGcOskz584zHodq7fZQXZD8dMv9l12vlh7plDmDzT9dEVt3///tWLAzPMGtjKKUSSwH0d4UAFMWzmIEnmbc8Izanb3TW5SiXZYFNOmPMTFcIgGTtQ5lET+YCEGOx0ydT2fcAlf0tJ4zFrhCACGOLZAuz2P169tIK+1nINc6+QcgRFiuiSa31WFcIwBj1pM1ioVgqvShTIVL+ysI9T7ahRbzWwlmbW31qeC8OAbnNdosFc0J2ZWAegldZOOf3WdoiSZLlAF9eu7eSX3bNPkAY9j0B4BmLSp+R1bGoJElWwuLsobDhA552vSG5BhZ/zQtxR9cIQESMAHfVXgjgsCRJ3pBB6xdC1tikrVTkjqzsEMfx3wDyDoukM0Dlh10jgFk3/MAqFeRSkv2tNXzpdADHWAhwSxgO/DaL2qdpuoQi37L0w61BEIx3lQCmpqZugGCHRdKDo6T0pRa2ukMgtDzpI9e08sLILmVYWKnwhyDszv9TvpLJ8nNvCmDRokUJKd+2cgN4ZhQln2o2z4mJiaWEuhV2p48rZOWqVtd7Ik0PJ+Q+CA630yB+5fuF27pOANWJTWUtLP6RmzXEh4pxelWjw0Ecx8epXP4+gAda5nd9K8/hxXE8FMfpWmX4CwAHWw+UIh/M6tJoR5wKjuNkHYFz6vhks4AXaK2/b2OYJEkWGeAjIN4L+yPiU6B5cbMCqF5wTVYSeDNE3lL3pRfBtYHW78isAXaCAKIoGoSoRwHUdfKGwMMKXF+p5H4chgOP7HrnP0mSxSSPJXBSQ4YnPhkE+qNNLjOPJ3ENgf0b9M7jMGZFFpO/jhLAbPf4RkJubqJMZQBjgEwCXAjAa6LdPuBrfVwzQSSSJDnUAA80es2NwKTQvDIIgvuztHvHXA3zff8Wae4uXR7AEoBLm3M+nqExpzYbQYTEx5u441hW4GlZO7+jBAAAWhfWAPzG3puRYoeAJ4Zh+IemdzjQ8AHOKSM41ff9m9tR5Y4SgIjQ1/rs2cuUbZ+KKOB1LbwPWGjgm+1K8Jp9tL6xXZXuuPgAIjLje97pAvkMLG/wtCDXP1SUHK+1vruFvclDdaa/LZ9TK7TWP22nvTsyQoiI0Pe9iwQ8EcBotr0+bjCVmSMGPe/B1u5v8AuWY8UToJzue97K2UOqbR71OpwoigZF1KcJvBv1X/N+Lv5bwH/yff+WLMpNUpIkvYLA2XtI8ggFlweet15Edu69ac8cIYqiF1ByF4nwtCYjiDwi4L9pra8RkZmsyx3H8UlV8coyAM8I5E5j5MYwLPyyE+w65yKFjo6O6gUL+k8m+ToIhlF786gCwW+E8mNj5LthWPgPOOauAHbvZicmdj5P9VaWKYO/JOmLsN9UD05OoKJGpqdLmxcvXpw6VzscDofD4XA4HA6Hw+FwOBwOh8PhmI+0/c+gsR07ntdTLr8akKMIHEZgqVRv6C7oMNtMEXhGgMcEeBjgppl8/if1RislqeI0XU1itVTDxO9+piEG8BQgIyB/Dcg9vl+4u11nBNoigO3bt3u9/f3vFMq7AB45hxsMAbmfwqt3lkrf2nfffUs1nR+n34bglDrzSQFuEOBK3/d/NmcFsHXr1kJ/ofB+EB+AXVSwucQYwUsDrT8nIpN/LkEcx2cR0uzdwk0UfCjU+o45JYAoKq2EMuusb7/O3VH0MRCrg8D7k8ubUZzcC+DYFvU91yuFc1v9/G3LD4WS7ImS5PMQs7H7nQ8AXArhrVEcX0Zy9xdAlrWwqZ5iiAcnkmS4YwUwOjqq4zi9FcR5mF8IIO+P03Tj9u3bd72V1Oogl0sUcXscx+/uOAGMjY35vQv6bofgb+ftmoo4YUFf/+1/jOdLMIsTx3lCroyi5NyOEQDJnp6e3psAHA3HMb29fTeS7FHAWggez6THEXw+itK3d4QA4jj9HGERbm3+DAivjtP0X33fHzPl8isI3J2NCHhVsVh66V5dBcRx/KbZa931Mi3APQA2ARwxIkkn+VCRPqAOAng0q+8F1BuxlKB6QxAUNs7a6YUVkUNll40gAXIwWCyCwwgMA2gkKvnmUuqt2G8/2dF2AYyOjureBX2Pwirc6v+xTcBLAXwt60jgrSKO44UG+AeBnI96glgQT0xOlpbX2jDaZen8csCcD8Fb6+mdBbLW9701bRdAFCWfRPUZNtvMvjozM33B0NBQjDnI+Ph4oPK9lwl4Vh0W/nig9cV1Cu4YQtbX0SNM0VSWN3KtvWEBVN/6zf0P7EKpGwreE2p9ZTcM8cUkWS3ElyxbaVQpzxwwODgY1Su2fL7nptmhwcaRV/q+PqfeujQ8CVQqf5al8yHgOd3ifAAItV5HwXstkwe5XO+Z9eYxODgYae29HsC9dqMNzojjeKhtAqBtN0h82ff9f++2iX6o9RUCfNWqAQjPbCQPEZnMKVkFwGb7t4+U09oigGp069ovYAuwZWpq8sJuXe3NzExfAOBpi9b5kiiKDm4kj+rzdpavq0od7yI3IwBj+YAhBWu7+WLm0NBQDMpnLMfM1zSaj+8XriXwsIXQ/nrr1q2FzAUAZbHjJ9gxvXPn+m7f8ymXp64mMGmR9JhG8xARimCdRdLeQqHw0swFQOLFFmP/jxYtWpR0uwCGhoZiQe1w8sLmHn3syeU2WPXOsPBNswIQ4IDa/ufPMU8gzL2102BpM3kMDAw8CchjtRsnl2YqAJJ9Vss/kZH5IgDLugYke5tTGkdqN061MFMBRFFkF6m7ItG8EUDF7im3iYmJ/uZ0ZvHaOTmQqQAce+rhbRYCqll7GwuRiBOAwwnA4QTgcAJwOAE4Wr4PYBfBO9+uSN8dgGVdrW3XyQIIwzAFUPPiIjOO8t1ha0Cbuu6ctV3j+bB2PjZpmhKAiJQJbKyR6rGwUHhovgigWtfn3qYlsFFEys3lJN9rTZom5wAKXANgTzt9RmDOy+K1zU6l+g6yOQ973qiJZm3WFLP3D5/rBPbNf+6OYssF4Pv+ZlNRwwLs/sjCUwKuyioGfydTffSKqwA869EHAR40FTXs+/7mluSjvbeBWIfqK2l/pAxina+9t9Ut3ubGJEqxuONwyZuDFLlNa72pHTH4O3o+QPYkSXK0EVnCshoJw4HfZPHqZ5qmS4wxRwKAUup+z/O2uTWNw+FwOBwOh8PhcDgcDofD4XA4HA6Hw+FwOBwOAPhf/cwSuviyCW8AAAAASUVORK5CYII=",
	toggle = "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",
	bookmark = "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",
	sparkle = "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",
	key = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEaUlEQVR4nO2bzWteRRSHz02sUtsoSFuwSXGXjctW020F7VYptPix9W9wI8WNtbrTbvxYCDVQLEasC8GFuharO4W6MI1tLdgobbXQguZxcwIhJu+ZuTP3nbn3PQ9kk5l3zpnfuXfumXPnijiO4ziOEwwwDywBt/VvCZgv7ddEACwAN/k/f3oQOmaE+OsslfZxsASID3CrtJ+DJFB8D0AXRIjvS1BuIsX3h3BOgIMqagg3gYXSPg8GF78gLn5BXPyCuPgFcfEL4uIXJDLPd/Fz4uIXxMUvSG3iT3U5eG2omF+KyMOlfZk4Iq98X4JykiC+ByGVyDzfCsLh0vPpFRnF9yDE0iLbqSYz6j1tUs3a0tPekiKkv4JMJMdV7C/hW5JzCRnnMZRB7IRz73CbpvlWRI6KiJ/zsehyh+tHEQ3GscP1w7jbkEH8mCD4cfSN+A63IB3ucIssKU2XgwNTIrIgIkdE5KCIzIvIrIjs1i5/i8hvInJJRL4Xka9E5Lumada2GS8m27mlmYxE/ObTpmmOhc+wUoADwGngaovl4Ir+dm7TmOPY4fY77QT2AO8B91oIv5l7wLs65rh2uP0NAPAC8EcG4bcS9E5E35Qdbv/yemAH8H4msVMIqlAOKq8HHgS+KCD2ZqLKw4PI6/XK7534g6FPy87g0AduDL8Ap4Cngf169+wAZvV/bwDLkWPemVTx90ZkO8vAcd2QWeNOASeAy4FjrwK7rXEHh+b5IZwFdrUYfwb4LNDGyW5mWSm6ww3ZZL0FtC5z6N3wQYCd28C+vLOsGC0RWJxNEX+DrSngQoC9U3lmVznAdEBtZ7nNsjPC5gxwzbD5a8gzpvcAhwOuxuMd2H05wO6Tue2Oi5gr5ymjfVlEPkn0Zys+FJEVo4/lW7XEBOCQ0X5uuzp+Ck3T/CMiHxvdLN+qJSYAVq3km0RfRvG10d6vOs4GYgLwqNH+U6Ivo/jRaLd8q5aYAFi7ztVEX0Zxw2if6dB2pww/faucmAD8ZbTvSfRlFHuNdsu3aokJwHWj/fFEX1LGtnyrlpgA/Gy0H0n0ZRRWnn+pQ9udEhOAi0b7812UBIBpETlhdLN86z/6MtvCEqqN3ZcC7D6R2251aHXyiiHEZSBbSgg8pMW2Uaz0uRgX7LiWGRaNbo+JyEc5BNExFkXkgNF1sYsSSJUAc4EvZN5OCYLebe8E2LkLzOadZeXoccEQLrRZjnTZ+TzQxpluZlkxelZzNVCga1rPvy9g3GngxYDnzDq/A4+MZ9aVARwD1gKFQh+Up4FndBm7H3hA3zEfBd7UPqH8CzxbWoeiAK9FCJabV0vPvzhAA5wrIP5Sjpf+gwDYCZwfo/jngZ2l510Veie8outyV6zpM6S3G67OAZ4Drncg/o2Jf+CGAuwCTuqJtVTuAmcmNtVMAdinp6GtOs5WrACvA/tLz2McjOMz1UNaz1//THVu02eqV/Vdw0X9TPWHiantOI7jOI7jOI7jOI7jOI7jOI7jOM7g+Q+d/nW9B3l4sQAAAABJRU5ErkJggg==",
	move = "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",
	plane = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAALS0lEQVR42u2da0yTWRrHz/u2pbT0RQWhgAgqCIgbMVxEEJ3VaDYqkB1dlHVkjTrEaDIiMlE3mh11HV2dMCJ4wQtIXDMKOGoQ0QpBihoVDXKripeKN3RFRETubc9+2ad7bAq2peV6ni+EQuib3znP//mf55xTEKJBgwYNGjRo0KBBgwYNGjSGUvAoAuOCYRjE5/ORRqPRvrZo0aLRCxcunKxQKF62t7djjDEFZe5gWRbxeP+fr3w+H0VFRbnm5+fvVigUOR4eHgKGYRBCCHEcx1BiFgJvb2/PxMXFTb5z584JjDFWKpVye3t7LXBnZ2f20KFDf6XkeigzJHSEEPL09BSkpKREvXr16i7+X5SWlv5mZ2fHwEDZ2toy9+/fz920adNUSrEH+k7G9OnTh2VmZq77/PnzfzARZWVlWY6OjizA5ziOuX37dnpTU9NbGBQaJsqMtbU1ioqKcr19+3Y6Cb2tra0RY4wrKyvPSaVSlpz5165dO4AxxkeOHImhRA21gDweYllW+72DgwObkJAQ+PTp0yKArtFo1CqVqr29vb0JY4yrqqrOOzk5fTHzb9y4kQq/HxERIYViTKMbmSEh+fn5iRITEyPr6uqqAaRare5Uq9WdGGPc2dnZijHGCoUiB+DzeDwkkUiY69evH8IYY5VK1a5UKuVisRjRATBQ32fNmjUiOzs7gZQZlUrVDuBJ+Hl5edudnZ21M18ikTDFxcX7Mca4paWlHmOM9+7d+2ewqDS60HeJRMLExsb6gGaToDUajZp8raOjoxljjLOzsxPIv0nC7+joaFar1Z0ajUYdFhZmC9lB9V1H311dXXmbN2+e9vjx4wJSZlQqVTvWEwD/zJkzPzIMg6ysrBBCCPn6+gorKyvPwaBBtty9e/ffuu85ZP07qcH+/v7ijIyM7+vr6590JTNdwT979uxGlmWRQCBACCE0YcIE4Zs3b8pJaYKvmzdvnjZk5UffwmnevHkOFy9e3ErOcHLGfg3+uXPnNpHwfXx8rGpra++R0DUajVqtVne2tbU1TpgwQQiSN6RkhgQ/bNgwJjY21ufWrVtpX9P37uCfP3/+7zweTwvf29vb6vXr16WQPWQmYYxxQUHBL0MGvj6ZcXV15W3btm0m2SYAfTcEPAk/JydnCwnfy8vLCv6ubr2A71euXOk16OVHn40MCQnh0tPTV3z69KnWUH3vDv6FCxf+QcIfP3684OXLlyX64MPA1tXVVQ8fPpyBZxyUNpIELxAIUEREhFQmk+3UnY2GznZ98HNzc3/i8/na9/L09OwSPlkHsrKy4gel9dTVdwcHBzY+Pt6/vLw8W7dNYAp4En5eXt52Er6Hh4fgxYsXt7qCT74+f/58x0EzAPr03dvb22rXrl1/AgfyNf9uLPxLly79UyAQaOGPGzdO8Pz585vdwQeJq6mpuSEUCge+9OjT92+++WZ4Wlra8ubm5jpjbKQx8C9fvvwzCX/s2LH8mpqaG93BJ+Xn4MGD0QO6+Oq2CViWRdHR0W5FRUX7TLGRhgTAk8lkO62srLTwxowZw3/27Nm1r8EnMzAoKMhmQNpPlmW/eGipVMpu2LAhuKKi4ndS380Jnpz5V65c+ZdQKNTCd3d35yuVSrkh8OHnlZWV51iWHTjyo0/fx48fL0hKSvr2/fv3j8yp793Bz8/P321tba3NPDc3Nz70/yE7DMmg+Ph4/wFRfPW1CUJDQ7mzZ89uhE0OU/27sfALCgp+IeGPHj2a9+TJk0JD4Ws0GrVGo1G3tbU1uru78/u199f17xzHMdHR0W7k7lFP/Lux8AsLC38ViURa+K6urjzojBoCn5SfoqKiff1W+3X9u5ubGz8uLm4yaGxvgSfBXr16da9YLP4C/qNHj64YA58cgCVLlozpV+5Hn74HBQXZpKSkRH348EHZGzLTFfyioqJ9JPxRo0bxqqurZcbCh8nS2Nj4auTIkWy/yAB9+h4eHi7NzMxcR87u3gRPgpXL5ck2NjbaZ3RxceE9fPjwkrHwyd/PzMxc1+fFV9e/i8VitHr16oklJSUZlvLvxmp+cXHxfolEwsBzOjs7sw8ePLhoCnxy9Tt79my7PpEffTLj7OzM7tixYzboqSVtpDGz9Pr164dI+E5OTqxCocgxFT5Mojdv3pTb2NigPnc/kydPFqWlpS0nj3H0tsx0Bf/kyZOrOY77An5VVdV5U+GTmZyUlPRtn8mPo6MjGx4eLpXJZDtJ/26u/ow54B84cGAxCcgc8En5CQwMtOmzAVizZs0f3r1794B8KDiS0R/gQ2PM2toaIYRQWFiYrSGNNUPhl5aW/iYQCPpWeiQSCRMZGemUk5OzBYqdOfryPYWfmpr6HUIICYVChBBC06ZNs4Vdsp7WI3iP9evXB/Sp99f1vL6+vsKNGzdOhRTXrQW9tcg6fPjwUhJ+aGgoZy740HpQqVTtXl5eVn3u/cEJkQ/B5/PRjBkzhumevbFkYQb4R48e/RsJPyQkhGtsbHxFSkdPAgbw8uXLP/e71oNurwdWmbGxsT5yuTxZdyFmLokC6Tt27NgyEv7UqVMlHz9+fGEu+ORAL1u2zKPfbrxAVug6g0mTJlnv3r17HnnUu6dZAfDT0tKWk/CDg4MlDQ0NNeaED5OlqanpLXkcfUBsLZJOgeM4ZvHixW5nzpz5sbW1tYF0F8aslAF+enr6ChL+lClTbMwNn/T+J06cWDUgN9112xVw2iA+Pt7/3r17p3WzoruCCWAzMjK+J+EHBgbaQLPP3LUGniciIkI6oPd99RVuhmHQnDlz7FNTU78jd8P0LeygtQGyA6eUAwICxFD0zQ0f/t7r169L4crpoDh0pa9wOzo6skuXLh1bWFj4qy4EGIz6+vonDg4O2hH09/cXw8BZ0mUlJiZGDujZb8zGDczqHTt2zIbTCeRglJeXZ3Mcx0ycOFEI8C3V9IPrScHBwZJBc+jKmC6rWCxGc+fOdcjOzk6A6z9wNbS744LmlJ+SkpKMQSM9PZEoT09PwenTp+P0WURLrrDphQvilLKLiwvv/fv3jzo6OpotudcArYfW1tYGT09PwYDw/pYOcD0bNmwI7mlb2VDrKZPJdlL4OtnAcRzz8OHDS3AtyJLys2rVKl9951WHbIALiYiIkFqqAENdqa+vfwKffkIvXOsZhNzc3J8sMQgw+0+dOvXDoLeepjokhmGQh4eHoLW1tcHcew4woAsWLHCh8tNFAJStW7f+0ZxZoHvhgkY3BZllWTRixAimtrb2nrkKMshPSkpK1JD1/sZmQUxMzDhzZQH4fz8/PxG1nwYWZJZlkVwuTzbXqYeKiorfqfMxoiBDVxQ6pqYWZJCfLVu2hFH5McGW7t+/f1FPs6Ctra3Rzc2NT+XHhIJsZ2fHNDQ01JiSBXBQoLi4eD+F34MsWLt2rZ8pfSLysx6o9+9BFggEAlRWVpZlzA4ZZMunT59qB/VnPfRWFsycOXMEbGMOiVMP/XFtcOrUqR8MlSLywoW+mz40TOgTeXt7WzU1Nb392ik88tSDSCRCVH7MKEXbt2+f9bUsgJ/t2bNnPvX+ZizIPB4PiUQipFQq5d31iSA7AgICxFT/LZAFkZGRTl0tzmBQFApFDpzGoPJjgUHoauMG5CchISGQyo8F+0STJk2y7upYfGdnZys99dALWZCcnPwXctbDYPTrz3oYTCtke3t7pra29h4cNQQ5iomJGUflp5cWZytWrPAis+DDhw9K+M8XtPj2khTdvHnzKNjP48ePr6Szv5cHICAgQAwFODw8XEq9fx8MQlZWVnxdXV21SCTqV95/0E8DAF1dXV3W0tJSkZ+f/4zH433xn/Bo0KBBgwYNGjRo0KBBgwYNGjSGSPwXlZABp1/li08AAAAASUVORK5CYII=",
	arrowup = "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",
	ghost = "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",
	camera = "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",
	knife = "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",
	pulse = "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",
	headset = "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",
	code = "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",
	players = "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",
}
ICON_DATA.mascot = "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"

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
	local cacheBump = { home = true, wifi = true, server = true, shield = true, gear = true, layers = true, sliders = true, moon = true, eye = true, layout = true, globe = true, users = true, toggle = true, bookmark = true, sparkle = true, knife = true, pulse = true, headset = true, code = true, players = true }
	local n = 0
	for name, data in pairs(ICON_DATA) do
		local assetVersion = name == "mascot" and "v8" or (cacheBump[name] and "v3" or "v2")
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
					for _, v in ipairs({ "v7", "v6", "v5", "v4", "v3" }) do
						pcall(Env.delfile, "SillyOptimizer/icons/mascot_" .. v .. ".png")
					end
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
	return make("UICorner", { CornerRadius = r == "full" and UDim.new(0.5, 0) or UDim.new(0, r) })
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

-- ícone: imagem desenhada quando o executor permite; senão, versão simples feita com formas
function Ext.icon(parent, name, size, color)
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

-- FFlags (só executor): guarda o valor original e devolve ao desligar
Ext.FF = { orig = {}, owners = {}, ok = {} }
-- a FFlag existe nesta versão do Roblox? (o executor recusa as que não existem)
function Ext.FF.valid(name)
	if not Env.setfflag then
		return false
	end
	local c = Ext.FF.ok[name]
	if c ~= nil then
		return c
	end
	if Env.getfflag then
		local ok, v = pcall(Env.getfflag, name)
		c = ok and v ~= nil and tostring(v) ~= ""
	else
		c = true -- sem getfflag: descobre na hora de aplicar
	end
	Ext.FF.ok[name] = c
	return c
end
function Ext.FF.count(flags)
	local n = 0
	for name in pairs(flags) do
		if Ext.FF.valid(name) then
			n += 1
		end
	end
	return n
end
function Ext.FF.set(owner, flags)
	if not Env.setfflag then
		return false
	end
	local any = false
	for name, value in pairs(flags) do
		if not Ext.FF.valid(name) then
			continue
		end
		if Ext.FF.orig[name] == nil then
			local okG, v = false, nil
			if Env.getfflag then
				okG, v = pcall(Env.getfflag, name)
			end
			Ext.FF.orig[name] = (okG and v ~= nil) and tostring(v) or false
		end
		Ext.FF.owners[name] = owner
		local ok, e = pcall(Env.setfflag, name, tostring(value))
		if ok then
			any = true
		else
			Ext.FF.lastErr = tostring(e)
			Ext.FF.ok[name] = false
		end
	end
	return any, (not any) and ("setfflag: " .. tostring(Ext.FF.lastErr or "recusado")) or nil
end
function Ext.FF.reset(owner, flags)
	if not Env.setfflag then
		return
	end
	for name in pairs(flags) do
		if Ext.FF.owners[name] == owner then
			Ext.FF.owners[name] = nil
			local o = Ext.FF.orig[name]
			if o then
				pcall(Env.setfflag, name, o)
			end
		end
	end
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
	  desc = "Personagens alheios ficam parados (volta ao se mexerem)",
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
		  desc = "Chapéus, cabelos e asas pesados somem (só para você)",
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
	local function ffOption(id, title, desc, flags)
		return {
			id = id, cat = "AVANÇADO · EXECUTOR", title = title, exec = true,
			desc = desc, ffFlags = flags,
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
		{ FIntFRMMinGrassDistance = 0, FIntFRMMaxGrassDistance = 0, FIntRenderGrassDetailStrands = 0 }))
	table.insert(extra, ffOption("ff_shadows", "Sem sombras (forçado)", "Zera a intensidade de todas as sombras",
		{ FIntRenderShadowIntensity = 0 }))
	table.insert(extra, ffOption("ff_voxel", "Congelar luz de voxel", "Para de recalcular a iluminação do mapa",
		{ DFFlagDebugPauseVoxelizer = "true" }))
	table.insert(extra, ffOption("ff_postfx", "Sem pós-processamento (forçado)", "Desliga bloom, blur e cor no motor",
		{ FFlagDisablePostFx = "true" }))
	table.insert(extra, ffOption("ff_lights", "Atualizar menos as luzes", "Luzes locais atualizam bem menos vezes",
		{ FIntRenderLocalLightUpdatesMax = 1, FIntRenderLocalLightUpdatesMin = 1, FIntRenderLocalLightFadeInMs = 0 }))
	table.insert(extra, ffOption("ff_msaa", "Sem antisserrilhado", "Bordas um pouco serrilhadas, mais FPS",
		{ FIntDebugForceMSAASamples = 1 }))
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
		mark.Position = UDim2.new(0.5, 0, 0, 8)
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
			id = id, cat = "AJUSTES DE REDE · FFLAG", tab = "network", title = title, exec = true,
			desc = desc, ffFlags = flags,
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
		ffNet("net_route", "Otimizar rede", "Liga as otimizações de rede internas do Roblox (experimental)",
			{ FFlagOptimizeNetwork = "true", FFlagOptimizeNetworkRouting = "true", FFlagOptimizeNetworkTransport = "true", FFlagOptimizeServerTickRate = "true" }),
		ffNet("net_mtu", "Pacotes menores", "Pode reduzir travadas em Wi-Fi ou 4G instável (experimental)",
			{ DFIntConnectionMTUSize = 900 }),
		ffNet("net_resend", "Reenvio rápido de pacotes", "Recupera mais rápido quando um pacote se perde (experimental)",
			{ FIntRakNetResendBufferArrayLength = 128, DFIntRakNetLoopMs = 1 }),
		ffNet("net_ping", "Ping medido mais vezes", "O jogo reage mais rápido a mudanças de conexão (experimental)",
			{ DFIntRaknetBandwidthPingSendEveryXSeconds = 1, DFIntOptimizePingThreshold = 50 }),
		ffNet("net_update", "Jogadores atualizados mais rápido", "Movimento dos outros mais fluido (experimental)",
			{ DFIntPlayerNetworkUpdateRate = 60, DFIntPlayerNetworkUpdateQueueSize = 20 }),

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
		  desc = Env.studio and "Indisponível no Studio" or "Depois de 30 s com ping alto, entra num servidor melhor",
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
						-- FFlag que não existe nesta versão: some da lista em vez de ficar dando erro
						if opt.ffFlags and Ext.FF.count(opt.ffFlags) == 0 then
							opt.locked = true
							Active[id] = false
							local row = G.OptionRows[id]
							task.defer(function()
								if row and row.frame then
									row.frame.Visible = false
								end
								if Hooks.toast then
									Hooks.toast(T("Esse ajuste não existe na sua versão do Roblox · removido da lista"), C.Warn)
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
	{ id = "soft", name = "Soft", level = 1, quality = 5, list = softList, accent = C.Gold,
	  desc = "Mantém o visual bonito. Tira neblina, pós-processamento, água animada e sombras globais." },
	{ id = "medium", name = "Medium", level = 2, quality = 3, list = mediumList, accent = C.Peach,
	  desc = "Equilíbrio entre visual e FPS. Soma partículas, fogo, grama e sombra dos objetos." },
	{ id = "high", name = "High", level = 3, quality = 1, list = extremeList, accent = C.Salmon,
	  desc = "FPS alto. Remove luzes, atmosfera e céu, deixa materiais lisos e malhas simples." },
	{ id = "extreme", name = "Extreme", level = 4, quality = 1, list = potatoList, accent = C.Pink,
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
		map[opt.id] = inList[opt.id] == true and not opt.locked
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

function Ext.captureList(lst)
	local cap = { on = {}, choices = {} }
	for _, opt in ipairs(lst) do
		if Active[opt.id] then
			table.insert(cap.on, opt.id)
		end
		if opt.choices then
			cap.choices[opt.id] = opt.choices[opt.choiceIndex]
		end
	end
	return cap
end

function Ext.applyList(lst, cap)
	if type(cap) ~= "table" then
		return
	end
	local on = {}
	for _, id in ipairs(type(cap.on) == "table" and cap.on or {}) do
		on[id] = true
	end
	if type(cap.choices) == "table" then
		for _, opt in ipairs(lst) do
			local v = opt.choices and cap.choices[opt.id]
			if v ~= nil then
				setChoice(opt, v)
			end
		end
	end
	local map = {}
	for _, opt in ipairs(lst) do
		map[opt.id] = on[opt.id] == true and not opt.locked
	end
	setOptions(map)
end

function Ext.captureTweaks()
	local cap = Ext.captureList(OPTIONS)
	cap.preset = State.preset and State.preset.id or nil
	return cap
end

function Ext.applyTweaks(cap)
	if type(cap) ~= "table" then
		return
	end
	Ext.applyList(OPTIONS, cap)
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
	}, { corner(12) })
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
	local api = { index = cfg.index or 1, frame = f }
	local function paint(dir)
		value.Text = cfg.fmt(cfg.choices[api.index])
		minus.TextColor3 = api.index > 1 and accent or C.Off
		plus.TextColor3 = api.index < #cfg.choices and accent or C.Off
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
	minus.Activated:Connect(function()
		api.Set(api.index - 1)
	end)
	plus.Activated:Connect(function()
		api.Set(api.index + 1)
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
		BackgroundColor3 = C.Surface2:Lerp(accent, 0.12),
		BorderSizePixel = 0,
		Parent = f,
	}, { corner(8) })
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
			tween(b, instant and 0 or 0.2, { TextColor3 = i == api.index and accent or C.Dim })
		end
	end
	for i, label in ipairs(cfg.items) do
		local b = make("TextButton", {
			Text = T(label),
			Font = F.Bold,
			TextSize = 12,
			TextColor3 = C.Dim,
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
			return C.Surface:Lerp(accent, 0.16), accent
		elseif style == "danger" then
			return C.Surface:Lerp(C.Warn, 0.16), C.Warn
		elseif style == "dangerFilled" then
			return C.Warn, C.Ink
		end
		return C.Surface2, C.Text
	end
	local style = cfg.style or "filled"
	local bg, fg = colors(style)
	local edge = stroke((style == "filled" or style == "dangerFilled") and C.White or accent, 1, (style == "filled" or style == "dangerFilled") and 0.78 or 0.62)
	local b = make("TextButton", {
		Text = T(cfg.text),
		Font = F.Bold,
		TextSize = cfg.textSize or 13,
		TextColor3 = fg,
		BackgroundColor3 = bg,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Size = cfg.size,
		Position = cfg.position or UDim2.new(),
		AnchorPoint = cfg.anchor or Vector2.zero,
		LayoutOrder = cfg.order or 0,
		Parent = parent,
	}, { corner(cfg.radius or 12), edge })
	local sc = make("UIScale", { Parent = b })
	local api = { inst = b, base = bg, edge = edge, Activated = b.Activated }
	b.MouseEnter:Connect(function()
		tween(b, 0.15, { BackgroundColor3 = api.base:Lerp(C.White, 0.1) })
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
	function api.SetStyle(style, label, newAccent)
		accent = newAccent or accent
		local bg2, fg2 = colors(style)
		api.base = bg2
		tween(b, 0.25, { BackgroundColor3 = bg2, TextColor3 = fg2 })
		tween(edge, 0.25, { Color = (style == "filled" or style == "dangerFilled") and C.White or accent, Transparency = (style == "filled" or style == "dangerFilled") and 0.78 or 0.58 })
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
	make("Frame", { Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = f }, { corner("full") })
	text({
		Text = title,
		Font = F.Bold,
		TextSize = 11,
		TextColor3 = accent:Lerp(C.Sub, 0.22),
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -30, 0, 14),
		Parent = f,
	})
	make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = f })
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
	end
	function r.Set(v)
		if sw.value ~= v then
			sw.Set(v, true)
			r.SetOn(v)
		end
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
G.WIN_W, G.WIN_H = 1000, (Env.touch and 580 or 640)
G.SIDE_W, G.HEAD_H = 190, 100
G.TAB_H, G.TAB_GAP = (Env.touch and 52 or 48), (Env.touch and 4 or 5)
G.SUB_Y = 58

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
	  title = "Escolha seu tema", sub = "Duas identidades visuais para o Silly Optimizer" },
	{ id = "presets", name = "Presets", kicker = "PRESETS", accent = C.Salmon,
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

local Window = make("CanvasGroup", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Bg,
	BorderSizePixel = 0,
	GroupTransparency = 1,
	Parent = G.Holder,
}, { corner(22), stroke(C.Stroke, 1, 0) })

-- menu lateral
G.Sidebar = make("Frame", {
	Size = UDim2.new(0, G.SIDE_W, 1, 0),
	BackgroundColor3 = C.Side,
	BorderSizePixel = 0,
	Parent = Window,
}, { corner(22) })
make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0, 24, 1, 0),
	BackgroundColor3 = C.Side,
	BorderSizePixel = 0,
	Parent = G.Sidebar,
})
make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = C.Stroke,
	BorderSizePixel = 0,
	Parent = G.Sidebar,
})
G.Brand = make("Frame", {
	Size = UDim2.new(1, 0, 0, 76),
	BackgroundTransparency = 1,
	Active = true,
	Parent = G.Sidebar,
})
Ext.run(function()
	local tile, mark = brandTile(G.Brand, 44, 13, 27)
	tile.Position = UDim2.fromOffset(16, 15)
	make("UIStroke", { Color = C.White, Transparency = 0.72, Thickness = 1, Parent = tile })
	text({ Text = "Silly Optimizer", Font = F.Heavy, TextSize = 16, Position = UDim2.fromOffset(72, 17), Size = UDim2.fromOffset(112, 20), Parent = G.Brand })
	text({ Text = "PERFORMANCE TOOLKIT", Font = F.Semi, TextSize = 8, TextColor3 = C.Dim, Position = UDim2.fromOffset(73, 39), Size = UDim2.fromOffset(110, 13), Parent = G.Brand })
	local version = make("Frame", { Position = UDim2.fromOffset(73, 55), Size = UDim2.fromOffset(38, 15), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = G.Brand }, { corner("full"), stroke(C.Stroke, 1, 0.25) })
	text({ Text = "v" .. VERSION, Font = F.Bold, TextSize = 8, TextColor3 = C.Salmon, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = version })
	make("Frame", { Position = UDim2.new(0, 14, 1, -1), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = C.Stroke, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = G.Brand })
end)

G.TabHolder = make("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 82),
	Size = UDim2.new(1, -20, 1, -132),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	CanvasSize = UDim2.fromOffset(0, #TABS * (G.TAB_H + G.TAB_GAP)),
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Parent = G.Sidebar,
})
G.Indicator = make("Frame", {
	Size = UDim2.new(1, 0, 0, G.TAB_H),
	BackgroundColor3 = TABS[1].accent,
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Parent = G.TabHolder,
}, { corner(12) })
G.IndicatorBar = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.5, 0),
	Size = UDim2.fromOffset(3, 18),
	BackgroundColor3 = TABS[1].accent,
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
	local col = tab.accent:Lerp(C.Bg, 0.45)
	local soft = tab.accent:Lerp(C.Bg, 0.7)
	local m = make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 18),
		Size = UDim2.fromOffset(110, 64),
		BackgroundTransparency = 1,
		Parent = page,
	})
	local sc = make("UIScale", { Parent = m })
	local parts = {}
	local function box(x, y, w, h, color, r, rot)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			Rotation = rot or 0,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = m,
		}, { corner(r or "full") })
		parts[#parts + 1] = f
		return f
	end
	local function ring(x, y, d, color, th)
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(d, d),
			BackgroundTransparency = 1,
			Parent = m,
		}, { corner("full"), stroke(color, th or 2, 0) })
		parts[#parts + 1] = f
		return f
	end
	local id = tab.id
	if id == "home" then
		ring(80, 32, 60, soft, 2)
		ring(80, 32, 40, col, 2)
		box(80, 32, 12, 12, tab.accent)
		box(108, 10, 8, 8, col)
	elseif id == "presets" then
		for k = 1, 4 do
			box(40 + k * 14, 58 - k * 6, 9, k * 12, k == 4 and tab.accent or col, 3)
		end
	elseif id == "tweaks" then
		for k, x in ipairs({ 0.3, 0.75, 0.5 }) do
			box(70, 10 + k * 13, 70, 4, soft)
			box(35 + x * 70, 10 + k * 13, 10, 10, k == 2 and tab.accent or col)
		end
	elseif id == "farm" then
		box(70, 32, 46, 46, col)
		box(98, 16, 22, 22, tab.accent)
		box(104, 12, 18, 18, C.Bg:Lerp(tab.accent, 0.12))
	elseif id == "server" then
		for k = 1, 4 do
			box(48 + k * 13, 56 - k * 5, 8, k * 10, k <= 3 and tab.accent or soft, 3)
		end
		box(104, 50, 8, 8, col)
	elseif id == "network" then
		ring(78, 44, 48, soft, 2)
		ring(78, 44, 30, col, 2)
		box(78, 62, 9, 9, tab.accent)
		box(104, 14, 7, 7, tab.accent)
	elseif id == "friends" then
		for k, x in ipairs({ 54, 78, 102 }) do
			box(x, 23, 15, 15, k == 2 and tab.accent or col)
			box(x, 48, 22, 18, k == 2 and soft or col, 7)
		end
	elseif id == "universal" then
		box(78, 32, 5, 54, tab.accent, 2)
		box(78, 32, 54, 5, col, 2)
		box(78, 32, 16, 16, soft, 5, 45)
		box(108, 12, 7, 7, tab.accent)
	elseif id == "murder" then
		box(82, 27, 10, 36, tab.accent, 4, 35)
		box(66, 45, 22, 6, col, 3, 35)
		box(53, 57, 9, 18, soft, 3, 35)
	elseif id == "visual" then
		local cs = { C.Gold, C.Peach, C.Salmon, C.Pink }
		for k, c2 in ipairs(cs) do
			box(28 + k * 16, 32, 34, 34, c2:Lerp(C.Bg, 0.35))
		end
	elseif id == "audio" then
		for k, h in ipairs({ 14, 30, 22, 40, 26, 34, 16 }) do
			box(22 + k * 11, 32, 6, h, k == 4 and tab.accent or col, 3)
		end
	elseif id == "protect" then
		box(78, 30, 44, 50, col, 14)
		box(70, 34, 4, 14, tab.accent, 2, -45)
		box(82, 30, 4, 24, tab.accent, 2, 40)
	elseif id == "hud" then
		for r = 0, 1 do
			for k = 0, 2 do
				box(48 + k * 24, 20 + r * 22, 20, 16, (r == 0 and k == 0) and tab.accent or col, 5)
			end
		end
	elseif id == "config" then
		for k = 0, 7 do
			local a = k * math.pi / 4
			box(78 + math.cos(a) * 22, 32 + math.sin(a) * 22, 8, 8, k % 2 == 0 and tab.accent or col, 2)
		end
		ring(78, 32, 30, soft, 3)
		ring(78, 32, 12, tab.accent, 2)
	elseif id == "profiles" then
		box(64, 32, 48, 48, soft, 7, -8)
		box(85, 32, 48, 48, col, 7, 7)
		box(85, 20, 19, 4, tab.accent, 2)
		box(85, 32, 25, 3, C.Bg, 2)
		box(85, 41, 18, 3, C.Bg, 2)
	elseif id == "fab" then
		ring(78, 32, 56, soft, 2)
		ring(78, 32, 36, tab.accent, 2)
		box(78, 32, 11, 11, col)
		box(105, 13, 16, 4, tab.accent, 2, -45)
		box(112, 7, 7, 7, tab.accent, 2, -45)
	else
		for k = 0, 2 do
			box(78, 32, 8, 46, col, 3, k * 60)
		end
		box(78, 32, 30, 30, col)
		box(78, 32, 12, 12, C.Bg)
	end
	return m, sc, parts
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
	home = "home", players = "players", themes = "sparkle", network = "wifi", visual = "eye", audio = "headset", server = "server",
	protect = "shield", presets = "layers", tweaks = "sliders", farm = "moon", hud = "layout",
	friends = "users", config = "toggle", profiles = "bookmark", fab = "sparkle", universal = "globe", murder = "knife",
}
Ext.PIC = PIC
-- A mesma família de ícones lineares é usada no menu lateral, cabeçalhos e sub-abas.
local SIDE_PIC = {
	home = "home", optimize = "pulse", visual = "eye", audio = "headset",
	server = "server", protect = "shield", custom = "code",
}
local GLYPH = {
	home = "home", players = "players", themes = "spark", optimize = "pulse", presets = "spark", tweaks = "sliders", farm = "battery", network = "wifi",
	visual = "eye", hud = "panel", audio = "headset", server = "server",
	friends = "people", protect = "lock", config = "gear", profiles = "card", fab = "target",
	universal = "spark", murder = "knife", camera = "camera",
}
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
	local sideTileSize = Env.touch and 44 or 40
	local sideIconSize = Env.touch and 36 or 33
	local sideLabelX = sideTileSize + 20
	local tile = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(sideTileSize, sideTileSize),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = b,
	}, { corner(13), stroke(C.Stroke, 1, 0.16) })
	local tileScale = make("UIScale", { Parent = tile })
	local img = Ext.icon(tile, SIDE_PIC[grp.id], sideIconSize, Color3.new(1, 1, 1))
	local fg, holes = {}, {}
	if not img then
		local _
		_, fg, holes = Ext.drawIcon(tile, GLYPH[grp.id] or grp.icon, sideIconSize)
		for _, f in ipairs(fg) do
			f.BackgroundColor3 = grp.accent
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
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = b,
	})
	local badge, badgeText = Pill(b, "", grp.accent, 8)
	badge.Size = UDim2.fromOffset(0, 18)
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
	G.MainUI[gi] = { btn = b, tile = tile, tileScale = tileScale, img = img, fg = fg, holes = holes, label = label, badge = badge, badgeText = badgeText }
end

-- páginas (uma por sub-aba): estrutura visual comum, acento e ícone próprios para cada página
for i, tab in ipairs(TABS) do
	local grp = GROUPS[G.groupOf[i]]
	local grouped = #grp.subs > 1
	local isHomeGroup = grp.id == "home"
	local isSettingsPage = tab.id == "config" or tab.id == "profiles" or tab.id == "fab"
	G.pageY[i] = isHomeGroup and 0 or (grouped and G.SUB_Y or 0)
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
	if isHomeGroup then
		-- Home, Players, Temas e as páginas de Configurações compartilham as barras superiores.
		local bodyY = isSettingsPage and (Env.touch and 118 or 112) or (Env.touch and 70 or 64)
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
		local banner = make("Frame", {
			Position = UDim2.fromOffset(18, 8),
			Size = UDim2.new(1, -36, 0, 76),
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
			Parent = page,
		}, { corner(17), stroke(C.Stroke, 1, 0.08) })
		make("UIGradient", {
			Rotation = 0,
			Color = ColorSequence.new(C.Surface:Lerp(tab.accent, 0.16), C.Surface:Lerp(C.Bg, 0.14)),
			Transparency = NumberSequence.new(0.08, 0.16),
			Parent = banner,
		})
		make("Frame", {
			Position = UDim2.fromOffset(0, 18),
			Size = UDim2.fromOffset(3, 40),
			BackgroundColor3 = tab.accent,
			BorderSizePixel = 0,
			Parent = banner,
		}, { corner("full") })
		local tile = make("Frame", {
			Position = UDim2.fromOffset(15, 17),
			Size = UDim2.fromOffset(42, 42),
			BackgroundColor3 = C.Surface2:Lerp(tab.accent, 0.13),
			BorderSizePixel = 0,
			Parent = banner,
		}, { corner(13), stroke(tab.accent, 1, 0.42) })
		local iconId = PIC[tab.id] or PIC[grp.id]
		local iconImg = Ext.icon(tile, iconId, 23, tab.accent)
		if not iconImg then
			local _, fg, holes = Ext.drawIcon(tile, GLYPH[tab.id] or grp.icon, 23)
			for _, p in ipairs(fg) do p.BackgroundColor3 = tab.accent end
			for _, p in ipairs(holes) do p.BackgroundColor3 = C.Surface2 end
		end
		text({ Text = tab.kicker, Font = F.Bold, TextSize = 9, TextColor3 = tab.accent, Position = UDim2.fromOffset(70, 12), Size = UDim2.new(1, -210, 0, 12), Parent = banner })
		local titleLabel = text({ Text = tab.title, Font = F.Heavy, TextSize = 21, Position = UDim2.fromOffset(70, 25), Size = UDim2.new(1, -205, 0, 25), TextTruncate = Enum.TextTruncate.AtEnd, Parent = banner })
		text({ Text = tab.sub, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(70, 51), Size = UDim2.new(1, -205, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = banner })
		local motif, motifScale, motifParts = Ext.buildMotif(banner, tab)
		motif.Position = UDim2.new(1, -12, 0, 6)
		motif.Size = UDim2.fromOffset(118, 64)
		G.TabUI[i].motif, G.TabUI[i].motifScale, G.TabUI[i].motifParts, G.TabUI[i].title = motif, motifScale, motifParts, titleLabel
		local bodyY = grouped and 96 or 100
		local body = make("ScrollingFrame", {
			Position = UDim2.fromOffset(0, bodyY),
			Size = UDim2.new(1, 0, 1, -bodyY),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = tab.accent,
			ScrollBarImageTransparency = 0.48,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = page,
		}, { pad(20, 5, 20, 22), list(Enum.FillDirection.Vertical, 10) })
		G.Pages[i], G.Bodies[i] = page, body
	end
end

-- Barra horizontal: item ativo expande com animação; os demais recolhem sem perder área de toque.
function Ext.subBar(cfg)
	local n = #cfg.items
	local activeW = cfg.activeWidth or cfg.itemW or (Env.touch and 164 or 154)
	local compactW = cfg.compactWidth or (Env.touch and 58 or 54)
	local h = Env.touch and 54 or 48
	local totalW = activeW + math.max(0, n - 1) * compactW
	local f = make("Frame", {
		Position = cfg.position or UDim2.fromOffset(G.SIDE_W + 20, 12),
		Size = UDim2.fromOffset(totalW, h),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Visible = cfg.visible == true,
		Parent = cfg.parent or Window,
	}, { corner(14), stroke(C.Stroke, 1, 0.08) })
	local pill = make("Frame", {
		Size = UDim2.fromOffset(activeW - 6, h - 6),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = f,
	}, { corner(11), stroke(C.Stroke, 1, 0.16) })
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
		local holderSize = Env.touch and 26 or 24
		local iconHolder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(i == 1 and 28 or w / 2, h / 2),
			Size = UDim2.fromOffset(holderSize, holderSize),
			BackgroundTransparency = 1, ZIndex = 3, Parent = b,
		})
		local ifg, iholes = {}, {}
		local iconSize = Env.touch and 25 or 23
		local iconColor = i == 1 and C.Text or C.Dim
		local iimg = Ext.icon(iconHolder, it.pic, iconSize, iconColor)
		if not iimg then
			local _
			_, ifg, iholes = Ext.drawIcon(iconHolder, it.glyph, iconSize)
			for _, part in ipairs(ifg) do part.BackgroundColor3 = iconColor end
			for _, part in ipairs(iholes) do part.BackgroundColor3 = C.Surface2 end
		end
		local label = text({
			Text = it.name, Font = F.Semi, TextSize = Env.touch and 13 or 12,
			TextColor3 = iconColor, TextTransparency = i == 1 and 0 or 1,
			Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -58, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = b,
		})
		items[i] = { button = b, iconHolder = iconHolder, fg = ifg, holes = iholes, img = iimg, label = label }
		b.Activated:Connect(function()
			if cfg.onChange then cfg.onChange(i) end
		end)
		x += w
	end
	function api.Set(i, instant)
		i = math.clamp(tonumber(i) or 1, 1, n)
		if api.index == i then return end
		api.index = i
		local d = instant and 0 or 0.40
		local xPos = 0
		for k, it in ipairs(items) do
			local selected = k == i
			local w = selected and activeW or compactW
			local style, direction = EASE.Back, DIR.Out
			tween(it.button, d, {
				Position = UDim2.fromOffset(xPos, 0),
				Size = UDim2.fromOffset(w, h),
				BackgroundTransparency = 1,
			}, style, direction)
			tween(it.iconHolder, d, { Position = UDim2.fromOffset(selected and 28 or w / 2, h / 2) }, style, direction)
			tween(it.label, d * 0.88, {
				Position = UDim2.fromOffset(selected and 52 or 0, 0),
				Size = UDim2.new(1, selected and -58 or 0, 1, 0),
				TextTransparency = selected and 0 or 1,
				TextColor3 = selected and C.Text or C.Dim,
			}, EASE.Quint, DIR.Out)
			if it.img then tween(it.img, d, { ImageColor3 = selected and C.Text or C.Dim }) end
			for _, p in ipairs(it.fg) do tween(p, d, { BackgroundColor3 = selected and C.Text or C.Dim }) end
			for _, p in ipairs(it.holes) do p.BackgroundColor3 = C.Surface2 end
			if selected then
				tween(pill, d, { Position = UDim2.fromOffset(xPos + 3, 3), Size = UDim2.fromOffset(w - 6, h - 6) }, style, direction)
			end
			xPos += w
		end
	end
	-- A primeira seleção é desenhada imediatamente; as próximas sempre animam.
	api.Set(1, true)
	return api
end

for gi, grp in ipairs(GROUPS) do
	if #grp.subs > 1 and grp.id ~= "home" then
		local sub = {}
		for _, id in ipairs(grp.subs) do
			sub[#sub + 1] = { id = id, name = TABS[G.TI[id]].name, glyph = GLYPH[id] or "home", pic = PIC[id] }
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
		{ name = "Home", glyph = "home", pic = PIC.home },
		{ name = "Players", glyph = "players", pic = PIC.players },
		{ name = "Temas", glyph = "spark", pic = PIC.themes },
		{ name = "Configurações", glyph = "gear", pic = PIC.config },
	},
	activeWidth = Env.touch and 170 or 160,
	compactWidth = Env.touch and 58 or 54,
	position = UDim2.fromOffset(G.SIDE_W + 20, 12),
	parent = Window,
	visible = false,
	onChange = function(k)
		local targets = { G.TI.home, G.TI.players, G.TI.themes, G.TI.config }
		selectTab(targets[k], false)
	end,
})

G.SettingsNav = Ext.subBar({
	items = {
		{ name = "Geral", glyph = "gear", pic = PIC.config },
		{ name = "Perfis", glyph = "card", pic = PIC.profiles },
		{ name = "Botão", glyph = "spark", pic = PIC.fab },
	},
	activeWidth = Env.touch and 146 or 136,
	compactWidth = Env.touch and 58 or 54,
	position = UDim2.fromOffset(G.SIDE_W + 20, 62),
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

local CloseBtn = make("TextButton", {
	Text = "",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 18),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = C.Surface2,
	BorderSizePixel = 0,
	Visible = true, -- botão X adicional; FAB e tecla continuam funcionando
	Parent = Window,
}, { corner("full") })
G.CloseBars = {}
for _, rot in ipairs({ 45, -45 }) do
	G.CloseBars[#G.CloseBars + 1] = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(12, 2),
		Rotation = rot,
		BackgroundColor3 = C.Sub,
		BorderSizePixel = 0,
		Parent = CloseBtn,
	}, { corner("full") })
end
CloseBtn.MouseEnter:Connect(function()
	tween(CloseBtn, 0.15, { BackgroundColor3 = C.Surface:Lerp(C.Warn, 0.3) })
	for _, b in ipairs(G.CloseBars) do
		tween(b, 0.15, { BackgroundColor3 = C.Text })
	end
end)
CloseBtn.MouseLeave:Connect(function()
	tween(CloseBtn, 0.2, { BackgroundColor3 = C.Surface2 })
	for _, b in ipairs(G.CloseBars) do
		tween(b, 0.2, { BackgroundColor3 = C.Sub })
	end
end)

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
		if navIndex then G.HomeNav.Set(navIndex, instant == true) end
		local settingsIndex = ({ [G.TI.config] = 1, [G.TI.profiles] = 2, [G.TI.fab] = 3 })[i]
		G.SettingsNav.frame.Visible = settingsIndex ~= nil
		if settingsIndex then G.SettingsNav.Set(settingsIndex, instant == true) end
	end
	local d = instant and 0 or 0.4
	tween(G.Indicator, d, { Position = UDim2.fromOffset(0, (g - 1) * (G.TAB_H + G.TAB_GAP)), BackgroundColor3 = GROUPS[g].accent })
	tween(G.IndicatorBar, d, { BackgroundColor3 = GROUPS[g].accent })
	for gi, ui in ipairs(G.MainUI) do
		local sel = gi == g
		local acc = GROUPS[gi].accent
		tween(ui.label, d * 0.6, { TextColor3 = sel and C.Text or C.Sub })
		tween(ui.tile, d, { BackgroundColor3 = sel and C.Surface2:Lerp(C.Text, 0.075) or C.Surface2 })
		if ui.img then
			tween(ui.img, d, { ImageColor3 = sel and C.Text or C.Dim })
		end
		for _, f in ipairs(ui.fg) do
			tween(f, d, { BackgroundColor3 = sel and C.Text or C.Dim })
		end
		for _, f in ipairs(ui.holes) do
			tween(f, d, { BackgroundColor3 = sel and acc or C.Surface2 })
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
		r.Set(Active[id])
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
			toast(T(opt.desc or "Indisponível"), C.Warn)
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
G.FpsHistory, G.HIST = {}, 36
G.fpsValue, G.frameMs = 60, 16.7

local function getPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(v) == "number" and v > 0 then
		return v
	end
	local ok2, p = pcall(function()
		return LocalPlayer:GetNetworkPing() * 1000
	end)
	if ok2 and type(p) == "number" and p > 0 then
		return p
	end
	return nil
end

local function fpsColor(fps)
	return fps >= 55 and C.Good or (fps >= 30 and C.Gold or C.Warn)
end

Ext.run(function()
	local tab, body = TABS[G.TI.presets], G.Bodies[G.TI.presets]
	local A = tab.accent

	-- cartão de desempenho ao vivo
	local perf = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 122),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = body,
	}, { corner(16), stroke(C.Stroke, 1, 0) })
	text({ Text = "DESEMPENHO AGORA", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(200, 14), Parent = perf })
	local fpsRow = make("Frame", {
		Position = UDim2.fromOffset(16, 30),
		Size = UDim2.new(0.5, -16, 0, 48),
		BackgroundTransparency = 1,
		Parent = perf,
	}, { list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom) })
	local fpsBig = text({ LayoutOrder = 1, Text = "60", Font = F.Heavy, TextSize = 44, TextColor3 = C.Good, Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, Parent = fpsRow })
	text({ LayoutOrder = 2, Text = "FPS", Font = F.Bold, TextSize = 14, TextColor3 = C.Sub, Size = UDim2.fromOffset(40, 26), Parent = fpsRow })
	local info = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 88), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = perf })
	local spark = make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -18),
		Size = UDim2.new(0.48, 0, 0, 74),
		BackgroundTransparency = 1,
		Parent = perf,
	}, { list(Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom) })
	local bars = {}
	for i = 1, G.HIST do
		bars[i] = make("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / G.HIST, -2, 0.04, 0),
			BackgroundColor3 = A,
			BackgroundTransparency = 0.65,
			BorderSizePixel = 0,
			Parent = spark,
		}, { corner(2) })
	end

	G.TabTick[G.TI.presets] = function()
		local fps = math.floor(G.fpsValue + 0.5)
		fpsBig.Text = tostring(fps)
		fpsBig.TextColor3 = fpsColor(fps)
		local ping = getPing()
		local n = countActive(OPTIONS)
		info.Text = (ping and ("Ping " .. math.floor(ping + 0.5) .. " ms  ·  ") or "")
			.. n .. (n == 1 and " otimização ativa" or " otimizações ativas")
		local maxv = 60
		for _, v in ipairs(G.FpsHistory) do
			maxv = math.max(maxv, v)
		end
		local offset = G.HIST - #G.FpsHistory
		for i = 1, G.HIST do
			local v = G.FpsHistory[i - offset]
			local h = v and math.clamp(v / maxv, 0.04, 1) or 0.04
			bars[i].Size = UDim2.new(1 / G.HIST, -2, h, 0)
			bars[i].BackgroundTransparency = (i == G.HIST) and 0 or 0.65
			bars[i].BackgroundColor3 = v and fpsColor(v):Lerp(A, 0.5) or C.Surface2
		end
	end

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
		local card = make("Frame", {
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 262),
			BackgroundColor3 = C.Surface:Lerp(A, 0.05),
			BorderSizePixel = 0,
			Parent = body,
		}, { corner(18) })
		local cst = stroke(C.White, 1.5, 0)
		cst.Parent = card
		make("UIGradient", { Rotation = 20, Color = G.BRAND, Parent = cst })
		make("UIScale", { Parent = card })
		text({ Text = "FEITO PARA ESTE JOGO", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.new(1, -36, 0, 14), Parent = card })
		local gameLabel = text({ Text = "…", Font = F.Heavy, TextSize = 18, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(1, -36, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		text({
			Text = "O benchmark testa o que pesa aqui e monta dois presets: Competitivo (visão limpa) e Desempenho (mais FPS). Texturas e materiais ficam com você.",
			TextSize = 12, TextColor3 = C.Sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(18, 58), Size = UDim2.new(1, -36, 0, 32), Parent = card,
		})

		-- três caixinhas: original / competitivo / desempenho
		local boxes = {}
		local BOX = { { "Original", nil }, { "Competitivo", "competitive" }, { "Desempenho", "performance" } }
		for k, info in ipairs(BOX) do
			local b = make("TextButton", {
				Text = "",
				AutoButtonColor = false,
				Position = UDim2.new((k - 1) / 3, k == 1 and 18 or 6, 0, 98),
				Size = UDim2.new(1 / 3, k == 1 and -24 or (k == 3 and -24 or -12), 0, 60),
				BackgroundColor3 = C.Surface2,
				BorderSizePixel = 0,
				Parent = card,
			}, { corner(12) })
			local bst = stroke(C.Stroke, 1, 0)
			bst.Parent = b
			text({ Text = info[1], Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -24, 0, 14), Parent = b })
			local v = text({ Text = "—", Font = F.Heavy, TextSize = 20, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 24), Parent = b })
			boxes[k] = { btn = b, value = v, stroke = bst, key = info[2] }
		end

		local benchBtn = Button(card, { text = "Iniciar benchmark", style = "filled", accent = A, size = UDim2.new(0.5, -24, 0, 34), position = UDim2.fromOffset(18, 170) })
		local saveBtn = Button(card, { text = "Salvar ajustes atuais", style = "tinted", accent = A, size = UDim2.new(0.5, -24, 0, 34), anchor = Vector2.new(1, 0), position = UDim2.new(1, -18, 0, 170) })

		-- progresso do teste (aparece no lugar dos botões)
		local prog = make("Frame", { Position = UDim2.fromOffset(18, 166), Size = UDim2.new(1, -36, 0, 42), BackgroundTransparency = 1, Visible = false, Parent = card })
		local progText = text({ Text = "", Font = F.Bold, TextSize = 12, TextColor3 = C.Text, Size = UDim2.new(1, -110, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = prog })
		local progTrack = make("Frame", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, -110, 0, 6), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = prog }, { corner("full") })
		local progFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.White, BorderSizePixel = 0, Parent = progTrack }, { corner("full"), make("UIGradient", { Color = G.BRAND }) })
		local cancelBtn = Button(prog, { text = "Cancelar", style = "ghost", size = UDim2.fromOffset(96, 32), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0) })

		text({ Text = "Ao entrar neste jogo", Font = F.Bold, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 222), Size = UDim2.new(0.4, -18, 0, 28), Parent = card })
		local AUTO = { false, "competitive", "performance", "custom" }
		local autoSeg
		autoSeg = Segmented(card, {
			items = { "Nada", "Competitivo", "Desempenho", "Meu preset" },
			accent = A,
			size = UDim2.new(0.6, -18, 0, 32),
			anchor = Vector2.new(1, 0),
			position = UDim2.new(1, -18, 0, 220),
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
				if key then
					toast("Será aplicado sozinho quando você entrar neste jogo", A)
				end
				scheduleSave()
			end,
		})

		local function paint()
			local e = Ext.Games[GKEY]
			local fps = e and type(e.fps) == "table" and e.fps or {}
			local vals = { fps.base, fps.comp, fps.perf }
			for k, bx in ipairs(boxes) do
				local v = vals[k]
				bx.value.Text = v and (math.floor(v + 0.5) .. " FPS") or "—"
				if k > 1 and v and vals[1] then
					local pct = math.floor((v / math.max(vals[1], 1) - 1) * 100 + 0.5)
					bx.value.Text = bx.value.Text .. (pct >= 0 and ("  +" .. pct .. "%") or ("  " .. pct .. "%"))
				end
				bx.value.TextColor3 = (k > 1 and v) and A or C.Text
			end
			local idx = 1
			for i2, key in ipairs(AUTO) do
				if key and e and e.auto == key then
					idx = i2
				end
			end
			autoSeg.Set(idx, true)
		end

		for k, bx in ipairs(boxes) do
			if bx.key then
				bx.btn.Activated:Connect(function()
					local e = Ext.Games[GKEY]
					if not e or type(e[bx.key]) ~= "table" then
						toast("Rode o benchmark primeiro", C.Warn)
						return
					end
					Ext.applyTweaks(e[bx.key])
					burst(card, UDim2.new((k - 0.5) / 3, 0, 0, 128), 6, 40)
					toast(T("Preset") .. " " .. T(BOX[k][1]) .. " " .. T("aplicado"), A)
				end)
			end
		end

		saveBtn.Activated:Connect(function()
			local e = entry()
			e.custom = Ext.captureTweaks()
			e.auto = "custom"
			e.name = Ext.gameName
			paint()
			scheduleSave()
			burst(card, UDim2.new(0.75, 0, 0, 186), 6, 40)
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
		local NEVER = { materials = true, textures = true, render_dist = true, fps_unlock = true }

		local bench = { running = false, token = 0 }
		local function setRunning(v)
			bench.running = v
			prog.Visible = v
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
			local snapshot = Ext.captureTweaks()
			local all = {}
			for _, opt in ipairs(OPTIONS) do
				all[opt.id] = false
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
				Ext.applyTweaks(snapshot)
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
			for _, id in ipairs({ "anim_others", "accessories", "quality" }) do
				table.insert(perf, id)
			end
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

			Ext.applyTweaks(snapshot)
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

	Section(body, 3, "ESCOLHA UM NÍVEL", A)

	local grid = make("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		make("UIGridLayout", {
			CellSize = UDim2.new(0.5, -5, 0, 164),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local cards = {}
	for i, p in ipairs(G.PRESETS) do
		local card = make("Frame", {
			LayoutOrder = i,
			BackgroundColor3 = C.Surface,
			BorderSizePixel = 0,
			Parent = grid,
		}, { corner(16) })
		local st = stroke(C.Stroke, 1, 0)
		st.Parent = card
		local cs = make("UIScale", { Parent = card })
		text({ Text = p.name, Font = F.Heavy, TextSize = 19, Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -90, 0, 22), Parent = card })
		-- medidor de intensidade (4 barrinhas)
		local meter = make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 18),
			Size = UDim2.fromOffset(34, 16),
			BackgroundTransparency = 1,
			Parent = card,
		}, { list(Enum.FillDirection.Horizontal, 3, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom) })
		for k = 1, 4 do
			make("Frame", {
				LayoutOrder = k,
				Size = UDim2.fromOffset(6, 4 + k * 3),
				BackgroundColor3 = k <= p.level and p.accent or C.Surface2,
				BorderSizePixel = 0,
				Parent = meter,
			}, { corner(2) })
		end
		local activePill, activeText = Pill(card, "ATIVO", p.accent, 62)
		activePill.AnchorPoint = Vector2.new(1, 0)
		activePill.Position = UDim2.new(1, -60, 0, 14)
		activePill.Size = UDim2.fromOffset(0, 22)
		activePill.Visible = false
		text({
			Text = p.desc,
			TextSize = 12,
			TextColor3 = C.Sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(16, 44),
			Size = UDim2.new(1, -32, 0, 48),
			Parent = card,
		})
		text({
			Text = #p.list .. " " .. T("ajustes") .. " · " .. T("qualidade") .. " " .. p.quality,
			Font = F.Bold,
			TextSize = 11,
			TextColor3 = C.Dim,
			Position = UDim2.fromOffset(16, 96),
			Size = UDim2.new(1, -32, 0, 14),
			Parent = card,
		})
		local btn = Button(card, {
			text = "Aplicar",
			style = "filled",
			accent = p.accent,
			size = UDim2.new(1, -32, 0, 34),
			position = UDim2.new(0, 16, 1, -46),
		})
		card.MouseEnter:Connect(function()
			tween(cs, 0.25, { Scale = 1.015 })
		end)
		card.MouseLeave:Connect(function()
			tween(cs, 0.3, { Scale = 1 })
		end)
		btn.Activated:Connect(function()
			if State.preset == p then
				applyPreset(nil)
				toast("Preset desfeito · visual original de volta", C.Sub)
			else
				applyPreset(p)
				burst(card, UDim2.new(0.5, 0, 1, -30), 8, 70)
				toast(T("Preset") .. " " .. p.name .. " " .. T("aplicado"), p.accent)
			end
		end)
		cards[i] = { preset = p, card = card, stroke = st, btn = btn, pill = activePill, activeText = activeText, wasOn = false }
	end

	table.insert(G.Refreshers, function()
		for _, c in ipairs(cards) do
			c.card.Visible = not Prefs.hiddenPresets[c.preset.id]
			local on = State.preset == c.preset
			if on ~= c.wasOn then
				c.wasOn = on
				tween(c.card, 0.3, { BackgroundColor3 = on and C.Surface:Lerp(c.preset.accent, 0.08) or C.Surface })
				tween(c.stroke, 0.3, { Color = on and c.preset.accent or C.Stroke, Thickness = on and 1.5 or 1 })
				c.btn.SetStyle(on and "tinted" or "filled", on and "Desfazer preset" or "Aplicar")
				c.pill.Visible = on
			end
		end
	end)

	-- restaurar padrão
	local strip = Row(body, 5, { title = "Restaurar padrão", desc = "Desliga todos os ajustes e devolve o visual original", accent = A, rightWidth = 130, pressable = false })
	local rb = Button(strip.frame, {
		text = "Restaurar",
		style = "ghost",
		size = UDim2.fromOffset(104, 34),
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -16, 0.5, 0),
	})
	rb.Activated:Connect(function()
		applyPreset(nil)
		toast("Visual original restaurado", C.Sub)
	end)

	text({
		LayoutOrder = 6,
		Text = "Tudo acontece só no seu aparelho e pode ser desfeito a qualquer momento.",
		TextSize = 11,
		TextColor3 = C.Dim,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 28),
		Parent = body,
	})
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
		Size = UDim2.new(1, 0, 0, 96),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Parent = body,
	}, { corner(16), stroke(C.Stroke, 1, 0) })
	text({ Text = "OTIMIZAÇÕES ATIVAS", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(200, 14), Parent = summary })
	local count = text({ Text = "0 " .. T("de") .. " " .. #OPTIONS, Font = F.Heavy, TextSize = 26, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(1, -180, 0, 30), Parent = summary })
	local pbar = make("Frame", {
		Position = UDim2.fromOffset(18, 72),
		Size = UDim2.new(1, -184, 0, 6),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = summary,
	}, { corner("full") })
	local pfill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = A, BorderSizePixel = 0, Parent = pbar }, { corner("full") })
	local allOn = Button(summary, {
		text = "Ligar todas",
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
			if filterMode == 2 then
				show = show and Active[r.id]
			elseif filterMode == 3 then
				show = show and not Active[r.id]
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
		if opt.locked then
			Ext.hidden["OPTIONS"] = (Ext.hidden["OPTIONS"] or 0) + 1
		else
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
	end
	if (Ext.hidden["OPTIONS"] or 0) > 0 then
		text({
			LayoutOrder = nextOrder(),
			Text = Ext.hidden["OPTIONS"] .. " " .. T("opções escondidas: não funcionam no seu executor ou nesta versão do Roblox"),
			TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
		})
	end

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
		toast("Todas as otimizações ligadas", A)
	end)
	allOff.Activated:Connect(function()
		setAll(false)
		toast("Visual original restaurado", C.Sub)
	end)

	local lastN = -1
	table.insert(G.Refreshers, function()
		local n = countActive(OPTIONS)
		if n ~= lastN then
			lastN = n
			count.Text = n .. " " .. T("de") .. " " .. #OPTIONS
			tween(pfill, 0.45, { Size = UDim2.fromScale(n / #OPTIONS, 1) })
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
			return T("meio longe · talvez fora do BR"), C.Gold
		end
		return T("longe · provável fora do BR"), C.Warn
	end
	if ping <= 80 then
		return T("perto de você"), C.Good
	end
	if ping <= 140 then
		return T("distância média"), C.Gold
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
		return T("Oscilando"), C.Gold, jitter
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
			ping and (ping <= 80 and C.Good or (ping <= 150 and C.Gold or C.Warn)) or C.Dim)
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
		Size = UDim2.new(Env.touch and 0.62 or 0.67, -5, 1, 0),
		BackgroundTransparency = 1,
		Parent = dashboard,
	}, { list(Enum.FillDirection.Vertical, 10) })
	local right = make("Frame", {
		Size = UDim2.new(Env.touch and 0.38 or 0.33, -5, 1, 0),
		BackgroundTransparency = 1,
		Parent = dashboard,
	}, { list(Enum.FillDirection.Vertical, 10) })

	local function card(parent, order, height, color)
		local f = make("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, height),
			BackgroundColor3 = color or C.Surface,
			BorderSizePixel = 0,
			Parent = parent,
		}, { corner(17), stroke(C.Stroke, 1, 0.08) })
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
	local welcome = card(left, 1, 112, C.Surface:Lerp(A, 0.07))
	make("UIGradient", { Rotation = 0, Color = ColorSequence.new(C.Surface:Lerp(C.Pink, 0.18), C.Surface:Lerp(C.Peach, 0.05)), Transparency = NumberSequence.new(0.03, 0.18), Parent = welcome })
	make("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(4, 76), BackgroundColor3 = A, BorderSizePixel = 0, Parent = welcome }, { corner("full") })
	local mascotId = Ext.iconIds.mascot
	if mascotId then
		make("ImageLabel", {
			Name = "HomeMascot", AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(126, 126),
			BackgroundTransparency = 1, Image = mascotId, ScaleType = Enum.ScaleType.Fit,
			ZIndex = welcome.ZIndex + 2, Parent = welcome,
		})
	else
		-- Fallback vetorial para Studio e ambientes sem getcustomasset.
		local emblem = make("Frame", { Position = UDim2.fromOffset(20, 18), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = welcome }, { corner(22), stroke(C.Pink, 1.5, 0.15) })
		local markTile = brandTile(emblem, 56, 10, 31)
		markTile.AnchorPoint = Vector2.new(0.5, 0.5)
		markTile.Position = UDim2.fromScale(0.5, 0.5)
	end
	text({ Text = "BEM-VINDO AO", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(144, 17), Size = UDim2.new(1, -286, 0, 13), Parent = welcome })
	text({ Text = "Silly Optimizer!", Font = F.Heavy, TextSize = 23, Position = UDim2.fromOffset(144, 34), Size = UDim2.new(1, -286, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = welcome })
	text({ Text = "Otimize seu jogo, acompanhe o desempenho e ajuste tudo em poucos toques.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(144, 64), Size = UDim2.new(1, -286, 0, 30), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = welcome })
	local ready = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(112, 24), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = welcome }, { corner("full"), stroke(C.Stroke, 1, 0.18) })
	make("Frame", { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.Good, BorderSizePixel = 0, Parent = ready }, { corner("full") })
	text({ Text = "Painel ativo", Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -25, 1, 0), Parent = ready })

	-- Três métricas úteis. Ping médio e estabilidade reutilizam o histórico real já medido pelo script.
	local metrics = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 100), BackgroundTransparency = 1, Parent = left }, {
		make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 1, 0), CellPadding = UDim2.fromOffset(10, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	})
	local function metric(order, label, iconName, accent)
		local f = make("Frame", { LayoutOrder = order, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = metrics }, { corner(15), stroke(C.Stroke, 1, 0.08) })
		local iconTile = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.Surface2:Lerp(accent, 0.12), BorderSizePixel = 0, Parent = f }, { corner(8) })
		local icon = Ext.icon(iconTile, iconName, 15, accent)
		if not icon then
			local _, fg = Ext.drawIcon(iconTile, iconName == "pulse" and "pulse" or (iconName == "wifi" and "wifi" or "spark"), 15)
			for _, p in ipairs(fg) do p.BackgroundColor3 = accent end
		end
		smallLabel(f, label, 44, 16, 120, C.Sub)
		local val = text({ Text = "—", Font = F.Heavy, TextSize = 24, Position = UDim2.fromOffset(14, 43), Size = UDim2.new(1, -26, 0, 25), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		local sub = text({ Text = "Aguardando leitura", Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 73), Size = UDim2.new(1, -26, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		return val, sub
	end
	local fpsValue, fpsSub = metric(1, "FPS ATUAL", "pulse", C.Good)
	local pingValue, pingSub = metric(2, "PING MÉDIO", "wifi", C.Peach)
	local stabilityValue, stabilitySub = metric(3, "ESTABILIDADE", "sparkle", C.Pink)

	-- Atalhos para páginas reais do próprio script; nenhuma rotina de aplicação é duplicada.
	local shortcuts = card(left, 3, 116)
	smallLabel(shortcuts, "ATALHOS DE RECURSOS", 16, 13, 210, A)
	text({ Text = "Acesso direto a ferramentas que ficam dentro de outras categorias.", Font = F.Reg, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -32, 0, 16), Parent = shortcuts })
	local quickGrid = make("Frame", { Position = UDim2.fromOffset(14, 51), Size = UDim2.new(1, -28, 0, 52), BackgroundTransparency = 1, Parent = shortcuts }, {
		make("UIGridLayout", { CellSize = UDim2.new(0.25, -7, 1, 0), CellPadding = UDim2.fromOffset(9, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	})
	local function quickButton(order, label, iconId, glyph, accent, target)
		local b = make("TextButton", { LayoutOrder = order, Text = "", AutoButtonColor = false, BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = quickGrid }, { corner(12), stroke(C.Stroke, 1, 0.16) })
		local ic = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Parent = b })
		local image = Ext.icon(ic, iconId, 18, accent)
		if not image then
			local _, fg = Ext.drawIcon(ic, glyph, 18)
			for _, p in ipairs(fg) do p.BackgroundColor3 = accent end
		end
		text({ Text = label, Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 3, 1, -18), Size = UDim2.new(1, -6, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
		local sc = make("UIScale", { Parent = b })
		b.MouseEnter:Connect(function() tween(b, 0.14, { BackgroundColor3 = C.Surface2:Lerp(accent, 0.18) }) end)
		b.MouseLeave:Connect(function() tween(b, 0.18, { BackgroundColor3 = C.Surface2 }); tween(sc, 0.18, { Scale = 1 }) end)
		b.InputBegan:Connect(function(input) if isPress(input) then tween(sc, 0.1, { Scale = 0.96 }, EASE.Quad) end end)
		b.InputEnded:Connect(function(input) if isPress(input) then tween(sc, 0.32, { Scale = 1 }, EASE.Back) end end)
		b.Activated:Connect(function() selectTab(target, false) end)
	end
	quickButton(1, "HUD", PIC.hud, "panel", C.Pink, G.TI.hud)
	quickButton(2, "Farm", PIC.farm, "battery", C.Gold, G.TI.farm)
	quickButton(3, "Amigos", PIC.friends, "people", C.Peach, G.TI.friends)
	quickButton(4, "Botão flutuante", PIC.fab, "spark", C.Terra, G.TI.fab)

	-- Coluna direita: perfil atual, estado das rotinas e avisos relevantes de compatibilidade.
	local profile = card(right, 1, 144)
	smallLabel(profile, "PERFIL ATUAL", 14, 13, 140, A)
	local avatarRing = make("Frame", { Position = UDim2.fromOffset(14, 35), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = profile }, { corner("full"), stroke(C.Pink, 2, 0.05) })
	local avatar = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -5, 1, -5), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Image = "", Parent = avatarRing }, { corner("full") })
	local profileName = text({ Text = LocalPlayer.DisplayName, Font = F.Bold, TextSize = 12, Position = UDim2.fromOffset(70, 38), Size = UDim2.new(1, -82, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local profileUser = text({ Text = "@" .. LocalPlayer.Name, Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(70, 56), Size = UDim2.new(1, -82, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	text({ Text = premium and "Roblox Premium" or "Conta Roblox", Font = F.Semi, TextSize = 11, TextColor3 = premium and C.Gold or C.Sub, Position = UDim2.fromOffset(70, 73), Size = UDim2.new(1, -82, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local accountAgeText = text({ Text = "Conta com " .. fmtNum(LocalPlayer.AccountAge) .. " dias", Font = F.Semi, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(70, 89), Size = UDim2.new(1, -82, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local manageProfile = Button(profile, { text = "Gerenciar perfis", style = "tinted", accent = A, size = UDim2.new(1, -26, 0, 27), position = UDim2.fromOffset(13, 111), textSize = 11, radius = 9 })
	manageProfile.Activated:Connect(function() selectTab(G.TI.profiles, false) end)
	task.spawn(function()
		local ok, image = pcall(function() return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and image and avatar.Parent then avatar.Image = image end
	end)

	local system = card(right, 2, 160)
	smallLabel(system, "STATUS DO SISTEMA", 14, 13, 170, C.Peach)
	local presetStatus = statusLine(system, 40, "Preset", State.preset and State.preset.name or "Manual", C.Good)
	local optionStatus = statusLine(system, 68, "Otimizações", tostring(countActive(OPTIONS)), C.Good)
	local protectStatus = statusLine(system, 96, "Proteção", tostring(countActive(G.PROTECT_LIST)), C.Good)
	local networkStatus = statusLine(system, 124, "Rede", tostring(countActive(G.NETWORK_OPTIONS)), C.Good)

	local warning = card(right, 3, 116)
	local warningIcon = make("Frame", { Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = C.Surface2:Lerp(C.Warn, 0.18), BorderSizePixel = 0, Parent = warning }, { corner(8) })
	local warningGlyph = Ext.icon(warningIcon, "alert", 15, C.Warn)
	if not warningGlyph then local _, fg = Ext.drawIcon(warningIcon, "spark", 15); for _, p in ipairs(fg) do p.BackgroundColor3 = C.Warn end end
	text({ Text = "AVISOS", Font = F.Bold, TextSize = 12, TextColor3 = C.Warn, Position = UDim2.fromOffset(44, 17), Size = UDim2.new(1, -58, 0, 14), Parent = warning })
	local warningText = text({ Text = "Nenhuma limitação detectada nesta sessão.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -28, 0, 52), Parent = warning })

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
		fpsValue.TextColor3 = fpsColor(fps)
		fpsSub.Text = "Quadros por segundo"
		pingValue.Text = avg and (tostring(math.floor(avg + 0.5)) .. " ms") or (ping and (tostring(math.floor(ping + 0.5)) .. " ms") or "—")
		pingValue.TextColor3 = ping and (ping <= 80 and C.Good or (ping <= 150 and C.Gold or C.Warn)) or C.Dim
		pingSub.Text = avg and "Média da sessão" or "Aguardando amostras"
		stabilityValue.Text = state
		stabilityValue.TextSize = #state > 9 and 15 or 18
		stabilityValue.TextColor3 = stateColor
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
-- ABA · TEMAS: identidade pastel original ou carvão monocromático
Ext.run(function()
	local body = G.Bodies[G.TI.themes]
	local wrap = make("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, { list(Enum.FillDirection.Vertical, 12) })
	text({ LayoutOrder = 1, Text = "APARÊNCIA DO PAINEL", Font = F.Bold, TextSize = 13, TextColor3 = C.Sub, Size = UDim2.new(1, 0, 0, 20), Parent = wrap })
	text({ LayoutOrder = 2, Text = "Escolha uma identidade visual. A mudança é aplicada ao iniciar o Silly Optimizer novamente, mantendo todas as páginas com a mesma paleta.", TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 34), Parent = wrap })
	local cards = {}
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
			Prefs.theme = id
			scheduleSave()
			for key, item in pairs(cards) do
				local active = key == id
				item.edge.Color = active and C.Coral or C.Stroke
				item.edge.Thickness = active and 2 or 1
				item.edge.Transparency = active and 0.05 or 0.08
				item.choose.SetStyle(active and "filled" or "ghost", active and "Tema selecionado" or "Selecionar", C.Coral)
			end
			if Env.canSave then
				toast("Tema salvo · será aplicado na próxima execução", C.Coral)
			else
				toast("Tema escolhido nesta sessão; salvamento não disponível neste ambiente", C.Warn)
			end
		end)
	end
	option("classic", "Clássico · salmão, rosa e dourado", "A identidade original do Silly Optimizer, com fundo carvão arroxeado e acentos pastel.", { rgb(255,166,154), rgb(255,178,210), rgb(240,198,116), rgb(27,27,39), rgb(39,39,54) })
	option("charcoal", "Carvão · monocromático", "Cinza neutro inspirado no painel de referência, com acentos discretos e sem azul dominante.", { rgb(12,13,14), rgb(23,24,26), rgb(47,49,53), rgb(190,194,199), rgb(240,241,243) })
	for key, item in pairs(cards) do
		local active = key == Prefs.theme
		item.edge.Color = active and C.Coral or C.Stroke
		item.edge.Thickness = active and 2 or 1
		item.edge.Transparency = active and 0.05 or 0.08
		item.choose.SetStyle(active and "filled" or "ghost", active and "Tema selecionado" or "Selecionar", C.Coral)
	end
end)

--------------------------------------------------------------------------
-- ABA · PLAYERS: lista compacta à esquerda e ações sempre visíveis à direita
Ext.run(function()
	local body = G.Bodies[G.TI.players]
	local selectedPlayer = nil
	local avatarCache, avatarPending, avatarTargets = {}, {}, {}
	local spectateTarget, savedCameraSubject, savedCameraType, spectateConn = nil, nil, nil, nil

	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
	end
	body.ScrollBarThickness = 0
	body.ScrollingEnabled = false
	local root = make("Frame", {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -36, 0, Env.touch and 470 or 520),
		BackgroundTransparency = 1,
		Parent = body,
	}, { list(Enum.FillDirection.Vertical, 10) })

	local top = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, Env.touch and 52 or 50),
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
		Size = UDim2.new(1, 0, 0, Env.touch and 408 or 458),
		BackgroundTransparency = 1,
		Parent = root,
	})
	local listPanel = make("Frame", {
		Size = UDim2.new(0.43, -5, 1, 0),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = main,
	}, { corner(15), stroke(C.Stroke, 1, 0.1) })
	local detailPanel = make("Frame", {
		Position = UDim2.new(0.43, 5, 0, 0),
		Size = UDim2.new(0.57, -5, 1, 0),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = main,
	}, { corner(15), stroke(C.Stroke, 1, 0.1) })

	text({ Text = "LISTA DO SERVIDOR", Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(13, 12), Size = UDim2.new(1, -26, 0, 16), Parent = listPanel })
	local listScroll = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 38),
		Size = UDim2.new(1, -16, 1, -46),
		BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = Env.touch and 7 or 4, ScrollBarImageColor3 = C.Dim,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = true, Active = true, Selectable = false,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true, Parent = listPanel,
	}, { list(Enum.FillDirection.Vertical, 6) })

	local selectedAvatar = make("ImageLabel", {
		Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(Env.touch and 58 or 56, Env.touch and 58 or 56),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop, Parent = detailPanel,
	}, { corner(14), stroke(C.Stroke, 1, 0.12) })
	local detailName = text({ Text = "Selecione um jogador", Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(82, 20), Size = UDim2.new(1, -96, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = detailPanel })
	local detailUser = text({ Text = "Escolha alguém da lista", Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(82, 45), Size = UDim2.new(1, -96, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = detailPanel })
	local infoCard = make("Frame", {
		Position = UDim2.fromOffset(12, 82), Size = UDim2.new(1, -24, 0, 54),
		BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = detailPanel,
	}, { corner(11) })
	local idLabel = text({ Text = "USER ID  —", Font = F.Semi, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = infoCard })
	text({ Text = "AÇÕES", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 148), Size = UDim2.new(1, -28, 0, 16), Parent = detailPanel })

	local function actionButton(y, label, style, callback, side)
		local height = Env.touch and 36 or 34
		local pos, size
		if side == "left" then
			pos, size = UDim2.new(0, 12, 0, y), UDim2.new(0.5, -18, 0, height)
		elseif side == "right" then
			pos, size = UDim2.new(0.5, 6, 0, y), UDim2.new(0.5, -18, 0, height)
		else
			pos, size = UDim2.fromOffset(12, y), UDim2.new(1, -24, 0, height)
		end
		local button = Button(detailPanel, { text = label, style = style or "ghost", accent = C.Coral, size = size, position = pos, textSize = Env.touch and 12 or 11, radius = 10 })
		button.Activated:Connect(callback)
		return button
	end
	local copyNameButton = actionButton(172, "Copiar usuário", "ghost", function() end, "left")
	local copyIdButton = actionButton(172, "Copiar UserId", "ghost", function() end, "right")
	local inspectButton = actionButton(212, "Inspecionar avatar", "ghost", function() end)
	local friendButton = actionButton(252, "Adicionar amizade", "tinted", function() end, "left")
	local blockButton = actionButton(252, "Bloquear", "danger", function() end, "right")
	local spectateButton = actionButton(292, "Espectar jogador", "ghost", function() end)
	text({ Text = "As confirmações de amizade e bloqueio continuam sob controle do Roblox.", Font = F.Reg, TextSize = 10, TextColor3 = C.Dim, TextWrapped = true, Position = UDim2.fromOffset(14, 338), Size = UDim2.new(1, -28, 0, 34), Parent = detailPanel })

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
	local function stopSpectate(notify)
		if spectateConn then spectateConn:Disconnect(); spectateConn = nil end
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
		spectateButton.inst.Text = "Espectar jogador"
		if notify then toast("Espectador encerrado", C.Sub) end
	end
	local function startSpectate(player)
		local character = player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local cam = Workspace.CurrentCamera
		if player == LocalPlayer or not humanoid or not cam then toast("Personagem indisponível para espectar", C.Warn); return end
		if not spectateTarget then savedCameraSubject, savedCameraType = cam.CameraSubject, cam.CameraType end
		if spectateConn then spectateConn:Disconnect(); spectateConn = nil end
		spectateTarget = player
		cam.CameraType, cam.CameraSubject = Enum.CameraType.Custom, humanoid
		spectateConn = track(player.CharacterAdded:Connect(function(newCharacter)
			task.spawn(function()
				local newHumanoid = newCharacter:WaitForChild("Humanoid", 8)
				if spectateTarget == player and newHumanoid and Workspace.CurrentCamera then Workspace.CurrentCamera.CameraSubject = newHumanoid end
			end)
		end))
		spectateButton.inst.Text = "Parar de espectar"
		toast("Acompanhando " .. player.DisplayName, C.Good)
	end
	G.StopPlayerSpectate = stopSpectate
	local function corePrompt(method, player, successText)
		if not player or player == LocalPlayer or player.Parent ~= Players then toast("Jogador indisponível", C.Warn); return end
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
			spectateButton.inst.Text = "Espectar jogador"
			return
		end
		detailName.Text, detailUser.Text = player.DisplayName, "@" .. player.Name
		selectedAvatar.Image = ""
		idLabel.Text = "USER ID  " .. tostring(player.UserId)
		requestAvatar(player, selectedAvatar, Enum.ThumbnailSize.Size150x150, function() return selectedPlayer == player end)
		friendButton.SetStyle("tinted", "Enviar pedido de amizade")
		blockButton.SetStyle("danger", "Bloquear jogador")
		spectateButton.inst.Text = spectateTarget == player and "Parar de espectar" or "Espectar jogador"
	end
	local function clearRows()
		for _, child in ipairs(listScroll:GetChildren()) do
			if child:IsA("TextButton") and child:GetAttribute("PlayerRow") then child:Destroy() end
			if child:IsA("TextLabel") and child:GetAttribute("PlayerEmpty") then child:Destroy() end
		end
	end
	local rowHeight = Env.touch and 76 or 64
	local rowGap = 6
	local function refreshRows()
		if not body.Parent then return end
		local previousY = listScroll.CanvasPosition.Y
		local query = string.lower(searchBox.Text or "")
		local roster = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then roster[#roster + 1] = player end
		end
		table.sort(roster, function(a, b) return string.lower(a.DisplayName) < string.lower(b.DisplayName) end)
		clearRows()
		local visibleCount = 0
		for _, player in ipairs(roster) do
			local searchable = string.lower(player.DisplayName .. " " .. player.Name .. " " .. tostring(player.UserId))
			if query == "" or string.find(searchable, query, 1, true) then
				visibleCount += 1
				local selected = selectedPlayer == player
				local row = make("TextButton", {
					Name = "PlayerRow_" .. tostring(player.UserId), Text = "", AutoButtonColor = false,
					Size = UDim2.new(1, -2, 0, rowHeight),
					BackgroundColor3 = selected and C.Surface2 or C.Surface,
					BorderSizePixel = 0, LayoutOrder = visibleCount, Active = true, Selectable = false,
					Parent = listScroll,
				}, { corner(12), stroke(selected and C.Coral or C.Stroke, 1, selected and 0.12 or 0.55) })
				row:SetAttribute("PlayerRow", true)
				local avSize = Env.touch and 54 or 46
				local av = make("ImageLabel", {
					Position = UDim2.fromOffset(9, math.floor((rowHeight - avSize) / 2)),
					Size = UDim2.fromOffset(avSize, avSize), BackgroundColor3 = C.Surface2,
					BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop, Parent = row,
				}, { corner("full"), stroke(C.Stroke, 1, 0.18) })
				text({ Text = player.DisplayName, Font = F.Semi, TextSize = Env.touch and 15 or 13, Position = UDim2.fromOffset(avSize + 18, 12), Size = UDim2.new(1, -(avSize + 28), 0, 19), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				text({ Text = "@" .. player.Name, Font = F.Reg, TextSize = Env.touch and 13 or 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(avSize + 18, 35), Size = UDim2.new(1, -(avSize + 28), 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				row.Activated:Connect(function()
					showPlayer(player)
					refreshRows()
				end)
				requestAvatar(player, av, Enum.ThumbnailSize.Size48x48)
			end
		end
		if visibleCount == 0 then
			local empty = text({ Text = #roster == 0 and "Nenhum outro jogador neste servidor" or "Nenhum resultado encontrado", TextSize = 12, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, -16, 0, 42), Position = UDim2.fromOffset(8, 10), Parent = listScroll })
			empty:SetAttribute("PlayerEmpty", true)
		end
		countLabel.Text = tostring(visibleCount) .. " de " .. tostring(#roster) .. " jogadores"
		local contentHeight = visibleCount > 0 and (visibleCount * rowHeight + (visibleCount - 1) * rowGap) or 52
		listScroll.CanvasSize = UDim2.fromOffset(0, contentHeight)
		local maxY = math.max(0, contentHeight - listScroll.AbsoluteSize.Y)
		listScroll.CanvasPosition = Vector2.new(0, math.clamp(previousY, 0, maxY))
		if selectedPlayer and selectedPlayer.Parent ~= Players then showPlayer(nil) end
	end

	copyNameButton.Activated:Connect(function() if selectedPlayer then setClipboard(selectedPlayer.Name) end end)
	copyIdButton.Activated:Connect(function() if selectedPlayer then setClipboard(selectedPlayer.UserId) end end)
	inspectButton.Activated:Connect(function()
		if not selectedPlayer then toast("Selecione um jogador primeiro", C.Warn); return end
		local ok, err = pcall(function() GuiService:InspectPlayerFromUserId(selectedPlayer.UserId) end)
		if not ok then toast("Não foi possível abrir o avatar: " .. tostring(err), C.Warn) end
	end)
	friendButton.Activated:Connect(function() corePrompt("PromptSendFriendRequest", selectedPlayer, "Confirmação de amizade aberta pelo Roblox") end)
	blockButton.Activated:Connect(function() corePrompt("PromptBlockPlayer", selectedPlayer, "Confirmação de bloqueio aberta pelo Roblox") end)
	spectateButton.Activated:Connect(function()
		if not selectedPlayer then toast("Selecione um jogador primeiro", C.Warn)
		elseif spectateTarget == selectedPlayer then stopSpectate(true)
		else startSpectate(selectedPlayer) end
	end)
	track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		listScroll.CanvasPosition = Vector2.zero
		refreshRows()
	end))
	track(Players.PlayerAdded:Connect(refreshRows))
	track(Players.PlayerRemoving:Connect(function(player)
		if spectateTarget == player then stopSpectate(true) end
		if selectedPlayer == player then selectedPlayer = nil; showPlayer(nil) end
		refreshRows()
	end))

	-- O ScrollingFrame ativo consome o gesto iniciado dentro da lista; nenhum bind global interfere na câmera do jogo.
	Ext.OnShow = Ext.OnShow or {}
	Ext.OnShow[G.TI.players] = refreshRows
	refreshRows()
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
	local live = Ext.card(body, nextOrder(), 150)
	live.BackgroundColor3 = C.Surface:Lerp(A, 0.05)
	text({ Text = "AO VIVO", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(200, 14), Parent = live })
	local pingRow = make("Frame", { Position = UDim2.fromOffset(16, 30), Size = UDim2.new(0.5, -16, 0, 46), BackgroundTransparency = 1, Parent = live },
		{ list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom) })
	local pingBig = text({ LayoutOrder = 1, Text = "—", Font = F.Heavy, TextSize = 40, Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, Parent = pingRow })
	text({ LayoutOrder = 2, Text = "ms", Font = F.Bold, TextSize = 14, TextColor3 = C.Sub, Size = UDim2.fromOffset(30, 26), Parent = pingRow })
	local stabL = text({ Text = "", Font = F.Bold, TextSize = 13, Position = UDim2.fromOffset(18, 80), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local dataL = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 100), Size = UDim2.new(0.5, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
	local avgL = text({ Text = "", TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(18, 120), Size = UDim2.new(0.5, -18, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = live })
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

	local act = Row(body, nextOrder(), { title = "Achar servidor com ping menor", desc = "Busca na lista do Roblox e entra no mais rápido", accent = A, rightWidth = 140, pressable = false })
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
		Text = "Nenhum script diminui a distância até o servidor. Os ajustes de rede (FFlag) são experimentais: ajudam em conexões instáveis, mas o efeito varia por jogo e aparelho.",
		TextSize = 11, TextColor3 = C.Dim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = body,
	})

	local function pingColor(p)
		return p <= 80 and C.Good or (p <= 150 and C.Gold or C.Warn)
	end
	G.TabTick[G.TI.network] = function()
		local ping = getPing()
		pingBig.Text = ping and tostring(math.floor(ping + 0.5)) or "—"
		pingBig.TextColor3 = ping and pingColor(ping) or C.Dim
		local st, sc, jitter = Ext.stability()
		stabL.Text = st .. (jitter and jitter > 0 and ("  ·  " .. T("oscilação") .. " " .. math.floor(jitter + 0.5) .. " ms") or "")
		stabL.TextColor3 = sc
		local okR, recv = pcall(function()
			return Stats.DataReceiveKbps
		end)
		local okS, send = pcall(function()
			return Stats.DataSendKbps
		end)
		dataL.Text = T("Recebendo") .. " " .. (okR and string.format("%.1f", recv) or "—") .. " KB/s  ·  "
			.. T("Enviando") .. " " .. (okS and string.format("%.1f", send) or "—") .. " KB/s"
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
			local pingTxt = pv and (math.floor(pv + 0.5) .. " ms") or "— ms"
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
			local title = kind == "ping" and "SERVIDORES COM MENOR PING" or "SERVIDORES MAIS VAZIOS"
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
				join(servers[1])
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
		{ "Menor ping", "Procura o servidor mais rápido para você", function()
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
		Text = "A lista de servidores vem do próprio Roblox. O ping de cada servidor é uma estimativa. Ao trocar de servidor o painel abre sozinho de novo quando o executor permite.",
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

local function writeSave()
	if not Env.canSave then
		return
	end
	local data = {
		version = 4,
		prefs = Prefs,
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
	if Prefs.remember then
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
		data.choices = {}
		for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.NETWORK_OPTIONS }) do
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
	local ok, json = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if ok then
		pcall(Env.writefile, G.SAVE_FILE, json)
	end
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
	if type(data) ~= "table" or not Prefs.remember then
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
	if type(data.choices) == "table" then
		for _, l in ipairs({ OPTIONS, G.FARM_OPTIONS, G.VISUAL_OPTIONS, G.NETWORK_OPTIONS }) do
			for _, opt in ipairs(l) do
				local v = opt.choices and data.choices[opt.id]
				if v ~= nil then
					setChoice(opt, v)
				end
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
		local keepQuality = type(data.choices) == "table" and data.choices.quality
		applyPreset(preset)
		if keepQuality then
			setChoice(G.ById.quality, keepQuality)
		end
	elseif type(data.options) == "table" then
		local map = {}
		for _, id in ipairs(data.options) do
			if G.ById[id] and not G.FarmIds[id] and not G.ById[id].locked then
				map[id] = true
			end
		end
		setOptions(map)
	end
	if type(data.farm) == "table" then
		local map = {}
		for id, v in pairs(data.farm) do
			-- antiafk e reconnect vieram do Farm antigo: continuam valendo
			if G.ById[id] and v == true and not G.ById[id].locked then
				map[id] = true
			end
		end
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
FabUI.ring = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Pink,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = Fab,
}, { corner("full") })
G.FabBtn = make("TextButton", {
	Text = "",
	AutoButtonColor = false,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Bg,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
	Parent = Fab,
}, { corner("full") })
FabUI.stroke = stroke(C.White, 2.2, 0.06)
FabUI.stroke.Parent = G.FabBtn
FabUI.grad = make("UIGradient", { Rotation = 45, Color = G.BRAND, Parent = FabUI.stroke })
FabUI.mark = sparkleShape(G.FabBtn, 24, C.Pink)
FabUI.mark.Position = UDim2.fromScale(0.5, 0.5)
FabUI.mini = sparkleShape(G.FabBtn, 9, C.Gold)
FabUI.mini.Position = UDim2.new(0.5, 13, 0.5, -13)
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

local function setOpen(v)
	if v == G.isOpen or Destroyed then
		return
	end
	G.isOpen = v
	G.openSerial += 1
	local my = G.openSerial
	fabRipple()
	tween(FabUI.mark, 0.32, { Rotation = v and 8 or 0 }, EASE.Back)
	local markColor = v and C.Salmon or C.Pink
	for _, part in ipairs(FabUI.mark:GetChildren()) do
		if part:IsA("Frame") then
			tween(part, 0.32, { BackgroundColor3 = markColor })
		end
	end
	tween(FabUI.grad, 0.6, { Rotation = v and 225 or 45 })
	FabUI.mini.Visible = not v
	if v then
		fitWindow()
		if not Root.Visible then
			G.AnimScale.Scale = 0.92
			G.Holder.Position = UDim2.fromOffset(0, 16)
		end
		Root.Visible = true
		tween(G.AnimScale, 0.5, { Scale = 1 }, EASE.Back)
		tween(G.Holder, 0.45, { Position = UDim2.new() })
		tween(Window, 0.28, { GroupTransparency = 0 }, EASE.Quad)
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
		tween(G.AnimScale, 0.2, { Scale = 0.95 }, EASE.Quad, DIR.In)
		tween(G.Holder, 0.2, { Position = UDim2.fromOffset(0, 10) }, EASE.Quad, DIR.In)
		tween(Window, 0.18, { GroupTransparency = 1 }, EASE.Quad)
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

CloseBtn.Activated:Connect(function()
	setOpen(false)
end)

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
	BackgroundColor3 = C.Pink,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	ZIndex = 0,
	Parent = G.FabBtn,
}, { corner("full") })

G.FAB_SIZES, G.FAB_ALPHA = { 46, 56, 66 }, { 1, 0.8, 0.6, 0.4 }
function Ext.applyFab()
	local sz = G.FAB_SIZES[Prefs.fabSize] or 56
	tween(Fab, 0.35, { Size = UDim2.fromOffset(sz, sz) }, EASE.Back)
	local markSize = math.floor(sz * 0.43 + 0.5)
	local miniSize = math.max(7, math.floor(sz * 0.15 + 0.5))
	FabUI.mark.Size = UDim2.fromOffset(markSize, markSize)
	FabUI.mini.Size = UDim2.fromOffset(miniSize, miniSize)
	FabUI.mini.Position = UDim2.new(0.5, math.floor(sz * 0.22), 0.5, -math.floor(sz * 0.22))
	local a = G.FAB_ALPHA[Prefs.fabAlpha] or 1
	G.FabBtn.BackgroundTransparency = 1 - 0.95 * a
	FabUI.stroke.Transparency = 1 - 0.9 * a
	for _, holder in ipairs({ FabUI.mark, FabUI.mini }) do
		for _, d in ipairs(holder:GetDescendants()) do
			if d:IsA("Frame") then
				d.BackgroundTransparency = 1 - a
			end
		end
	end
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
			snapshot = Ext.captureTweaks()
			local all = {}
			for _, o in ipairs(OPTIONS) do
				all[o.id] = false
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
			Ext.applyTweaks(snapshot)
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
		ui.badge.Visible = v ~= ""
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
			table.insert(G.FpsHistory, G.fpsValue)
			if #G.FpsHistory > G.HIST then
				table.remove(G.FpsHistory, 1)
			end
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
	local CHANGELOG = {
		{ v = "7.9", items = {
			"Home voltou a manter perfil, status do sistema e avisos em uma coluna fixa à direita, inclusive no layout de toque",
			"HomeNav ficou apenas com Home, Players, Temas e Configurações; Geral, Perfis e Botão passaram para a navegação interna de Configurações",
			"Tema Clássico restaura a paleta salmão/rosa/dourado; tema Carvão mantém a opção monocromática e é salvo para a próxima execução",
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
			"Home reorganizada em coluna única no celular para evitar cartões comprimidos",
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
	local items = {}
	local o = 0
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
-- preset salvo para este jogo (benchmark ou "Meu preset")
Ext.run(function()
	local e = Ext.Games[Ext.GKEY]
	if type(e) == "table" and e.auto and type(e[e.auto]) == "table" then
		Ext.applyTweaks(e[e.auto])
		Ext.autoApplied = e.auto
	end
end)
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
	if Prefs.openOnStart then
		task.delay(0.1, function()
			setOpen(true)
		end)
	end
	local hint = Env.touch and T("toque no botão flutuante para abrir") or (T(G.KEY_NAMES[Prefs.keybind] or Prefs.keybind) .. " " .. T("abre o menu"))
	toast(T("Silly Optimizer pronto") .. " · " .. hint, C.Salmon)
	if Ext.autoApplied then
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

