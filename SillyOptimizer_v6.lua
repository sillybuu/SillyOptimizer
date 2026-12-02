--[[
	Silly Optimizer  ·  v7.5
	FPS booster e utilitários para Roblox (Luau) — celular e PC

	Como usar
	  • Executor: loadstring(game:HttpGet("link raw do GitHub"))()
	  • Roblox Studio: LocalScript em StarterPlayer > StarterPlayerScripts.
	  • Botão flutuante: toque abre/fecha · arraste move · segure tira print limpa
	  • Engrenagem do botão: perfis, tamanho e opacidade do botão, presets visíveis.

	Abas
	  Home · Desempenho · Visual · Áudio · Servidor · Proteção · Scripts · Configurações

	Tudo é local (só no seu aparelho) e pode ser desfeito. Recursos de executor
	(setfpscap, writefile, HttpGet, setclipboard, gethui) ficam marcados como
	indisponíveis quando não existem.
]]

local SillyAbort -- limpa esta execução se o carregamento falhar
local function SillyMain()

-- estado e peças da interface ficam em G (poupa variáveis locais: alguns executores têm limite baixo)
local G = {}

local VERSION = "7.5"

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
	Bg = rgb(13, 13, 19), -- fundo carvão com leve subtom violeta
	Side = rgb(19, 19, 28), -- navegação lateral
	Surface = rgb(27, 27, 39), -- cartões principais
	Surface2 = rgb(39, 39, 54), -- controles e estados de hover
	Stroke = rgb(57, 55, 75), -- contorno sutil
	Text = rgb(246, 244, 249),
	Sub = rgb(190, 187, 202),
	Dim = rgb(139, 136, 154),
	Off = rgb(67, 65, 82), -- trilho do switch desligado
	Ink = rgb(45, 24, 35), -- texto sobre coral/rosa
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
-- ícones desenhados para o Silly Optimizer (PNG 96px em base64; gravados no aparelho pelo executor)
local ICON_DATA = {
	home = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADv0lEQVR4nO3cPWgVQRDA8dkQjKggCH6gaGGQEEhjE7GwsrJLIxYp7KwECwtJZ5k2EAyxsxMsQhq7VBaiBGwEtRBFMWIhRExQo+Zvc4Hw1Hu797Gze29+8Kp3H7Mz797tzR0nYowxxhhjjDHGmMQB48AysFl8loFx7bgGAnAJWOdvX4Ep7fg6DbgB/P5H8ndsA7cBpx1rpwAjwL2SxPe6D+zTjrsTgOPAk4Dk73gGnNKOP2vAWeBdheTvWAPOaY8jS8CVYoZT13fgqvZ4sgEMAbMNJL7XLDCkPb6kAQeApRaSv+MhcFB7nEkCRoHngQldKD4hngOj2uNNCnAB+BSQxJ/ArV3rXwO2Atb/DFzUHXUimkpe3SIOHGAYmAtIGMArYKxkm6cr/I0tAnvijl4ZcAhYCUyU1wm04on8EXAkzuiVAWPAy8AEzYVMIQFX9IS2A/bxGphod/TKSjqZ/1PrIqrCxVx3O6oencxejbQRKrQzutVRrdDJpOlGWsWGXv4d1ZQGnsIPIapUD32tv8KoUj/5xZ4MRJPT9C/GdDiqHC+A2rwgjCrnFkAbLZGoutIEy7KjmmXQJbL5MWV/2JZI/u+0MyeuEslOKICJYtoYIsub4RUfDmhvSl08EBty8fINmG4lmIiA6WIsvtZbeVC4eALZ1wdgsvEglACTxZh8LbcRxIbnzp8CJxoPQBlwohibj402AvCRfwu3REhHtY2d9zPTmZsYJYp+10xTBfBOWL+NOuc6n/zdmspHdtPDrrECKLMCKLMCKLMCKLMCKLMCKLMCKLMCKLMCKLMCKEuqAD1vQWlakm9VSaYZVyTmsYi0fe/4i4icd869qLORLjbjZiMkX4p9zEbYj5eUjoANEdlfZxsBNp1zB+psoItHQKzkx95XqZQKMJCsAMqsAMqGtQPwFXqSD7kxrsmOAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGVWAGUhBfhV9iVwuH44eQCO9Vlky3dbIQX42Of7u4Pw7k3gqIgs9llszXd7IfcDVkXkZMn3UyIylUkbvu37Bau+C4YcAUvVYhlI3rkKeSxlr4i8FpHjlcOqIaM7Yu9F5Ixz7ofPwt5HgHPuu4jcrBXaYLjpm3wJnYY65+6LyEKlsOrZjLROXfPOuQchK1S5DrguIncqrFfHSqR16pgXkRvR9la8G/R9C08x96r0+pcKr9ep6h1wuZ0s9x/kSPE+nQfA28D3x/VT+3Hylh533wLeFGOeBkaazaoxxhhjjDGm6/4AiS8hZ9zpAbkAAAAASUVORK5CYII=",
	zap = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAFJ0lEQVR4nO2dy4sdRRSHf0cGQxAEE3ys4gOZEBJ3goEQBP8AB59kowQlbowLQRAxwZ0uFWfAF7jQhWCcQFyYjQqapQsFRUHJQ3dBM5IZI2Y0+dz0wGVy7/Spftyq6qkPZjNUVf+6znRXn1Pn1EiFQqFQKBQKhcwBZoFFYLn6WQRmY+vaFAC7gSWuZakYoWeA7cDpMZO/xmJsjYMFmAG+2GDyAS7G1jlYgPmayQdYia1zkAAHHZMP8GNsrYMD2A9cdhrgZGy9k7gutoAmADskfSLpemeXsz1Lakx2BgC2SlqUdEtAt197lNSKrAwAmKT3Jd0b2PVcT5I2F8BR5zt/PffF1p49wBxwpaEBbo2tP2uAXcDFhpP/d/XqSpLk1wBgm6RPJd3YcIhzZkbHsjojaQMAM5KOSbq7xTBJL8BJG0DSG5IeaDlGMUATgIOSnu1gqGR9AKVqAGC/pHccTVcknalpUwwQQkCYAUlPS1qtaZdsGCI5gK3AN87Py5cBAy4VH6ADqsn8yDn5i1X723L2AZIiIMzwLXBD1WdvTduyD+AhIMzwB3DnSL8DNe0/i3tn9URfhIFdkj5waPlX0iNmNrqo3lHTJ2kfQLENEBhmOGxmX6373e01fZL+BFVMAwSGGebN7N0xv8/+CYgGsOBcdL8GxvoEwE81fcs+wDgCshnOAjdPGKP4AE0A9gH/OCZ/Bbhng3GKDxAKsAM475j8q8BjNWMNwgeY2iIcmM1w1MyO1bQZxAI8FQMEZjMcl/Sqo90gDDAVgCOO1w6jYQbHmG85x+yLPOoPAsIM56tQtHfck1OYZA+t6g96fQUBeyR96LjOqqRHzey3gOHrXkHT4iZJr8UWcQ2OoolRDjUYv84HmCaN6w96eQKqMMPHku5yNF8ws/caXOa/Bn2So69X0OvObIYvJT3f8BqfN+zXB+loAQ45H9vTwPYW15mdUJQ3bZaBnd3OYkMCiiaWqwW67fVGy1JjcAWY62b2WtJlmCEmoYkBsfVKuYoeQ5PEgNia8xQ9gSaJAdHJUvQYmiYGRKVl0URbOovFAHucC/nlKm0yPsDOiF8fo7SKxfTtsfdG9deXCo3OgnAec7DGfPez2IIWJUN90CgW4zzmgMpIM93PYgKJWR0RPDnV6+Swo+kZSY+bWS+xpzYGSCf+IYWEsdfqDxYcTVckzZnZhebSNqaNAV6S9GeHWtrg3n4MqD+4KukJM/uhvbzJNDaAmf0saW+1hxv7OBiXASo/5IQzMeAVMzvRXtoAcOz/vugYI0mPPZdFuIsMiCOSDjjafSfpyZRri6dO2xzQLMMMqdA2BzTgmINV4P7p3l0GtMkBBbYBvzgmH+CZ6d9dBjTNAQ0MM7w5/TvLhKZ1YF3UH0yDHL6Cgr+AAo45OFfVndUVe/dGDgYIqgMD9kl62zHuX5IeNLPf28lrRw4GcD8BVZjhuKQtNX2Q9JSZfd+NxAHj9QGGkhiQFF4fINUwQ/Z4fYChJAYkh8cHyD3MkPoiXLcAbwmoP3ho3TEHSdDLPmeH1BnAk/4uSc+Z2akO9HRO6k9AnQ/gYdIxB0mQugHaliGdkvRCR1p6YcgGiB5myBqnDzCJDY85KDhw+ACTSLr+IBscPsAkSpihCxz7AOPILsyQ8iIcugBnmc2QsgFCfIALkh42s0s96umFlA3gfQKSDTNkjWMfYI2SzdAH1bd8HWkVTQwJRzJVb0UThfoSqFbHHBQcbHAWxBKwO7a+TUH5F+WFQqFQKBQKQ+V/qJz29ZEnXz4AAAAASUVORK5CYII=",
	wifi = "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",
	speaker = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAFhUlEQVR4nO2dW4hVVRjH/2scNfFCOoZdwLJMrEEiM4KuENJURglCRA8lBOVAMA9dH4qCIAgsUaKgohqiy5tEJWUXU7wQZpQklEkFXRwVJy3NLjP+etlDkTP7+/aZvc8+s/f6Pc5a5//99/edc/ZZl71GikQikUgkEolEIpFIJBKJRCKRSKRwQtkGPABTJPVIWpz86QNJq0MIR0q2Vn2A+cDXnMguoKNsf5UG6AJ+GSb5QzxTtsfKAvQAAynJB9hXts/KAUwAnjMSP8Txgr0sAnqB7cBa4MYi45UO0AF85Ew+AAV6uRn4e5iQTxQVs1SAeSPcbJteAOBk4HBK2PuLiFsawBLjgptdgGVG2EFgWR6x2vIQGQ1Aj6Q3JU0r28t/mGq0t0l6Gehskp/8ASYCLzbyrm/CJ6DTGX4XMKkID4UCzAQ+Hm3yiypA4vE1p4U1RXkoBGAB8F0eyS+4AJOATQ4Lg8AVRfnIFWAp8FuG/Jp9C/Y7A9jt8Pkl0F6kl1GTjGwHMyT/B2BhmQXQv/eDIw6/dxftpSGSm21vhsQDbAFmJa8vtQCJhzscnvcD1q+nE8g8HQ20SZrr+KkmSRMkrZJ0SYYQL0nqDiH8mcRLTXIIoSlT6sDbkpYY3R4MIRQ3UgZuyPMG+j8GgHuGiZlKBu/twApgPbANWAPMzvD6M4Gjhp29wMQsOXUDXDXC3EgeHAauHyFuKk7v7cA7w7y8H1iUIQePOq5leZa8ugE2NpZbkz3A+SlxU3F6X5EisR+Y49SZChwwLG3Nklc3wLHsuTXZYK1qWQJO7+sNmc+9I1rgYcd1zfPmNctc0EkZ+np4QVJXCOFgzrrDMcVov0DS406tZyX9YfS5xanlx/+mNhkAHsgrrlNjtcPXIHCxU+8VQ+sz7/W58ec3lX7gmjzjOjVmJ7EtNjn1ugyd48CpHi33b2jHxe5IaftL0jZJq0IIP3pjeuJ6xwHA5ZLed3yVLg4hfGhojZfUJ2lGSrdbQwive7y5yOOdWHZc4C7Hp+Atp9Ybhs7TDV/0CAHHfAHk+0U0AJzm0LnT0PnE46f0FbESuFdSWuHGSVrq0NlitHcm0zap1K4AIYSdkt4zul3rkPpK0rGU9smSzrBEaleAhF6j/VJLIIQwKOkbo5s5wq5rAd6VlLapayZwukPne6Pd1KhlAUIIhyTtNrqd7ZDqM9rNzcO1LEDCHqN9lkPjkNFurpnUuQD9Rrs1fyTHnJC5NlDnArQEdS6A9f3sefrGmtawPiG1LsA5Rrt1g5Wk6Ua7WcRaFgCYLslaNPnWIWXdqM21jloWIBnppl37gRDCXoeONdD6yRKoawFuN9qteR4B4ySda3SzBmr1KwBwoSRrUciaK5Kk84yb8FFJ5tpHrQoABEkrjYWoAUlrHXLWfNGuEII5XV6rAkjqlnS10WddCMHz9KWls91jKLcdvcCnKc0NL0nmBXClpKccXVc5tMZL6jK6bfa7c2CtTDlp9UX5DU696wyd40Obi3PDn2OTVt2WMgAsdOq9amilfRs0hj+/bp4HJow2rtP7VoefJ51apzh2CT7k0cpExbcm7gBcO/+ARxzXNdebVzcV3py7DzjLqTMNOGhYMgdxDVHh7ekXZcjBY45ruS1LXjNR8wc05gC/G3Z+zvqARnxEyUEygl7n2K5yXwhhZdF+MlGRh/Q8Wxr7gMnN8NMQY/gx1QWOZ8MAuov2MmrG4IPaHcmvNIsvWv5B7SHG2FEFmx0WBoHLivJRCBU7rMMzwdd6VOS4mp3eEXTL4jwdsdkFWO4I/Sswv4j4TWeMHll2UxGxS2OMHdp3woi9EsRjK1uAeHBrixCPLm4B4uHdLUDVj6+P/8AhEolEIpFIJBKJRCKRSCQSiUQikerzD9C1KeayVoBqAAAAAElFTkSuQmCC",
	server = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAD5klEQVR4nO3bPYgdVRjG8f+rsQhqNEYUIUJEXD9jEU1jWgvBwmVTSogIRgRRFCwtIkhKWxWsRLtVUIONpVZioRaL8SNiUFExuOtCYrLksdgpJKz3nLnnzM7Mvc+v3fM179m583HvA2ZmZmZmZmbzJEo6S7oVeAx4FLgN2AtcXW95g7QK/AScAt4D3o+Ic9MONtUGSNoLHAeOAldOO/mMWANeBV6LiIttO7feAEmLwNvANW37zrivgaWI+K5NpyvaNJb0PLDs4m9pP/CppANtOmWfAc1//nLbTZtDfwIHI+J0TuOsDWg+81f8n5/tc+ChiNhINcz9bz7u4rdyEHgqp2HyDGhuNU/7bqe134F9JbeosLkBzyptRdKipGurLX+gJO2R9IKk9Yy6LNWY8OOM4l9f5ehGRNIhSecTtXmnxkTfJCZZrHJEIyTp5URtvqwxyVpikl1VjmaEJN2SqM1fqTFyLsKaOEBE0fuksSutz47qK9qCpHuBY8ABQMAXwJsRsbId849a4hSbuPtN/yclXdii6z+SjmauYUHScsbHYQ1rzVwL21GfTieQtF/SxoTuF5uzY9IYC5LOti5jubM5m5AaJNW/6/c6xxIPcDuaNpOcAHZXXleO3c3cnep6A+6v0ObhSmuZRudzd70BOZ+B5Z+TI9b1BnxVoc0nldYyjT7n3lRykZF0X3Oh/T8XJN2TGGOmL8JJpRNIeqK55bzceUlHMtcws7eh2/IkLOlO4Gnggf88iL0eEd+m+g5daX38KqJQaX1yLsKriQXcnDHGTJJ0XaLJ36kxcjbgTOLvWV+9zajUc8IvxTNIejdxnTkn6VDxRCMj6QZJpxK1+ajGRIcz7hzWJb0o6cYqRzdgknY1NUkVX5KeSY2XcxHeCfwI3FTtKObDRvOl/M+TGiWvAc23+q9UXdp8eCtVfFr8MOsq4LPm9y6WtgrcHRG/phpmvQtqfvV7GPijyvJm2yXgSE7xafMyLiLOAI8AvxUtb7ZdAp6LiA9zO0zz8/Tbm2BCzrv+ebIKPB4RJ9t0av06OiK+Bx4EXko9Jc+JDeAN4K62xadCRGknsAgsAXcA+4DU4/nYrTdvB34ATgIf5NztmJmZXc454facEx4Y54QHwjnhnjknPBDOCQ+Ac8I9c054AJwT7oJzwgPhnPAAOCfcM+eEB6C0Ps4JD13iFHNOOCFnjM4mcE7YOeESzgk3nBMu4JxwgnPCw517U8lFxjlh54Sn4ZzwmJTWx68iCpXWxznhAs4J98854b44J9wT54THwznhnjkn3CPnhHvknHCPnBPukXPCPXFOeJs5J2xmZmZmZmY2tX8B3TrBFD8MiM0AAAAASUVORK5CYII=",
	shield = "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",
	gear = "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",
	layers = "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",
	sliders = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADqUlEQVR4nO2czU5UMRSAT41oIiCwkAUB1IDozkTRxJ+n0B3KlqiJS1QeSQ0+gW8giluNuiEG/AMkAgtMPjcXMyLM3Du0Pe2d8yUsJrS3Pad3Or2dbypiGIZhGIZhGIZhGIZhdApOuwOxAHpEZLh4ueSc21TuUr0BeoFp4Dmwzv+sFf+bBnq1+1sbgC5gBljZJ+kH8R14DBzX7n/WAKPAYoXE72URGNWOI0uAKxXv+oNYASa148kK4LSn5DcOwoh2XFkAHAPeekz+Lq+BrtD9PxK6gQg8EJGLAa57SURmAlz3H7J+DiiWjx9F5FSJ4jtFWRGRcRE5WqLOVxEZc879OmRX60mxhm/FJjAL9DXU6wceAVsl6t/RjXIfgAlgHtjwMNeGZAu41iSOG8D2IdvYKHIxETP5q54SFJrZEvE88dTWajuDUPkzAJgXkVtV6ymwIyKDzrn1ZoWAgWKuL/OZ0IoXzrnbVSq0MwA/ReRk1XoKvHPOXShTEHgvIuc8tLnhnOsrUe4vdViGHkSVm0ttNdjOALwM0I8QnAX6WxUqpqAzntqsnJt2BmBORNbaqBebrpIPUvc8zf9rRW7Ck9ky9HqTOG5mtwxNCeBuiQRtF0vNgYZ6A8BcyeRPhYyhDlsRH0RksETx3yLySUQQkbGS084XERm3rYgmAA8POYU04752fMlTbEe/CZD8hRjb0clMQYexFoAhEXklIkOeurMiIledc0uerpcevq0FYBJY9nDnLwOX42RBgZDWAjBSfJPVLgvAcLM2siaGtdAwwFXeDd9qr6XEthaAHmAKeHbA9vkP4GlRpidOFpRIwVoAuoHzxd+JcNEmRu7WQmhibEdnbS2EJuhzgFkLynSstRAaj9vRMayF0GRtRcS0FkKTnRWhYS2EJisrQsNaCE1WVkQW1kJoNK0IDWshNFlZEbGthdBkaUXEsBZCk64VUQdrITQxtiLMWtDErAVlcrcWQhNlfZ2DtVD7syRSsxY68iyJFKyFjj9LQtNasLMkGohtLdhZEi0IaS2kYGV0LKlbGXX+kd4uSVsZtd1nF7My9KmtlZHRj/Ra4cPK2MnZitDGp5WRnRWhTQgrIysrQpsQVkZWVoQ2SVgZdT4rohUhrIysrAhtfFsZWVoR2viwMuIuQ3MiByujE7YizMrQxKwMZczKSABgCPjsMfnL9oVMRVKzMjqSFKyMjsfOkkiEVM6SqPVzQBWA7j1q4pZylwzDMAzDMAzDMAzDMIya8QeH9VV/mbXeJgAAAABJRU5ErkJggg==",
	moon = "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",
	eye = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAH7klEQVR4nO2cbWyeVRnH/3fZ1klLsgF7VRCBgTIBw0BNQFRUGL7FKGIiUQREGOuA4QeJX1A3Y4wfjGZsTYjLRGMUicaYmOiHKSIIuiHbRMbAF17GXo0rpaVdaX9+4HqyprbPfZ1z7ue5u3l+SdOmW6///1z3/Zz3c6RMJpPJZDKZTCaTyWQymUwmk8lkMsc6Rd0GQgE6Jc2XNFPSXPv1fySNSNpfFMVwzRaDmLYPADhO0pslLZN0oX1fImleyZ/ul/SMpC2Sttr3p4qiGG2T9aMXoAv4FHA/0E919AM/Ba4Gjq+7nNMKoAP4iCVooMKkT8UAcB/wIWDa1gAtB5gJXAs80YakT8UO4LPAzLrz0TaAGcBK4LkaEz+RZ4EV1u4cuwCXAtvqznYTHgfeVXeeKgdYBPwIGKs7ww7GgB8CC9qRm5Y3QsCHJW10dB9D2CdpwPr/svFAl6Qqk7Zf0nVFUfyqwpj/Q8seADBb0rckrUzQGZX0Z/tq9OmfLori8BSasySdNW7scJF9j63bkfRdSV86qgZ4wKlWn8bwKrDZGsXkNxpYCNwC/A4YjfT0GHBKNdlpMcA7gD0RhRwC7gWWtNDbacB3IscbLwJvb5W3SrBR7CuBBRsA1gAnt9HnPGAtMBjodRD4ZLt8BgHcGPER/yVwWo2e32CfuhDGgJ66PE8KcGtgF/NZ4P11+24AXAE8H/gQVtXtW3rN/BcD36D7gbmO0G0FOBH4WWBZ7qjb9I0Bb/4wcFOCViewHFgPPADsBF62r532u7vt/3Qm6Kwwrx7GgBtitZIAPgaMOI3+G3hPpM5ioBd4yakF0AdsABZFal4M7HdqvQpcFaMTjc3pDDkNPgmcEaEx23oqKVPULwNfs0FhqP4S4CmnzivAxaEaUQBvBPY5jT0R8xba3NEjCYmfyB8jfcwPmDw8AJweqhFqqBvY7jS0BTgxQuN84IWEZE/F88B5EX5OArY6NR4HukI1Qsz8IMDInIj4CwO7g6HsBl4f4WtuwCdhU2h8r4mrnQaeARZGxJ9tVUWr2QK8LsLf/IA24ZrQ+GXiZzh7IXuBN0VqrElMbAhfSciDp3fUV1l7YEuInjdzGLg0UmOx9Vg8bLeR9zm2i6LLfr7N1ng99Md8SnWki+rpAf7JpsfTAL7uLNS1CRq9jvhDNkjqaBKnw9abPQOp9Ql+r3fmZG2sRkPoXOCwQ+ieBI1OR/U2BLw3IOZljofQl/KGAhsdeRkB3hYr0AE85BDZBZyQUJArHRo3R8Rd6Yh7RYLvLhtklvFos09tM4GbHcGHop/wEZ31JRrbYwoAHOdoE9Yler/A2R6EvUDAHOCgI/BtKQUwrQdKNKKnfYHbS2JvrsD/akeeDgSNi4A7HUF/X8XWPkff+i0JsZeWxN5Zgf8CeNCRrztDgm4uCTYMnJNq3rTKNuF2J8TuLondX1EZljoa/Uk/beGNwxGOho2tZeUbq0iniM3HVAZ/U/J3syT1VrS7+MWSfz81IXbZVpI9CbEl6y1K6rUDI82YNKdTPYBeSQdLAl4i6XafzaaUJeEDCbHLupm7E2I3WC2pbC3goKQNQVGBm0rqNKwLdkGKe0c3dEfMrmXrhv61JHZqN3SZc9T9hZjgHcAfHMGfThyILXdorIyIu8oR9/IE3122Fl3GI1EDMRN5q3Mq4nsJBem0aYFmDAOXBcR8n+PNPJQ4FbHJkZcR4PxYjYbQWocQwPUJGhsc8YeBnmbVkVU7q5zVwt0Jfj/vzMmaWI3xYjOAhx1ih4F3R2osCpiO3mEj3KXWz++2n1c76vwGKdPRlwRMR1dz9Ak43VFNYIv1wTsg1P4FmbsiPS6xaYUyDsUuTDUT9y5J/j1yB0K7liQfitm4ZYtG/3BqfDo0vtfE950GtiUsyrfy8N5uYHGEr5BF+Y2h8UOMdAccvNgKnBShcV6LdkY8B5wb4edkO6Dh4bGWbkvRkY1Ze52G/hb5xs1zTFOH8HDkTo0FAfug9rTtFI0tTHsPYuyKOfVibcJXA3pHk9EP3BVZ559tg0wPg8A7QzWSAD4auDnXvaY7QWeRTVd4emENDtlO6agzZtbV9PR2sM25H4/RSQa4IXB7+i0JWrOAy4F1wG9tPbbfvp60362z/xM1wrXFlR7n6B8r+3WxZaoE4A6n2QY/j2mcW401tr8IKMcYsLpu39Jr5nsCjyi9ACyv23cDuzlld2DygycIW4rNj8Qc0qt2xBjmOeaQ3mjKvFdLAa6KOFAxaLvv5rfR5wLgGxHHVAdqa3C9ABfZoeZQBq3n0rJDDsCZNvMaepYZq6KWtcpbpQCnBIweJzJqW156Ys94TfCy2KaoH0y4qmBLzLkCD628rKNT0jcl3ZqgM2YXdIy/rGPXVBdnmOZZdkFH47KOZQm7P5D0bUlfbtVlHe24ruZKSZvsqsmqOCCpX1KfJWmOpBMqvhJnr6TPFUXx6wpj1oM1evceRRc2bQKqfJjTA2ugH607w034S9uOm9aFrduuAP5Vd7bH8U/bhnNsX9o3Hru28jMB072tYBtwDTCj7nzUhk2AfRD4ceLUs5d+u0Bw+f/1xa2TARxvo+n7Au+GKOMl4CfAJ2KOqLaSafsG2G6ys8ddwHehpDNLbkbEblSceHn3rqIoqtoJXSnT9gFMhe21WWA7tOdY0vskHZa0ryiKkbo9ZjKZTCaTyWQymUwmk8lkMplMJpPJjOe/svj4JwUsCQ8AAAAASUVORK5CYII=",
	layout = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAE2UlEQVR4nO2cS2heRRTHf6MWGh+pmGAtptD6AAXdFLuxWxdKkcZm7dKFVCwWFaS4UBB3ruuiK1FwUQUfiK4tiK7URbSoFYuP1gdJW22hSf8uMoGQJvfMlzvfN4/Mb/dx587533O+uTNz7sxAo9FoNBqNRqPR2Gy4PjdL2gkcAPYDu4Ep4KaemuaBX4BTwHvA+865SzXq2zCSpiQdl7Sg4TMv6UVJW2rR1wtJ05IujODBVvONpHtK19fX+YclLSZ4uGX+kLSnVH19nT+d+OGW+UvS7tL0rUdQJyxpCpgFbh40cEPiK+Bh59wCBejr4rrACl/J6OEA9gJPrfidu751MVuAH8qdBq6PIi0e54BdwGTO+qwhakgLOBDwcN8BTwDjrifeoUeAfw2btwOPFaCvH5I+MTqdWUm39jZ0rd19ki4btt/OXV8MQ98bRqajPNHatl82bH+duz6rjpA+4DxwS0eRbc658wOrD0DSDuC3jiLz/jWarT7nXGfrCwmAOitYei8ODcu+RWp9lv3QYWhjSLQAJKYFIDE1BGC+66Kk7cMyLGmbUeSCVUcNAThjXA9KCWyQR4zrXSMkqCQA3xrXj0raF9uopNuA141iP1j11BCAE8b1rcCnko5ImuxrTNK4pBngC+Beo/jHVn01zANuBH72uZecWPDJuF+7ChXfAny28dXUOtbguOV8amgBzjnnP4if9Hn4HJgH7nfO/W4VLL4FsBSEK8AM8GdqLcBV4MkQ51NLAFgKwhngUeBsQhlXgWedcx9Gq9FIt/ZKlA3DvqS7fZp61MxJ2j/o81XTApZxzv0IPAS8YM2SI7EAvAnc55wzh52rqaIT7rh3DJgGDvox+y7ASh9YXPSz75/8OP+DkNHOelTXAlYxCUz4FRNbgRsi1Lno//WXfQv7J0Kd62O9+IZqfIP2q1obuhEHpLRf2trQql5Bkg773FCKRVoPAp8PujY0JABF5Nv96oc3Ev+ptgOfDbI2NERs9vl2vzb0rUxa9ATwrqSgDj9EcAn59mLXhppImgnogC7GzrdLOhVg92lJO0c02hmUs34e0tshY76y3Lgi6U5JzwSUnfWjo64FXKH+mJD0nP/TWRzsHQBv9FAEh8XmGAWsXY1lbIukLyM6ry9zfllg9mtXYxrbKelcRCdulEVJj6/Qdd4oPx7NCdf6ZIdhey62wT1+I1oqFiUdWqWpk6gOWNsno7WfW77duim6AyLbH3jiUlq+PXf6HlWQPN9u/cty/l5BhKl7+fn2Eskp3973HRzBF6O1n1u+3bopugMi2x/oFVRivj13gjsoP6M8kUHK929gr3PuNBV0wsWfFVF6AGo5K6JYajgr4r+uQjW0gLrPYsid3PPtm2EYepdx/SXnXNy061LTPQm8ZhR7ILbdUVPDWRGduafc+4DiF+dapNbXzorInBaAxLQAJKYFIDEtAIlpAUhMC0BiWgAS0wKQmBaAxLQAJKaGPWK56+ukhj1iuevrh6R3jG8Ol4a1Ryxgm9JHueuLYSj3PWJZ67PqC/keMJbzmWx+7Wi2+nqfGZf7mWy567MKhS7MyvpMttz1dRE0D8j9TLbc9UUjxz1iJemLFYSs9oiVpi9WELZIet4bHTZXJB2TdEct+lZS/B6xkvU1Go1Go9FoNBqNzcn/Zt872A6RKoIAAAAASUVORK5CYII=",
	globe = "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",
	users = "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",
	toggle = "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",
	bookmark = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADjElEQVR4nO3dS4iNcRjH8ed1mcyMW8jCBqVEmgUpyT1pEiWxnR2W7GwsLC1HNigbSxaa1SSkZmFjQ1Gi3G9JEoYZl/la+E/pzJjznvc873neMb/Papo6///v+f/m3OsdMxEREREREZGpJCtrYWCdmR0xs+1mtszMZpS1V0l+mNkzM7thZmezLLsTHSgXoAO4AIzw/xgBzgPt3ufleg8AOszsqplt8ly3QgbMrDvLsm9eC07zWig58x8fvpnZFjPr9VzQ7R6QHvNvl/m8UhGY2Vqv5wTPe8CRKXD4lmY85LWYZwHbHNequh1eC3k+BH03s5le61XccJZlszwW8iyACTfKskn18NSqebxfBUmDVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBJtsF9Iz+3MhjblmdszMdqZfXTez3izLPgVHi1PvqneO++wGno+zxWtgv+M+LZnHTdmBgQXAuXr7AJeAxVWfx12ZgYGDwLschz/qA3C4qvOUoozAwFKgv4GDr9UPLK3KPKXyDAxkwGHgUxOHP2oQOA5Mj5qnJbwCAyuAmw4HX+sWsLrV87RMs4GBmcAJYMjtyMcaSnvUvbhgs/O0XDOBgfXAXbdjru8usL6seUIUCQy0A6eAnwUO8RWwD+gGnha4/a/0sna21zyhGg0MbAYeFDi4kXRwc/5aq6OJIh8DO5udJ1zewMA84HT6C2zUI2D7BBk2AvcLrDsCXAQWNjpPZeQJDOwBXhQ4oB/pL7zu1WrTk/lxYLjAPm+AA3nnqZQcw10ucCAAt4GuAnm60m2LqJu1nFNsQsFBJ/K1yBuomkzT0hu6z97hfE/PgfN8A8BKx2zLgWueAb2yuXGa6yNwFHD/oih9vNEDvPcI6p2vaQ4zXQGWtCDnkrSXCkjeAj0BefcCL6d6AZeARYGZ56c3dQ3/y62ozP/UYP4nwK7ozKOArcDDyV7Alxy5fwK9QGd03lpAZ8qW5+OML9F5xwD66oS+B2yIzlkPsCFlnUhfdM4xgFXpZWStYeAk0BadMS+gLWUe7+OMj8Cq6IzjSiX0pa8BB9PPa6JzFQWsGWeeah6+iIiIiIhMGr8B8JMbdTVilZcAAAAASUVORK5CYII=",
	pointer = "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",
	sparkle = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEiklEQVR4nO3c3YtVVRjH8d+KVCJHSVKjNG9CU3PqxurGwqJS0LoJuoiCLoIggqgbCXqhvyC6rahLc6K30V6ueiXSqbQJnQwvjCgIysYZC8aZ6dvNs3FzOnM8Z/bLOuvs5wMb9pw57PXsZ52z9l4v+0jOOeecc84555xLBHAVsCZ2HEVcEjuAgoZtS9YgVMC22EEUcWnsAAq6SdJ87CCKSL0Cdkiaix1EIwHruGBd7HgWK+VrwM7c/m0R4ygk5Qq4N7e/N2IczQMsA6ZyTdAksDR2XIuR6jfgbklDub9XSrozYjzNArzL/x2IHVcjAGuB820qYCbFYYkUm6DHJS1p8/pSSY9FiKc5gJXAmTaf/syfwFAXh+obqX0DnpR0RYf/r5L0RI3xNAewHjjX4dOf+RvYEDvegQO83UXyMyOx4x0owCM9JD/zUOy4BwKwucump9U0sDF2/EkDVgMnF5H8zClgbezzSBIwBHxTIPmZI8Dy2OeTFOvtlpH8zFiKveQorM0/VWLyMyeBTbHPr68BDy/ygtutf4BHY59n3wE2AO9UmPhWbwHrY593dDa287z1Xut2DngWWBE7D7WzFW0vAn9FSHyrM8ALA3+7atOIe62paTeeH9t5G+7YAyyrKy+hyoNbO7tT0h5Ju1qmEfvZtKSPJI1K+jSE8EtVBZVWAfYVHpZ0o61Y2yHp2rKOH9nPkr6QdEzSuKTxEMLvZRy4zPkAbJu3bZBWrM1L+te27DxLUXUTdI2k223dzm5bvZCCSUkfWhP0WQjht9gBFQYsAXYDIzaB3m9mgAPALqDdnPPgANYAz9kcbmx/WH9gdey81M5GPJ+pePhhIVPAPh8pvbDSeaTG5O+365PLA+63dZ5VmQIejH2efQ3YWHAWbCETwHWxzy8JwCrgqxKTf6SRF9kigOWWuKK+9gvtIgFXAj8WSP5PPhVZELDJlpj06qy3+SUBHlhEBfjdTpl67Cfsjx3vwLHOWjdN0ZR3sipiYzYXsy92nAMLWOEPaEQUQpiS9HKHt7wUQpiuMaTmGbSH9JK0wCKuN2PH1Ri2dKTVPbHjagxbY3Q2l/zJVKcRk7oIZ0IIM5I+zr10KIQwW3W51he5usxjJlkBZjS3f6imMrfbVpqUK+CT3P7nNZV5i6Sbayqr/wGngVM1lncCmCjzmKn/ZtyXdf1oHzAsabPtbw0hHC/juCk3QZJ0VNJ3NZX1dG7/qZrK7G/AXcAdNZRzAzCXu+2dA7ZUXW7fs2GJSh+ssLnpH9p0/E408umaOlnyP+gw+nrQJ/wrYs1Ou09+q++9OSoRsA14o6XNv5g54HWg59+xrvT5gBTY9OV2SbdKuk/S9QUPOSHpPUmHJY2FEH7t9ObUb0PLgD35Ml9Sn6L1aRrXC2Ar8FqPTdAs8KpfC0oEbAHGu0j+UaBos+XasdvQgx2SPwpcHjvOgQZcBnzbJvnHPPk1seYof02Y9WanZnafn3kldjyNYx20jN/txAAcB8bLPGbqEzJ1e986WKXxCujN4bJn4LwCejPmwwvOOeecc84551wR/wH4NcdDtF9GkAAAAABJRU5ErkJggg==",
	key = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEaUlEQVR4nO2bzWteRRSHz02sUtsoSFuwSXGXjctW020F7VYptPix9W9wI8WNtbrTbvxYCDVQLEasC8GFuharO4W6MI1tLdgobbXQguZxcwIhJu+ZuTP3nbn3PQ9kk5l3zpnfuXfumXPnijiO4ziOEwwwDywBt/VvCZgv7ddEACwAN/k/f3oQOmaE+OsslfZxsASID3CrtJ+DJFB8D0AXRIjvS1BuIsX3h3BOgIMqagg3gYXSPg8GF78gLn5BXPyCuPgFcfEL4uIXJDLPd/Fz4uIXxMUvSG3iT3U5eG2omF+KyMOlfZk4Iq98X4JykiC+ByGVyDzfCsLh0vPpFRnF9yDE0iLbqSYz6j1tUs3a0tPekiKkv4JMJMdV7C/hW5JzCRnnMZRB7IRz73CbpvlWRI6KiJ/zsehyh+tHEQ3GscP1w7jbkEH8mCD4cfSN+A63IB3ucIssKU2XgwNTIrIgIkdE5KCIzIvIrIjs1i5/i8hvInJJRL4Xka9E5Lumada2GS8m27mlmYxE/ObTpmmOhc+wUoADwGngaovl4Ir+dm7TmOPY4fY77QT2AO8B91oIv5l7wLs65rh2uP0NAPAC8EcG4bcS9E5E35Qdbv/yemAH8H4msVMIqlAOKq8HHgS+KCD2ZqLKw4PI6/XK7534g6FPy87g0AduDL8Ap4Cngf169+wAZvV/bwDLkWPemVTx90ZkO8vAcd2QWeNOASeAy4FjrwK7rXEHh+b5IZwFdrUYfwb4LNDGyW5mWSm6ww3ZZL0FtC5z6N3wQYCd28C+vLOsGC0RWJxNEX+DrSngQoC9U3lmVznAdEBtZ7nNsjPC5gxwzbD5a8gzpvcAhwOuxuMd2H05wO6Tue2Oi5gr5ymjfVlEPkn0Zys+FJEVo4/lW7XEBOCQ0X5uuzp+Ck3T/CMiHxvdLN+qJSYAVq3km0RfRvG10d6vOs4GYgLwqNH+U6Ivo/jRaLd8q5aYAFi7ztVEX0Zxw2if6dB2pww/faucmAD8ZbTvSfRlFHuNdsu3aokJwHWj/fFEX1LGtnyrlpgA/Gy0H0n0ZRRWnn+pQ9udEhOAi0b7812UBIBpETlhdLN86z/6MtvCEqqN3ZcC7D6R2251aHXyiiHEZSBbSgg8pMW2Uaz0uRgX7LiWGRaNbo+JyEc5BNExFkXkgNF1sYsSSJUAc4EvZN5OCYLebe8E2LkLzOadZeXoccEQLrRZjnTZ+TzQxpluZlkxelZzNVCga1rPvy9g3GngxYDnzDq/A4+MZ9aVARwD1gKFQh+Up4FndBm7H3hA3zEfBd7UPqH8CzxbWoeiAK9FCJabV0vPvzhAA5wrIP5Sjpf+gwDYCZwfo/jngZ2l510Veie8outyV6zpM6S3G67OAZ4Drncg/o2Jf+CGAuwCTuqJtVTuAmcmNtVMAdinp6GtOs5WrACvA/tLz2McjOMz1UNaz1//THVu02eqV/Vdw0X9TPWHiantOI7jOI7jOI7jOI7jOI7jOI7jOM7g+Q+d/nW9B3l4sQAAAABJRU5ErkJggg==",
	activity = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADLElEQVR4nO3cQU4UQRTG8VckJrgzcAJJ9AZ4AjbEGFe6RXSjrr2EBzC4Iq41REmQlR5AvIJ4AkKMC4kY+LtpDBlnul4XVVMz3d8vYcNUp19Xzbx+/aYyZiIiIiIiIiIiIiIiIiIiIgUBt4Ed4GfztwPcrh3XIDSTf8z/joFbtePrPeDDmMm/8LZ2fL0GrABnLQtwCizVjrOkhcrnfxaJ4ZqZ3Z9iPMMBLAJHLe/+C/u1Y+0l4JFj8nufhmqmoOfOcUpDuQF3nO9+paESgDcdF6DXaWiqgGXgpOMCAGzWjr2EGveAJ2a2mHDcgwKxDAuwABwmvPt7m4am/QlYN7OVxGN7WQ1NewG8peckSkOpHH0fgG9DS0PT/ATE+j7nZvbQzE5bxvQyDRUHXHf0ffaasfuRcXoo68rZ91lvxm4OLQ0VBxxEJvUQWGjG3gB+R8b38qGsCGff58XIMUpDuTj6Pr+A5ZFjlIZycPZ9tsccN5g0VLoM9fR9tkb/EUL4YWafI8cN56FsZN9OTgct58yehgpex2V59zW17NvJYaPlvEvNJLdxp6HC1zHOcZZFaFazhCPgeuTc2aqhyP6jUnZicXnuAWvei+xoO4RwEhnzLvL6micNAStmdq9beFlE567Wl/LnZvbaMW7XzP60vO7tDT2dgT1QY3mC+lTgvHshhO+xQSGEY8f5W6shYNHMHneOMI+rz12Bm1enm9NVqyFgI2PsXeS5CVu+8i2pPLtqNeToQ+XWv+31qdVQSh9KxkhNQyl9KBkjpTeU2oeatpkszUYl9oaS+lAyQZc05Nx/9KX2Nc2VLmkIuBsZR1sfSibwVkPAx8i4o+YBTbpwpqFVx/6jl7WvZS45H8pim7vOmuacpHCkoZi92tdw2VyUoSNiLeqYV5niGCZnNTTJv/1Hs2KmgvFwPpRNshVCOM8c0vA4qqFx1PfJJTENVe/79EpCNbRaO+Zx5u4ecEmXaugghPC1YCzD0zENqe9TgjMNRfcf1TTPKcicaciz/0hSONLQGXCzdpy9BrxvWYDd2vH1XuRH//qzNWSW6WcvRURERERERERERERERERkFv0F8TEPu1wqD8gAAAAASUVORK5CYII=",
	move = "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",
	plane = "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",
	arrowup = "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",
	ghost = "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",
	camera = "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",
	knife = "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",
	side_home = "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",
	side_performance = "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",
	side_visual = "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",
	side_audio = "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",
	side_server = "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",
	side_protect = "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",
	side_scripts = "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",
	side_settings = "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",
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
	local n = 0
	for name, data in pairs(ICON_DATA) do
		local assetVersion = (name == "mascot" or name:match("^side_")) and "v4" or "v2"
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
			-- Remove only the previous generated copy after the v4 asset is available.
			if Env.delfile and (name == "mascot" or name:match("^side_")) then
				pcall(Env.delfile, "SillyOptimizer/icons/" .. name .. "_v3.png")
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

-- cada aba tem a própria cor de destaque (sempre pastel)
local TABS = {
	{ id = "home", name = "Home", kicker = "HOME", accent = C.Coral,
	  title = "Olá!", sub = Env.touch and "Seu celular, a conta e o que está ligado" or "Seu PC, a conta e o que está ligado" },
	{ id = "presets", name = "Presets", kicker = "PRESETS", accent = C.Salmon,
	  title = "Desempenho em um toque", sub = "Escolha um nível ou deixe o benchmark decidir" },
	{ id = "tweaks", name = "Ajustes", kicker = "AJUSTES", accent = C.Gold,
	  title = "Ajustes individuais", sub = "Ligado = otimização aplicada · Desligado = visual original" },
	{ id = "farm", name = "Farm", kicker = "MODO FARM", accent = C.Peach,
	  title = "Deixe rodando leve", sub = "Fique no jogo gastando o mínimo de bateria e calor" },
	{ id = "network", name = "Rede", kicker = "REDE", accent = rgb(150, 205, 230),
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
	{ id = "home", name = "Home", icon = "home", accent = C.Coral, subs = { "home" } },
	{ id = "optimize", name = "Desempenho", icon = "gauge", accent = C.Salmon, subs = { "presets", "tweaks", "network", "farm" } },
	{ id = "visual", name = "Visual", icon = "eye", accent = C.Pink, subs = { "visual", "hud" } },
	{ id = "audio", name = "Áudio", icon = "wave", accent = C.Rose, subs = { "audio" } },
	{ id = "server", name = "Servidor", icon = "server", accent = C.Butter, subs = { "server", "friends" } },
	{ id = "protect", name = "Proteção", icon = "lock", accent = C.Terra, subs = { "protect" } },
	{ id = "custom", name = "Scripts", icon = "spark", accent = C.Peach, subs = { "universal", "murder" } },
	{ id = "settings", name = "Configurações", icon = "gear", accent = C.Apricot, subs = { "config", "profiles", "fab" } },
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

-- ícones desenhados com formas cheias e arredondadas (nítidos, sem serrilhado)
-- traço consistente, cantos redondos e o mínimo de diagonal
-- ícones desenhados (PNG) de cada grupo e sub-aba; GLYPH fica como reserva feita de formas
local PIC = {
	home = "home", network = "wifi", visual = "eye", audio = "speaker", server = "server",
	protect = "shield", presets = "layers", tweaks = "sliders", farm = "moon", hud = "layout",
	friends = "users", config = "toggle", profiles = "bookmark", fab = "pointer", universal = "globe", murder = "knife",
}
Ext.PIC = PIC
-- Família premium exclusiva dos ícones do menu lateral.
-- Mantida separada de PIC para não alterar ícones das sub-abas, Home ou demais telas.
local SIDE_PIC = {
	home = "side_home", optimize = "side_performance", visual = "side_visual", audio = "side_audio",
	server = "side_server", protect = "side_protect", custom = "side_scripts", settings = "side_settings",
}
local SIDE_GLYPH = {
	home = "sideHome", optimize = "sidePerformance", visual = "sideVisual", audio = "sideAudio",
	server = "sideServer", protect = "sideProtect", custom = "sideScripts", settings = "sideSettings",
}
local GLYPH = {
	home = "home", optimize = "gauge", presets = "spark", tweaks = "sliders", farm = "battery", network = "wifi",
	visual = "eye", hud = "panel", audio = "wave", server = "server",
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
	if kind == "home" then -- painel / resumo
		for _, p in ipairs({ { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } }) do
			part(p[1], p[2], 8, 8, 2.5)
		end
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
	elseif kind == "sideHome" then
		part(-5.5, -1.5, 12, 3.2, "full", -42)
		part(5.5, -1.5, 12, 3.2, "full", 42)
		part(0, 5, 15, 12, 2.5)
		part(0, 8, 4.5, 8, 1.5, 0, true)
		part(-4.5, 3, 3, 3, 1, 0, true)
	elseif kind == "sidePerformance" then
		for k = 0, 6 do
			local a = math.pi + k * math.pi / 6
			part(math.cos(a) * 8, math.sin(a) * 8 + 3, 3, 6, "full", math.deg(a) + 90)
		end
		part(0, 3, 16, 3, "full")
		part(3, -1, 3, 11, "full", 38)
		part(0, 4, 5, 5, "full")
	elseif kind == "sideVisual" then
		part(0, 0, 21, 13, "full")
		part(0, 0, 10, 10, "full", 0, true)
		part(0, 0, 5, 5, "full", 0, false, true)
		part(-8, -6, 3, 4, "full", -35)
		part(8, -6, 3, 4, "full", 35)
	elseif kind == "sideAudio" then
		part(-6, 0, 5, 11, 2)
		part(-1, 0, 8, 17, 2, 0)
		part(5, -5, 2.5, 7, "full", -35)
		part(5, 5, 2.5, 7, "full", 35)
		part(9, 0, 2.5, 13, "full")
	elseif kind == "sideServer" then
		for y = -7, 7, 7 do
			part(0, y, 19, 5, 1.8)
			part(-6, y, 2.5, 2.5, "full", 0, true)
			part(4, y, 6, 1.5, "full", 0, true)
		end
	elseif kind == "sideProtect" then
		part(0, -6, 13, 3, "full")
		part(-6, 0, 3, 12, "full", -18)
		part(6, 0, 3, 12, "full", 18)
		part(0, 8, 12, 3, "full")
		part(-3, 1, 3, 8, "full", -42)
		part(3, 1, 3, 12, "full", 42)
	elseif kind == "sideScripts" then
		part(-7, 0, 3, 15, "full")
		part(-4, -6, 3, 3, "full", -45)
		part(-4, 6, 3, 3, "full", 45)
		part(7, 0, 3, 15, "full")
		part(4, -6, 3, 3, "full", 45)
		part(4, 6, 3, 3, "full", -45)
		part(0, 0, 3, 15, "full", 15)
	elseif kind == "sideSettings" then
		for k = 0, 7 do
			local a = k * math.pi / 4
			part(math.cos(a) * 8, math.sin(a) * 8, 5, 5, "full", k * 45)
		end
		part(0, 0, 14, 14, "full")
		part(0, 0, 5, 5, "full", 0, true)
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
	local sideIconSize = Env.touch and 29 or 27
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
		_, fg, holes = Ext.drawIcon(tile, SIDE_GLYPH[grp.id] or grp.icon, sideIconSize)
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
		selectTab(G.groupSub[gi], false)
	end)
	G.MainUI[gi] = { btn = b, tile = tile, tileScale = tileScale, img = img, fg = fg, holes = holes, label = label, badge = badge, badgeText = badgeText }
end

-- páginas (uma por sub-aba): estrutura visual comum, acento e ícone próprios para cada página
for i, tab in ipairs(TABS) do
	local grp = GROUPS[G.groupOf[i]]
	local grouped = #grp.subs > 1
	local isHome = tab.id == "home"
	G.pageY[i] = grouped and G.SUB_Y or 0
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
	if isHome then
		-- A Home tem navegação superior própria e não recebe cabeçalho repetido.
		local bodyY = 64
		local body = make("ScrollingFrame", {
			Position = UDim2.fromOffset(0, bodyY),
			Size = UDim2.new(1, 0, 1, -bodyY),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = tab.accent,
			ScrollBarImageTransparency = 0.55,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = page,
		}, { pad(18, 6, 18, 24), list(Enum.FillDirection.Vertical, 10) })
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

-- barra de sub-abas (horizontal) com ícone + nome e pílula deslizante
function Ext.subBar(cfg)
	local accent = cfg.accent
	local n = #cfg.items
	local itemW = cfg.itemW or 132
	local f = make("Frame", {
		Position = cfg.position or UDim2.fromOffset(G.SIDE_W + 20, 14),
		Size = UDim2.fromOffset(n * itemW, Env.touch and 46 or 40),
		BackgroundColor3 = C.Surface,
		BorderSizePixel = 0,
		Visible = cfg.visible == true,
		Parent = cfg.parent or Window,
	}, { corner(12), stroke(C.Stroke, 1, 0) })
	local pill = make("Frame", {
		Size = UDim2.new(1 / n, -6, 1, -6),
		Position = UDim2.new(0, 3, 0, 3),
		BackgroundColor3 = C.Surface2:Lerp(accent, 0.14),
		BorderSizePixel = 0,
		Parent = f,
	}, { corner(9) })
	local items = {}
	local api = { frame = f, index = 1 }
	for i, it in ipairs(cfg.items) do
		local b = make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromScale((i - 1) / n, 0),
			Size = UDim2.fromScale(1 / n, 1),
			Parent = f,
		})
		local iconHolder = make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, Env.touch and 14 or 16, 0.5, 0),
			Size = Env.touch and UDim2.fromOffset(22, 22) or UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Parent = b,
		})
		local ifg, iholes = {}, {}
		local subIconSize = Env.touch and 22 or 18
		local iimg = Ext.icon(iconHolder, it.pic, subIconSize, C.Dim)
		if not iimg then
			local _
			_, ifg, iholes = Ext.drawIcon(iconHolder, it.glyph, subIconSize)
		end
		local label = text({
			Text = it.name,
			Font = F.Bold,
			TextSize = 13,
			TextColor3 = C.Dim,
			Position = UDim2.fromOffset(Env.touch and 42 or 40, 0),
			Size = UDim2.new(1, Env.touch and -48 or -46, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = b,
		})
		items[i] = { fg = ifg, holes = iholes, img = iimg, label = label }
		b.Activated:Connect(function()
			if cfg.onChange then
				cfg.onChange(i)
			end
		end)
	end
	function api.Set(i, silent)
		api.index = i
		tween(pill, silent and 0 or 0.35, { Position = UDim2.new((i - 1) / n, 3, 0, 3) }, EASE.Quint)
		for k, it in ipairs(items) do
			local sel = k == i
			tween(it.label, silent and 0 or 0.2, { TextColor3 = sel and accent or C.Dim })
			if it.img then
				tween(it.img, silent and 0 or 0.2, { ImageColor3 = sel and accent or C.Dim })
			end
			for _, p in ipairs(it.fg) do
				tween(p, silent and 0 or 0.2, { BackgroundColor3 = sel and accent or C.Dim })
			end
			for _, p in ipairs(it.holes) do
				p.BackgroundColor3 = sel and C.Surface2:Lerp(accent, 0.14) or C.Surface
			end
		end
	end
	api.Set(1, true)
	return api
end

for gi, grp in ipairs(GROUPS) do
	if #grp.subs > 1 then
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
		{ name = "Resumo", glyph = "home", pic = PIC.home },
		{ name = "Presets", glyph = "spark", pic = PIC.presets },
		{ name = "FPS", glyph = "sliders", pic = PIC.tweaks },
		{ name = "Rede", glyph = "wifi", pic = PIC.network },
	},
	itemW = 112,
	position = UDim2.fromOffset(G.SIDE_W + 20, 12),
	parent = Window,
	visible = false,
	accent = C.Coral,
	onChange = function(k)
		local targets = { G.TI.home, G.TI.presets, G.TI.tweaks, G.TI.network }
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
		G.SubBars[g].Set(G.subPos[i], true)
	end
	if G.HomeNav then
		G.HomeNav.frame.Visible = i == G.TI.home
		local navIndex = ({ [G.TI.home] = 1, [G.TI.presets] = 2, [G.TI.tweaks] = 3, [G.TI.network] = 4 })[i]
		if navIndex then G.HomeNav.Set(navIndex, true) end
	end
	local d = instant and 0 or 0.4
	tween(G.Indicator, d, { Position = UDim2.fromOffset(0, (g - 1) * (G.TAB_H + G.TAB_GAP)), BackgroundColor3 = GROUPS[g].accent })
	tween(G.IndicatorBar, d, { BackgroundColor3 = GROUPS[g].accent })
	for gi, ui in ipairs(G.MainUI) do
		local sel = gi == g
		local acc = GROUPS[gi].accent
		tween(ui.label, d * 0.6, { TextColor3 = sel and C.Text or C.Sub })
		tween(ui.tile, d, { BackgroundColor3 = sel and acc or C.Surface2 })
		if ui.img then
			tween(ui.img, d, { ImageColor3 = sel and C.Ink or acc })
		end
		for _, f in ipairs(ui.fg) do
			tween(f, d, { BackgroundColor3 = sel and C.Ink or acc })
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
	local mobile = Env.touch
	local premium = false
	pcall(function() premium = LocalPlayer.MembershipType == Enum.MembershipType.Premium end)

	-- A Home usa duas colunas e não mostra dados redundantes sobre plataforma, toque ou resolução.
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
	end
	body.ScrollBarThickness = 3
	local dashboard = make("Frame", {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -36, 0, 552),
		BackgroundTransparency = 1,
		Parent = body,
	}, { list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top) })
	local left = make("Frame", {
		Size = UDim2.new(0.70, -6, 1, 0),
		BackgroundTransparency = 1,
		Parent = dashboard,
	}, { list(Enum.FillDirection.Vertical, 10) })
	local right = make("Frame", {
		Size = UDim2.new(0.30, -6, 1, 0),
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
	text({ Text = "Tudo pronto!", Font = F.Bold, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -25, 1, 0), Parent = ready })

	-- Três métricas úteis. Ping médio e estabilidade reutilizam o histórico real já medido pelo script.
	local metrics = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 100), BackgroundTransparency = 1, Parent = left }, {
		make("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 1, 0), CellPadding = UDim2.fromOffset(10, 0), SortOrder = Enum.SortOrder.LayoutOrder })
	})
	local function metric(order, label, iconName, accent)
		local f = make("Frame", { LayoutOrder = order, BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = metrics }, { corner(15), stroke(C.Stroke, 1, 0.08) })
		local iconTile = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.Surface2:Lerp(accent, 0.12), BorderSizePixel = 0, Parent = f }, { corner(8) })
		local icon = Ext.icon(iconTile, iconName, 15, accent)
		if not icon then
			local _, fg = Ext.drawIcon(iconTile, iconName == "activity" and "gauge" or (iconName == "wifi" and "server" or "spark"), 15)
			for _, p in ipairs(fg) do p.BackgroundColor3 = accent end
		end
		smallLabel(f, label, 44, 16, 120, C.Sub)
		local val = text({ Text = "—", Font = F.Heavy, TextSize = 24, Position = UDim2.fromOffset(14, 43), Size = UDim2.new(1, -26, 0, 25), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		local sub = text({ Text = "Aguardando leitura", Font = F.Reg, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(14, 73), Size = UDim2.new(1, -26, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		return val, sub
	end
	local fpsValue, fpsSub = metric(1, "FPS ATUAL", "activity", C.Good)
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
	quickButton(4, "Botão flutuante", PIC.fab, "pointer", C.Terra, G.TI.fab)

	-- Recomendação automática, mantendo exatamente a seleção e o applyPreset originais.
	local recommendation = card(left, 4, 104, C.Surface:Lerp(C.Peach, 0.035))
	smallLabel(recommendation, "RECOMENDADO PARA ESTA SESSÃO", 16, 14, 220, A)
	local recTitle = text({ Text = "Analisando desempenho…", Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -150, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = recommendation })
	local recDesc = text({ Text = "A recomendação considera o FPS e o uso de memória.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(16, 59), Size = UDim2.new(1, -150, 0, 28), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = recommendation })
	local recButton = Button(recommendation, { text = "Aplicar", style = "filled", accent = A, size = UDim2.fromOffset(118, 36), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -14, 0.5, 0), textSize = 11 })
	local tipPreset
	local function refreshTip()
		local fps = G.fpsValue or 60
		local okm, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
		mem = okm and mem or 0
		local want
		if mobile then
			want = (fps < 30 or mem > 2600) and "extreme" or (fps < 45 and "high" or "medium")
		else
			want = fps < 40 and "high" or (fps < 75 and "medium" or "soft")
		end
		for _, preset in ipairs(G.PRESETS) do if preset.id == want then tipPreset = preset break end end
		local already = State.preset and tipPreset and State.preset.id == tipPreset.id
		recTitle.Text = tipPreset and ("Preset " .. tipPreset.name) or "Sem recomendação disponível"
		recDesc.Text = (mobile and (fps < 45 and "O FPS está abaixo do ideal para esta sessão." or "O desempenho está respondendo bem.") or (fps < 75 and "Há espaço para aliviar os efeitos e ganhar fluidez." or "O desempenho está bom; preserve o equilíbrio visual."))
		recButton.inst.Text = already and "Já aplicado" or "Aplicar"
		recButton.inst.Visible = tipPreset ~= nil and not already
	end
	recButton.Activated:Connect(function()
		if tipPreset then applyPreset(tipPreset); refreshTip() end
	end)

	local tips = card(left, 5, 84)
	local tipIcon = make("Frame", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Surface2:Lerp(C.Peach, 0.18), BorderSizePixel = 0, Parent = tips }, { corner(10) })
	local tipImage = Ext.icon(tipIcon, "zap", 17, C.Peach)
	if not tipImage then local _, fg = Ext.drawIcon(tipIcon, "spark", 17); for _, p in ipairs(fg) do p.BackgroundColor3 = C.Peach end end
	smallLabel(tips, "DICAS", 52, 13, 100, C.Peach)
	local tipText = text({ Text = "Acompanhe o FPS e o ping para escolher o melhor equilíbrio.", Font = F.Reg, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(52, 31), Size = UDim2.new(1, -166, 0, 42), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = tips })
	local tipAction = Button(tips, { text = "Ver ajustes", style = "tinted", accent = C.Peach, size = UDim2.fromOffset(88, 30), anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -12, 0.5, 0), textSize = 11, radius = 9 })
	tipAction.Activated:Connect(function() selectTab(G.TI.tweaks, false) end)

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

	local system = card(right, 2, 176)
	smallLabel(system, "STATUS DO SISTEMA", 14, 13, 170, C.Peach)
	local presetStatus = statusLine(system, 40, "Preset", State.preset and State.preset.name or "Manual", C.Good)
	local optionStatus = statusLine(system, 68, "Otimizações", tostring(countActive(OPTIONS)), C.Good)
	local protectStatus = statusLine(system, 96, "Proteção", tostring(countActive(G.PROTECT_LIST)), C.Good)
	local hudStatus, hudDot = statusLine(system, 124, "HUD", Hud.Visible and "Ativo" or "Desligado", Hud.Visible and C.Good or C.Dim)
	local networkStatus = statusLine(system, 152, "Rede", tostring(countActive(G.NETWORK_OPTIONS)), C.Good)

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
		if ping and ping > 150 then
			tipText.Text = "O ping está alto. Confira a aba Rede e evite downloads em segundo plano."
		elseif fps > 0 and fps < 35 then
			tipText.Text = "O FPS está baixo. Teste um preset mais leve e reduza os efeitos visuais."
		elseif fps > 0 and fps < 55 then
			tipText.Text = "Para ganhar fluidez, teste o preset recomendado e compare o FPS."
		else
			tipText.Text = "Dica: o HUD pode ser ajustado separadamente para mostrar apenas os dados que importam durante a partida."
		end
		presetStatus.Text = State.preset and State.preset.name or (countActive(OPTIONS) > 0 and "Personalizado" or "Padrão")
		optionStatus.Text = tostring(countActive(OPTIONS))
		protectStatus.Text = tostring(countActive(G.PROTECT_LIST))
		hudStatus.Text = Hud.Visible and "Ativo" or "Desligado"
		hudDot.BackgroundColor3 = Hud.Visible and C.Good or C.Dim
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
		if os.clock() - (Ext.tipAt or -10) > 5 then
			Ext.tipAt = os.clock()
			refreshTip()
		end
	end
	G.TabTick[G.TI.home] = refreshHome
	table.insert(G.Refreshers, refreshHome)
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
	local top = Ext.card(body, 1, 96)
	top.BackgroundColor3 = C.Surface:Lerp(A, 0.05)
	text({ Text = "AGORA", Font = F.Bold, TextSize = 11, TextColor3 = A, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(200, 14), Parent = top })
	local countL = text({ Text = "…", Font = F.Heavy, TextSize = 22, Position = UDim2.fromOffset(18, 32), Size = UDim2.new(1, -200, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	local subL = text({ Text = "", TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(18, 62), Size = UDim2.new(1, -200, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	local invite = Button(top, { text = "Convidar amigos", style = "filled", accent = A, size = UDim2.fromOffset(160, 34), anchor = Vector2.new(1, 0), position = UDim2.new(1, -16, 0, 14) })
	local refresh = Button(top, { text = "Atualizar", style = "ghost", size = UDim2.fromOffset(160, 30), anchor = Vector2.new(1, 1), position = UDim2.new(1, -16, 1, -14), textSize = 12 })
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
		local row = make("Frame", { LayoutOrder = k, Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Parent = parent }, { corner(14), stroke(C.Stroke, 1, 0) })
		local sc = make("UIScale", { Scale = 0.94, Parent = row })
		task.delay(math.min(k, 8) * 0.04, function()
			tween(sc, 0.4, { Scale = 1 }, EASE.Back)
		end)
		local av = make("ImageLabel", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = row }, { corner("full") })
		make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromOffset(48, 47), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = inGame and C.Good or C.Butter, BorderSizePixel = 0, Parent = row }, { corner("full"), stroke(C.Surface, 2, 0) })
		local display = Ext.streamer and T("Amigo") or (f.DisplayName or f.UserName or "?")
		text({ Text = display, Font = F.Bold, TextSize = 14, Position = UDim2.fromOffset(60, 10), Size = UDim2.new(1, -180, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local where = T(STATUS[f.LocationType] or "Online")
		if inGame and f.LastLocation and f.LastLocation ~= "" then
			where = where .. " · " .. tostring(f.LastLocation)
		end
		text({ Text = where, TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(60, 30), Size = UDim2.new(1, -180, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		if inGame then
			local here = f.GameId ~= nil and f.GameId == game.JobId
			local canJoin = f.GameId ~= nil and f.PlaceId ~= nil and not here
			local jb = Button(row, {
				text = here and "Aqui" or (canJoin and "Entrar" or "Privado"),
				style = canJoin and "filled" or "ghost",
				accent = A,
				size = UDim2.fromOffset(100, 34),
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
				size = UDim2.fromOffset(100, 34),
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
FabUI.mark = make("TextLabel", {
	Text = "S",
	Font = F.Heavy,
	TextSize = 31,
	TextColor3 = C.Pink,
	TextStrokeColor3 = C.White,
	TextStrokeTransparency = 0.82,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.72, 0.78),
	Parent = G.FabBtn,
})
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
	tween(FabUI.mark, 0.32, { Rotation = v and 8 or 0, TextColor3 = v and C.Salmon or C.Pink }, EASE.Back)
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
	FabUI.mark.Size = UDim2.fromScale(0.72, 0.78)
	FabUI.mark.TextSize = math.floor(sz * 0.56)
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

