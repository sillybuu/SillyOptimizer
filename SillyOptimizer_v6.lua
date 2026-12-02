--[[
	Silly Optimizer  ·  v7.2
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

local VERSION = "7.2"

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
	palette = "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",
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
	toggle = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAF9klEQVR4nO2c64tWVRSHfzvJNDIs0EzNrnhHzZosMookzLykQVRfulBJaVqf+gfqS0VWRGFpEqWhQoSUomJCaVpaodLFpLykCHlJZsYbOePTB7cgMufsfW7zvjOuB14Yzmb/1tqXWWefvdc5kmEYhmEYhmEYhmEYhmEYhmEYhmEYhmEYRmfEtYcRYLCkeySNlDRQ0rWSrpR0maSL28OHFE5KavS/7ZK2SNosaa1z7njVxisbAGCkpCclPSypX1V2KuSEpDWSPpa0zDnXWmuHggAOmARsoHOxB3gJ6Fp2n5X2HwA0SHpPUkNZmnXITkkvO+c+L0uw8AAA3SS9IWmGpIvKcavuWSpphnPucFGhQgMADJK0xN9cLzT2S5rmnNtURCT3jAXGStp4gXa+JPWV9A3wWBGRXAMATJC0WtIVRYx3ArpJWgg8m1cgcwjyM3+1pO4Zq/4paZWk9X69/bekZufcqaw+lIm/h/WUNEjSaEkPSLo74/MJkqY75+ZX6OqZmA8cybB8awEWAXdU6ljJAH2BV4DGDG095SNDZU51A7ZkcGglMLAyh9oBoBcwDzgd2eYmYGhVzrwb6cQx4OlKnKgRwAPAocj2b/VhrVQHGoDWCOP/ALeUarxOAG4AfoschLfKNOyATZGdP6g0w3UI0BvYFtEXLcDNZRmdFGHwWEeY+cAAYJa/P20Hjvrfdn/tBeCagEYfYHdEn6wvy+mYjbW6jvlAP+ADPzNDtAJLgetS9Ib7SRei2KoIGBVhZGUhIxUDTAWaI9pxPk3AlBTd6REaG4s6Pydg4FQ9LzWBFyMXD0m0ArNT9NdGaOQPzcC+gPjC3OIV42d+kc4/dxDa/E8AhkWEtffzNmBwhHO3F+2oKgD65ww7STQBfRNsfRaoexDIvucGPBcQ3lFGZ1UBsKDEzj/LvARbDRF1xyT5mjYyoW3m1dE90o4AAyQ9XoH0U0D/8y865zZL+iVQ996kgrQBCN1cy1nnls9USV0q0O0i6cGEsi8DdUckFaQNwPUB0e2B8lpR3Y7kma3qtvg2UC9xgy5tAC4PiO4NlNeKmyrUvjHh+q+Ber2TCtIGoEdAtDlQXiv6VKidlN90IFAv8eQwbQAIiLZLVl2dcbpswbQBaAzU7VWyL2WxvwbaoXCdGC3SBuBgQHRYoLxW7KyBduoOatpkThuA0I3lrkB5rVheofZXCdeHBOrtSipIG4BtAdFJgfJasUxSFYm0LSnr/dBk/COpIG0A1gZER9bjIYxzbq/PaC6bj5xz+86/CDhJ4wN1t2a2BnSJOIhelFm4HfAHME0l7QHh01OuTrA1NqJ+vmcTYG5AuAUIxb+aAEyIPAEL0QpMTrGzJFB/d5FGxOz0rcltoGKA2SUcyMxK0R8Wof9a0Ub8EOHoM4WMVAgwJWc4agRSFxrA1xE6w4s2YGKEkaNAvT4XnM1we8cfoYZoBT5JivnnaD4fobWuDOddZGbELuCqwgYrxJ+UzQRWAL/7U7Nm//dyYEZbe/5t6NwGnIjok/vLcnx05A1tG5C489cZ8Ee1ByL64ruyDb8dYRQ/m5K2bTs0wBh/xhuiBRhVtvFukWl5+OeHiaU6UGN8zI8JOwBvVuXE0IwrivkdPST5Nsesds7yI3BJlQ5NiFxNnKUReBXoMC9r+4XHWGBxxueIQ1nDb65DFb/u/zBj/RZ/drpC0s/+TPmIc+5kHh/Kwr983cN/PmGI31gbLykxNzSB45LGOee+z1Ip96mWfzFt7gX0bnAaxyU95JxblbVi0feEH5W0IMcLe52Jw5ImO+dyJeKW8aZ8g6QvOugHOYryk6RHnHN/5RUoHD58ZtgISYuLanUgWiXNkXRnkc5X2ZkNwDRJr1ecm1NrNkia6ZzbUmtH2gTo6vPyd2VYvnUE1gGhk6/MVPnBpi6Spkh6QtJ9ki6tylaF7PZfRvnUORdKwM1Fe32yrLukcZJu9VnXg/3nAXr67y3Ukv983s6/kvZI2uE/W7a2aHw3DMMwDMMwDMMwDMMwDMMwDMMwDMMwDMO4cPkfG3K3Q090dCUAAAAASUVORK5CYII=",
	bookmark = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADjElEQVR4nO3dS4iNcRjH8ed1mcyMW8jCBqVEmgUpyT1pEiWxnR2W7GwsLC1HNigbSxaa1SSkZmFjQ1Gi3G9JEoYZl/la+E/pzJjznvc873neMb/Papo6///v+f/m3OsdMxEREREREZGpJCtrYWCdmR0xs+1mtszMZpS1V0l+mNkzM7thZmezLLsTHSgXoAO4AIzw/xgBzgPt3ufleg8AOszsqplt8ly3QgbMrDvLsm9eC07zWig58x8fvpnZFjPr9VzQ7R6QHvNvl/m8UhGY2Vqv5wTPe8CRKXD4lmY85LWYZwHbHNequh1eC3k+BH03s5le61XccJZlszwW8iyACTfKskn18NSqebxfBUmDVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBFMBwVRAMBUQTAUEUwHBVEAwFRBMBQRTAcFUQDAVEEwFBJtsF9Iz+3MhjblmdszMdqZfXTez3izLPgVHi1PvqneO++wGno+zxWtgv+M+LZnHTdmBgQXAuXr7AJeAxVWfx12ZgYGDwLschz/qA3C4qvOUoozAwFKgv4GDr9UPLK3KPKXyDAxkwGHgUxOHP2oQOA5Mj5qnJbwCAyuAmw4HX+sWsLrV87RMs4GBmcAJYMjtyMcaSnvUvbhgs/O0XDOBgfXAXbdjru8usL6seUIUCQy0A6eAnwUO8RWwD+gGnha4/a/0sna21zyhGg0MbAYeFDi4kXRwc/5aq6OJIh8DO5udJ1zewMA84HT6C2zUI2D7BBk2AvcLrDsCXAQWNjpPZeQJDOwBXhQ4oB/pL7zu1WrTk/lxYLjAPm+AA3nnqZQcw10ucCAAt4GuAnm60m2LqJu1nFNsQsFBJ/K1yBuomkzT0hu6z97hfE/PgfN8A8BKx2zLgWueAb2yuXGa6yNwFHD/oih9vNEDvPcI6p2vaQ4zXQGWtCDnkrSXCkjeAj0BefcCL6d6AZeARYGZ56c3dQ3/y62ozP/UYP4nwK7ozKOArcDDyV7Alxy5fwK9QGd03lpAZ8qW5+OML9F5xwD66oS+B2yIzlkPsCFlnUhfdM4xgFXpZWStYeAk0BadMS+gLWUe7+OMj8Cq6IzjSiX0pa8BB9PPa6JzFQWsGWeeah6+iIiIiIhMGr8B8JMbdTVilZcAAAAASUVORK5CYII=",
	pointer = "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",
	sparkle = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEiklEQVR4nO3c3YtVVRjH8d+KVCJHSVKjNG9CU3PqxurGwqJS0LoJuoiCLoIggqgbCXqhvyC6rahLc6K30V6ueiXSqbQJnQwvjCgIysYZC8aZ6dvNs3FzOnM8Z/bLOuvs5wMb9pw57PXsZ52z9l4v+0jOOeecc84555xLBHAVsCZ2HEVcEjuAgoZtS9YgVMC22EEUcWnsAAq6SdJ87CCKSL0Cdkiaix1EIwHruGBd7HgWK+VrwM7c/m0R4ygk5Qq4N7e/N2IczQMsA6ZyTdAksDR2XIuR6jfgbklDub9XSrozYjzNArzL/x2IHVcjAGuB820qYCbFYYkUm6DHJS1p8/pSSY9FiKc5gJXAmTaf/syfwFAXh+obqX0DnpR0RYf/r5L0RI3xNAewHjjX4dOf+RvYEDvegQO83UXyMyOx4x0owCM9JD/zUOy4BwKwucump9U0sDF2/EkDVgMnF5H8zClgbezzSBIwBHxTIPmZI8Dy2OeTFOvtlpH8zFiKveQorM0/VWLyMyeBTbHPr68BDy/ygtutf4BHY59n3wE2AO9UmPhWbwHrY593dDa287z1Xut2DngWWBE7D7WzFW0vAn9FSHyrM8ALA3+7atOIe62paTeeH9t5G+7YAyyrKy+hyoNbO7tT0h5Ju1qmEfvZtKSPJI1K+jSE8EtVBZVWAfYVHpZ0o61Y2yHp2rKOH9nPkr6QdEzSuKTxEMLvZRy4zPkAbJu3bZBWrM1L+te27DxLUXUTdI2k223dzm5bvZCCSUkfWhP0WQjht9gBFQYsAXYDIzaB3m9mgAPALqDdnPPgANYAz9kcbmx/WH9gdey81M5GPJ+pePhhIVPAPh8pvbDSeaTG5O+365PLA+63dZ5VmQIejH2efQ3YWHAWbCETwHWxzy8JwCrgqxKTf6SRF9kigOWWuKK+9gvtIgFXAj8WSP5PPhVZELDJlpj06qy3+SUBHlhEBfjdTpl67Cfsjx3vwLHOWjdN0ZR3sipiYzYXsy92nAMLWOEPaEQUQpiS9HKHt7wUQpiuMaTmGbSH9JK0wCKuN2PH1Ri2dKTVPbHjagxbY3Q2l/zJVKcRk7oIZ0IIM5I+zr10KIQwW3W51he5usxjJlkBZjS3f6imMrfbVpqUK+CT3P7nNZV5i6Sbayqr/wGngVM1lncCmCjzmKn/ZtyXdf1oHzAsabPtbw0hHC/juCk3QZJ0VNJ3NZX1dG7/qZrK7G/AXcAdNZRzAzCXu+2dA7ZUXW7fs2GJSh+ssLnpH9p0/E408umaOlnyP+gw+nrQJ/wrYs1Ou09+q++9OSoRsA14o6XNv5g54HWg59+xrvT5gBTY9OV2SbdKuk/S9QUPOSHpPUmHJY2FEH7t9ObUb0PLgD35Ml9Sn6L1aRrXC2Ar8FqPTdAs8KpfC0oEbAHGu0j+UaBos+XasdvQgx2SPwpcHjvOgQZcBnzbJvnHPPk1seYof02Y9WanZnafn3kldjyNYx20jN/txAAcB8bLPGbqEzJ1e986WKXxCujN4bJn4LwCejPmwwvOOeecc84551wR/wH4NcdDtF9GkAAAAABJRU5ErkJggg==",
	key = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAAEaUlEQVR4nO2bzWteRRSHz02sUtsoSFuwSXGXjctW020F7VYptPix9W9wI8WNtbrTbvxYCDVQLEasC8GFuharO4W6MI1tLdgobbXQguZxcwIhJu+ZuTP3nbn3PQ9kk5l3zpnfuXfumXPnijiO4ziOEwwwDywBt/VvCZgv7ddEACwAN/k/f3oQOmaE+OsslfZxsASID3CrtJ+DJFB8D0AXRIjvS1BuIsX3h3BOgIMqagg3gYXSPg8GF78gLn5BXPyCuPgFcfEL4uIXJDLPd/Fz4uIXxMUvSG3iT3U5eG2omF+KyMOlfZk4Iq98X4JykiC+ByGVyDzfCsLh0vPpFRnF9yDE0iLbqSYz6j1tUs3a0tPekiKkv4JMJMdV7C/hW5JzCRnnMZRB7IRz73CbpvlWRI6KiJ/zsehyh+tHEQ3GscP1w7jbkEH8mCD4cfSN+A63IB3ucIssKU2XgwNTIrIgIkdE5KCIzIvIrIjs1i5/i8hvInJJRL4Xka9E5Lumada2GS8m27mlmYxE/ObTpmmOhc+wUoADwGngaovl4Ir+dm7TmOPY4fY77QT2AO8B91oIv5l7wLs65rh2uP0NAPAC8EcG4bcS9E5E35Qdbv/yemAH8H4msVMIqlAOKq8HHgS+KCD2ZqLKw4PI6/XK7534g6FPy87g0AduDL8Ap4Cngf169+wAZvV/bwDLkWPemVTx90ZkO8vAcd2QWeNOASeAy4FjrwK7rXEHh+b5IZwFdrUYfwb4LNDGyW5mWSm6ww3ZZL0FtC5z6N3wQYCd28C+vLOsGC0RWJxNEX+DrSngQoC9U3lmVznAdEBtZ7nNsjPC5gxwzbD5a8gzpvcAhwOuxuMd2H05wO6Tue2Oi5gr5ymjfVlEPkn0Zys+FJEVo4/lW7XEBOCQ0X5uuzp+Ck3T/CMiHxvdLN+qJSYAVq3km0RfRvG10d6vOs4GYgLwqNH+U6Ivo/jRaLd8q5aYAFi7ztVEX0Zxw2if6dB2pww/faucmAD8ZbTvSfRlFHuNdsu3aokJwHWj/fFEX1LGtnyrlpgA/Gy0H0n0ZRRWnn+pQ9udEhOAi0b7812UBIBpETlhdLN86z/6MtvCEqqN3ZcC7D6R2251aHXyiiHEZSBbSgg8pMW2Uaz0uRgX7LiWGRaNbo+JyEc5BNExFkXkgNF1sYsSSJUAc4EvZN5OCYLebe8E2LkLzOadZeXoccEQLrRZjnTZ+TzQxpluZlkxelZzNVCga1rPvy9g3GngxYDnzDq/A4+MZ9aVARwD1gKFQh+Up4FndBm7H3hA3zEfBd7UPqH8CzxbWoeiAK9FCJabV0vPvzhAA5wrIP5Sjpf+gwDYCZwfo/jngZ2l510Veie8outyV6zpM6S3G67OAZ4Drncg/o2Jf+CGAuwCTuqJtVTuAmcmNtVMAdinp6GtOs5WrACvA/tLz2McjOMz1UNaz1//THVu02eqV/Vdw0X9TPWHiantOI7jOI7jOI7jOI7jOI7jOI7jOM7g+Q+d/nW9B3l4sQAAAABJRU5ErkJggg==",
	activity = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAABmJLR0QA/wD/AP+gvaeTAAADLElEQVR4nO3cQU4UQRTG8VckJrgzcAJJ9AZ4AjbEGFe6RXSjrr2EBzC4Iq41REmQlR5AvIJ4AkKMC4kY+LtpDBlnul4XVVMz3d8vYcNUp19Xzbx+/aYyZiIiIiIiIiIiIiIiIiIiIgUBt4Ed4GfztwPcrh3XIDSTf8z/joFbtePrPeDDmMm/8LZ2fL0GrABnLQtwCizVjrOkhcrnfxaJ4ZqZ3Z9iPMMBLAJHLe/+C/u1Y+0l4JFj8nufhmqmoOfOcUpDuQF3nO9+paESgDcdF6DXaWiqgGXgpOMCAGzWjr2EGveAJ2a2mHDcgwKxDAuwABwmvPt7m4am/QlYN7OVxGN7WQ1NewG8peckSkOpHH0fgG9DS0PT/ATE+j7nZvbQzE5bxvQyDRUHXHf0ffaasfuRcXoo68rZ91lvxm4OLQ0VBxxEJvUQWGjG3gB+R8b38qGsCGff58XIMUpDuTj6Pr+A5ZFjlIZycPZ9tsccN5g0VLoM9fR9tkb/EUL4YWafI8cN56FsZN9OTgct58yehgpex2V59zW17NvJYaPlvEvNJLdxp6HC1zHOcZZFaFazhCPgeuTc2aqhyP6jUnZicXnuAWvei+xoO4RwEhnzLvL6micNAStmdq9beFlE567Wl/LnZvbaMW7XzP60vO7tDT2dgT1QY3mC+lTgvHshhO+xQSGEY8f5W6shYNHMHneOMI+rz12Bm1enm9NVqyFgI2PsXeS5CVu+8i2pPLtqNeToQ+XWv+31qdVQSh9KxkhNQyl9KBkjpTeU2oeatpkszUYl9oaS+lAyQZc05Nx/9KX2Nc2VLmkIuBsZR1sfSibwVkPAx8i4o+YBTbpwpqFVx/6jl7WvZS45H8pim7vOmuacpHCkoZi92tdw2VyUoSNiLeqYV5niGCZnNTTJv/1Hs2KmgvFwPpRNshVCOM8c0vA4qqFx1PfJJTENVe/79EpCNbRaO+Zx5u4ecEmXaugghPC1YCzD0zENqe9TgjMNRfcf1TTPKcicaciz/0hSONLQGXCzdpy9BrxvWYDd2vH1XuRH//qzNWSW6WcvRURERERERERERERERERkFv0F8TEPu1wqD8gAAAAASUVORK5CYII=",
	move = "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",
	plane = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAALS0lEQVR42u2da0yTWRrHz/u2pbT0RQWhgAgqCIgbMVxEEJ3VaDYqkB1dlHVkjTrEaDIiMlE3mh11HV2dMCJ4wQtIXDMKOGoQ0QpBihoVDXKripeKN3RFRETubc9+2ad7bAq2peV6ni+EQuib3znP//mf55xTEKJBgwYNGjRo0KBBgwYNGjSGUvAoAuOCYRjE5/ORRqPRvrZo0aLRCxcunKxQKF62t7djjDEFZe5gWRbxeP+fr3w+H0VFRbnm5+fvVigUOR4eHgKGYRBCCHEcx1BiFgJvb2/PxMXFTb5z584JjDFWKpVye3t7LXBnZ2f20KFDf6XkeigzJHSEEPL09BSkpKREvXr16i7+X5SWlv5mZ2fHwEDZ2toy9+/fz920adNUSrEH+k7G9OnTh2VmZq77/PnzfzARZWVlWY6OjizA5ziOuX37dnpTU9NbGBQaJsqMtbU1ioqKcr19+3Y6Cb2tra0RY4wrKyvPSaVSlpz5165dO4AxxkeOHImhRA21gDweYllW+72DgwObkJAQ+PTp0yKArtFo1CqVqr29vb0JY4yrqqrOOzk5fTHzb9y4kQq/HxERIYViTKMbmSEh+fn5iRITEyPr6uqqAaRare5Uq9WdGGPc2dnZijHGCoUiB+DzeDwkkUiY69evH8IYY5VK1a5UKuVisRjRATBQ32fNmjUiOzs7gZQZlUrVDuBJ+Hl5edudnZ21M18ikTDFxcX7Mca4paWlHmOM9+7d+2ewqDS60HeJRMLExsb6gGaToDUajZp8raOjoxljjLOzsxPIv0nC7+joaFar1Z0ajUYdFhZmC9lB9V1H311dXXmbN2+e9vjx4wJSZlQqVTvWEwD/zJkzPzIMg6ysrBBCCPn6+gorKyvPwaBBtty9e/ffuu85ZP07qcH+/v7ijIyM7+vr6590JTNdwT979uxGlmWRQCBACCE0YcIE4Zs3b8pJaYKvmzdvnjZk5UffwmnevHkOFy9e3ErOcHLGfg3+uXPnNpHwfXx8rGpra++R0DUajVqtVne2tbU1TpgwQQiSN6RkhgQ/bNgwJjY21ufWrVtpX9P37uCfP3/+7zweTwvf29vb6vXr16WQPWQmYYxxQUHBL0MGvj6ZcXV15W3btm0m2SYAfTcEPAk/JydnCwnfy8vLCv6ubr2A71euXOk16OVHn40MCQnh0tPTV3z69KnWUH3vDv6FCxf+QcIfP3684OXLlyX64MPA1tXVVQ8fPpyBZxyUNpIELxAIUEREhFQmk+3UnY2GznZ98HNzc3/i8/na9/L09OwSPlkHsrKy4gel9dTVdwcHBzY+Pt6/vLw8W7dNYAp4En5eXt52Er6Hh4fgxYsXt7qCT74+f/58x0EzAPr03dvb22rXrl1/AgfyNf9uLPxLly79UyAQaOGPGzdO8Pz585vdwQeJq6mpuSEUCge+9OjT92+++WZ4Wlra8ubm5jpjbKQx8C9fvvwzCX/s2LH8mpqaG93BJ+Xn4MGD0QO6+Oq2CViWRdHR0W5FRUX7TLGRhgTAk8lkO62srLTwxowZw3/27Nm1r8EnMzAoKMhmQNpPlmW/eGipVMpu2LAhuKKi4ndS380Jnpz5V65c+ZdQKNTCd3d35yuVSrkh8OHnlZWV51iWHTjyo0/fx48fL0hKSvr2/fv3j8yp793Bz8/P321tba3NPDc3Nz70/yE7DMmg+Ph4/wFRfPW1CUJDQ7mzZ89uhE0OU/27sfALCgp+IeGPHj2a9+TJk0JD4Ws0GrVGo1G3tbU1uru78/u199f17xzHMdHR0W7k7lFP/Lux8AsLC38ViURa+K6urjzojBoCn5SfoqKiff1W+3X9u5ubGz8uLm4yaGxvgSfBXr16da9YLP4C/qNHj64YA58cgCVLlozpV+5Hn74HBQXZpKSkRH348EHZGzLTFfyioqJ9JPxRo0bxqqurZcbCh8nS2Nj4auTIkWy/yAB9+h4eHi7NzMxcR87u3gRPgpXL5ck2NjbaZ3RxceE9fPjwkrHwyd/PzMxc1+fFV9e/i8VitHr16oklJSUZlvLvxmp+cXHxfolEwsBzOjs7sw8ePLhoCnxy9Tt79my7PpEffTLj7OzM7tixYzboqSVtpDGz9Pr164dI+E5OTqxCocgxFT5Mojdv3pTb2NigPnc/kydPFqWlpS0nj3H0tsx0Bf/kyZOrOY77An5VVdV5U+GTmZyUlPRtn8mPo6MjGx4eLpXJZDtJ/26u/ow54B84cGAxCcgc8En5CQwMtOmzAVizZs0f3r1794B8KDiS0R/gQ2PM2toaIYRQWFiYrSGNNUPhl5aW/iYQCPpWeiQSCRMZGemUk5OzBYqdOfryPYWfmpr6HUIICYVChBBC06ZNs4Vdsp7WI3iP9evXB/Sp99f1vL6+vsKNGzdOhRTXrQW9tcg6fPjwUhJ+aGgoZy740HpQqVTtXl5eVn3u/cEJkQ/B5/PRjBkzhumevbFkYQb4R48e/RsJPyQkhGtsbHxFSkdPAgbw8uXLP/e71oNurwdWmbGxsT5yuTxZdyFmLokC6Tt27NgyEv7UqVMlHz9+fGEu+ORAL1u2zKPfbrxAVug6g0mTJlnv3r17HnnUu6dZAfDT0tKWk/CDg4MlDQ0NNeaED5OlqanpLXkcfUBsLZJOgeM4ZvHixW5nzpz5sbW1tYF0F8aslAF+enr6ChL+lClTbMwNn/T+J06cWDUgN9112xVw2iA+Pt7/3r17p3WzoruCCWAzMjK+J+EHBgbaQLPP3LUGniciIkI6oPd99RVuhmHQnDlz7FNTU78jd8P0LeygtQGyA6eUAwICxFD0zQ0f/t7r169L4crpoDh0pa9wOzo6skuXLh1bWFj4qy4EGIz6+vonDg4O2hH09/cXw8BZ0mUlJiZGDujZb8zGDczqHTt2zIbTCeRglJeXZ3Mcx0ycOFEI8C3V9IPrScHBwZJBc+jKmC6rWCxGc+fOdcjOzk6A6z9wNbS744LmlJ+SkpKMQSM9PZEoT09PwenTp+P0WURLrrDphQvilLKLiwvv/fv3jzo6OpotudcArYfW1tYGT09PwYDw/pYOcD0bNmwI7mlb2VDrKZPJdlL4OtnAcRzz8OHDS3AtyJLys2rVKl9951WHbIALiYiIkFqqAENdqa+vfwKffkIvXOsZhNzc3J8sMQgw+0+dOvXDoLeepjokhmGQh4eHoLW1tcHcew4woAsWLHCh8tNFAJStW7f+0ZxZoHvhgkY3BZllWTRixAimtrb2nrkKMshPSkpK1JD1/sZmQUxMzDhzZQH4fz8/PxG1nwYWZJZlkVwuTzbXqYeKiorfqfMxoiBDVxQ6pqYWZJCfLVu2hFH5McGW7t+/f1FPs6Ctra3Rzc2NT+XHhIJsZ2fHNDQ01JiSBXBQoLi4eD+F34MsWLt2rZ8pfSLysx6o9+9BFggEAlRWVpZlzA4ZZMunT59qB/VnPfRWFsycOXMEbGMOiVMP/XFtcOrUqR8MlSLywoW+mz40TOgTeXt7WzU1Nb392ik88tSDSCRCVH7MKEXbt2+f9bUsgJ/t2bNnPvX+ZizIPB4PiUQipFQq5d31iSA7AgICxFT/LZAFkZGRTl0tzmBQFApFDpzGoPJjgUHoauMG5CchISGQyo8F+0STJk2y7upYfGdnZys99dALWZCcnPwXctbDYPTrz3oYTCtke3t7pra29h4cNQQ5iomJGUflp5cWZytWrPAis+DDhw9K+M8XtPj2khTdvHnzKNjP48ePr6Szv5cHICAgQAwFODw8XEq9fx8MQlZWVnxdXV21SCTqV95/0E8DAF1dXV3W0tJSkZ+f/4zH433xn/Bo0KBBgwYNGjRo0KBBgwYNGjSGSPwXlZABp1/li08AAAAASUVORK5CYII=",
	arrowup = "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",
	ghost = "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",
	camera = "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",
	knife = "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",
	side_home = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAABmJLR0QA/wD/AP+gvaeTAAAJPUlEQVR4nO2df6wcVRXHP8fCAwpVfqQEbKkpBcSqBLRq2wTbtICValDQAtVGbBREtNUE2wQNxT8IgpJoY6mYgEACDQitNdhXEyxUhUJtjJpUCqaxRX5ji1jTltfSr3/ceelj+3Z37u7szO7M+SQv7+3uveecOfPdmXvv3HsfOI7jOI7jOI7jOI7jOI7jOI7jOI6TPZJM0mhJVnQsTs5IOlbScklrJd0h6cQi4nhHEU4dAC4Dxid/jwHmFRGEC6AAJPUB59W8PU3SMXnH4gIoho8DtSe7D5iZdyCH5e2wW5B0JjAjebnOzLbk6P6Tdd6fDazOMY7qCSC5/C4FrgTs4Nv6ObDAzAY67H8cMLHOx+MkTTSzv3cyhqFU6hYg6Xjgt8BVHDz5JH9fBTwqaXSHw5hd47uWeleHjlAZAUiaADwOTG9QbCqwQdJ7OxRDHwdvO4Psq3mda2OwEgKQdC7wFHBmiuITgMeTOlnGMA5YAIyq+Wh5zes+YGEi2I5T+hEoSXOAu4EjI6sOAF81s3va8N0HnAtcCLx/mCLbzOxrkm6t8/kzwBpgvZntbTWORpRWAMnw6iLgJlo/TgG3ANeZ2YEI3+MIJ/08Du3uDeU2M/u1pBlJrPXYDTwKrDGzrWnjSEMpBSDpCOBOYG5GJu8D5pvZm038ngBcC5yTwuZfgOvNbEDSCOB7wJQU9TYDPzSzl1OUbUrpBJC09FcC0zI2vQH4jJm92sD3Ig5t5A1lAPg90G9mm4epfwahFzAdOKqBnY1mdn2aoJtRqkagpNOAJ8j+5EP4dm6Q9L4GZU5oYuPP1Dn5AGb2LNAPbGxip5mf1JTmCiBpOvAQcHxEtZuT34sj6uwELjGzx4aJYSpwHc0H2LYD95nZ+iF1JxMeCDVr/Qu41cweiYi5LqUQgKQrgNsJXag07CeM+i1P6n85qX94RP1vmtnPhollLPApmjcABVxrZpsljQeW0fiKvBtYBzxsZttSxtmUnhZA0tJfkvykZRdwqZn119iaCTwIHBthaynw7eF6CCm6gAB/MLMbJX0LmFWnTEe7gj0rgBZb+v8EZpvZ03Vsngb8BjgjwuZDwDwz29Mg1sFu4UzePhC0nzAE/VPe3ugb/Lb3Z93tq6UnBZB0t1YRvmFpeZLQin8lhe2VhEe2aXkKuCiF7ZMJoh2a9+3Ae2qKXtPpEz9Iz/UCJJ1O6JLFnPwHgRnNThCAme0ALgDujbD/MUIPod5TvkHbLxF6AkOpPflb8jr50GMCSO7TG4HTI6otJdzz616ia0kGfOYB3yc01tIwHnhS0oVNyq1t8nl/k88zpWcEIGk+ITlpG2kDwBVmtjBmGHcQM5OZ3QBcDqRtfI0CVkv6eoMyTwA76ny2hzBQlBtdL4Bk6vQNwB2k76a9Dswys7vb9W9m9xO6dK+lrHIYsEzSTyQdkl8zewuo14f/XcyVqvRIOlLSCsWxNZnulXUsEyRtiYxlpaSRw9g6WVK/wpTwoT+5PAIeStdeASSdRLgcXhZRbQMwpRPz+5KG2VRgfbOyQ/gsYW7B2BpbwzUGn8mz8dfVSPqApG2R37b7JTV6gJJVbEdIuicytuclnVNj5+whV4F+hWFkR9L5kv4TkdwDkn6gHJdXKbRLFie+07JL0uwaOxMlfUnS2XnF3tVI+oqkgYik7pVUyIqaJN45knZHxLtf0jeKirdrUdLSj0ikJO2Q1InHvrGxT5H0SmTsw/YQKomkoyWtikzgP9ShmbutIOlUSU9HHsMaSbUTRKuFQnfoT5GJ+6M6P3c/GknHSVoXeSx/lXRK0bEXgqQPStoembAVkmJn9+aGpD5Jd0Ue0wuSPlR07Lki6QJJb0Qk6YBCG6Ennl5KWijprYjj2yXp00XHnQuSrpS0LyI5eyV9oei4Y5H0OcX3EBYUHXfHkDRCob8ew7+V8QqdPJE0WdLLkcd8u6RyLdqVdIyk1ZGJeFZhmnRPI2m8pM2Rx75W0juLjj0TJL1b0qbIBDwiKWZuXlcjaZRCty+GvylMJetdJJ0l6bnIA39TBW2Y1EkUdgPbG5mLFyVNKjr2lpA0S3Et/aFktaSra5A0t8Vc/E/SRZ2KqyPDkZIWAg8Drd7HxmQYTrfQ6jEdDaxSmBSTOZkKQKGlvwz4MTCiDVNlHCdvJx8GLJG0TGEhaWZk3d1YCjSaD+e0x2Bur8nKYGbfNIVFk1dnZc+py9VqvEA1iiwvtdNJv9Ak7QTLKpE2J0bjfY6iyPteewD4DvBczn57ge2E3ERPYW+HLAXwGI0XUewmLKv+UYY+S0WSm0sIuaqHCLnOhMwEkCy4rN3xapCXgGlm9qus/JWVJEfTCDkbjuX1Fre2Qta3gAWEvW52Jq/3E9blTTKzTRn7Ki1JriYRcrc/eXsnIbeZPjHMtBuYrHq5UdJNwCnAa2bW6HLm1MHMXgQ+r7CwZDTwr1aWuDWjI48dk0C3d8J21Ui+QB3LZRlH3JwIembigcJmihcD70pRfB9hGfmd7e7+rbDVy3zgo6RbnPoGsNLM1rXjNy96QgDJyb8lstpZhHbId9t0vwT4RGSdyZIW9YIIeuUWcHGL9c5XG3Pvk7rnt1i91ZhzpVcE4HSInrgFEDZtmpyi3HGEjSIH9wv8L+GfQLTjewwH5zUMEPrjr6eot7Idp3nREwIws3UK+/A2agROBU6teW8kcFKGoYwkbFGzlbAXwXB4I7ATJAkdNqmSLgW+mGM4EwhbyD+Qo8+OUJY2wOUV8Zk5ZRFAEXMISzFvsSwCKGLNYE+sU2xGWQTgtIgLoOL0TC+gTfqJ294Nwry7elu4l4aqCGC9md3cvNhBFPYiKL0A/BZQcVwAFccFUHFcABXHBVBxXAAVxwVQcVwAFccFUHFcABXHBVBxXAAVxwVQcVwAFccFUHFcABXHBVBxXAAVxwVQcbp1TuC0yAWdzdb/xdqDsFNXQ5+SFmdorxAKWdwgaRPw4SJ8dzGbzOwjeTv1W0DFcQFUnKIE0NaODSWlkJwUJYAXCvLbzRSSk6IEsKIgv91MITkpSgAPAHcV5Lsb+QXwyyIcF7rGXdIcYC4wNiOTg5tEHQ7sAV5NfrfDUcCJye99pN8kKg3PA/eaWSEn33Ecx3Ecx3Ecx3Ecx3Ecx3Ecx3Ecx3Ecx3Ecx3EcxykJ/wfd5hZZgrZZIAAAAABJRU5ErkJggg==",
	side_performance = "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",
	side_visual = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAABmJLR0QA/wD/AP+gvaeTAAANkElEQVR4nO2deZBdRRWHfx1CCCQgiRC2oOwiEhYBQygQwo7KohFZygryh4DIEoiKLAGhWASUTSI7aDRsJWgEUZRNrBDCIluUACFhCRkIELJAEpLMfP5x7sgwzNzb3fe+9+aF/qpeTTLzus/pvn17OX36tJRIJBKJRCKRSCQSiUQikUgkEolEIpFIJBKJRCKRSCQSiUQikUgkEolEIpFIJJoP12gF6gGwuqR1JQ2StI6kVWVlXz37ylxJSFogaZaktyXNcs7Nrb+29WW5agDACpK2lDRM0naSNs8+a0Rm+Y6kqdnnSUmTJE1xzrWW17Zn0PQNANhM0j7ZZ1dJ/Wss8n1JD0m6V9LfnHPTaiyvpjRlAwA2lnSopEMkDWmwOs9Iuk3Src65GQ3WZfkFcMDewF+AVnoercBdwJ5AU75YPRJgJWAk8Fwjn24gLwAnAv0aXX9NC/bgfwS829BHWY53gJOBlRpdn00D1tUfDExr6KOrllexXqzHDQ09SiFgF0m/kPSVGopZJGl+9u/F2c++2c/VJK1cQ9mPShrtnHukhjKC6BENABsrL5Z0jKrRqU3S87IKb5G0kqSBWd7LCtL2zn7OkbREZjgaKrMn9KpANySNlXSKc25hBfmVouENIHvrb5K0ccmsXpN0j6S/S3pA9laPkLR1yXyfkXSHpA8lDZfZG74maf2S+U6T9D3n3MSS+ZSiYQ0A6CvpPEmjFP9mzZM0TtKtkiY558jyXlnSObIuvQrmSzrTObcoy99J2klmixhZQk6bpEskjXHOLS76ci1oSAMABsveqtix/mVJ10m6pit7PTBE0nHxGnbJlc6557qQ1V/S4ZJOlLRFZN5PSfqWc+6VePXiqHsDAHaTdLukNSOST5R0vswE25YjYy1JZ+vj5Vsk6VnZ3GCWbC7QRzYmL5W0gqT1JH1R0lb6+GQQSWc5597KkdlL0n6STpP1DqHMlnSwc+7hiLTR1LUBAEdJulLSioFJX5J0uqQ/tHfzHrJ2kXSgbHhpkdRPH20QbaCPJnvtLJM0Q9ILkp6QtFA2AWyTNME59y9fZYH9ZV37Jr5pOuhwhnPuwsB0PRugF3BVxPr5HeAEILTBCNgauByYHb16h7eAy7IhJVR+H2AUcYassViP0vxkFXFrRCXcDawbIW9HbL+gLUJmd7Rhdv6hEfoMAu6MkHknNlFuXoB+wF8DCz4XGypCZQ3E3vhabhS1AeOAQRH6HUx4b3A/sGqorLoDbAccCxwA9Ml+txowKbDA9xH31u8OtATKKsNsYN8IPQcDDwTKmgSslqXvAxwI/BDYLlR+TcAe/njg5uxzHrAe8FBgQa8hbqwfQ2O2h1uB0yP0XQH4eaCsR4D1sbq9ucOndCOoYqKxgz6+mthE0mSZd44PiyUd4Zw72jm31FcoNrEcKzP4NGLC1EvSucCvCJiwOedanXM/lXSYbKXhwzBJj+iTq4odfOV2RxUV19Ipv11k62nftMOcc+Mi5F4i6diIdFVznGxpG4Rz7lZJO0t60zPJ4Oz7HZ/ZrFC5n9CjbAZYt32SpG1kLdJ37TtD0t4xPnXAGNmbH5RM0uOyfYKnJb0i8waWzDt4Q1kZdpe0vcLr5nTn3PmBaQRsKPMv3NQzyXRZD/u0pEtDes2akXXHtwWMaVOImOxlsvYhbMyfh425GwbI2ChLMy9ATiuwZ2SZ1gaeCpB1B+YB3TMADsV/3f0Y5qcfI2dNzDjjQxtwHfDZEuVaA7ghoGxvAlEu6MDqwOMBZTs4tlyVAmwFfOCp+DtA9PYscJOnnPeAAyos40GYfcKH60rI2RJ/y+VC4MtVlTFW4QH4u27Nw6xbweNkJmtH/N7EFiJMtx7yt8bP1tAKRM3OgfOx7t23sc2gRA8nlVgFYEuf8fJz5Fgom3wtlm2wxHCGiidmcyXt09W2bVmcc89I2lfmg5BHL0ljIsWsI3M8eVB+S8QNJN1ECV/DMsvA0bLtzyIWS/qnbDtWspl4EMBWMi+c3K9JGumcezY0f1+yRnBkJiuPb0T2Qu11s0h2+sinEewv80WIIqrlYGPPJNl+eh7LJH1d0rsyv7qZsr38JYHyLpd0QsHXrnfOfd8jr94yI9VusrW1JL0uq/CHnXNFPoMCbpQ1hDwuc86dVJRXp3z7yHqZwbKl3pqS7tInt64786GkHZ1zT4fIiwLoCzzvOUYdX4G83hRPjOYVjYWYu/mRwOs5+bwGHFHUpWKrkfkFOr2JNbay5R9VXM0A/Id6nD/A7NE+jK9I3k4esi4oyKMvcIun3mB7G7lbscCFHvkEbx93I+u3nnqHGseCFdkaWOKhyLPAKhXJPKNAVhuwUU56hz3QUG4npycANqZ4VXJqRXXQDzOeFbGEGqyA2pXohe1KFbGoSiUwR4w8JhekP9JD5+4YWZD3EwXpJ1RYD1/C1v5FPEYtrISYa5YPlW7QAC8WyOu2+wdWJH/ML+JVcsZxioeBqRXXxXGeepeee3UWPBCY4yH4Xio8/4btnS8tkHlITvo9PSssj+E5+R9WkHYJFfr2YcPZPzx0fhcY6JOnr3I/kDSg4DsfSDrG12vXk/4qXgJNz/mbr09CHrtFypbM+7myiCVZ3R6tYvvAQNkzK8S3Aezh8Z0xNYiQ4eMPNz/nb4Nz/uZLXh5FVkHJrwzeOOemSzrT46s+z6xST5pGHTPLk1tFb5SXR08scxC+DeB+j++cQ85yLJL3Pb6Tdy7vjQp0yMvD50zgggp0+D9YfKSzPb7q88y8G8BVsuPSefSTdDXVBkFYoOLj3HmN7sEKdHgg529FG2FL5deIvcjq9hpJRTaWObJnVohXA3DOzZFfq9tLFfrpZfH4iuYV2+T87WGZnT+WV2XnEWNkS9L0vDOMERwvv7H9rOyZVQdhhqCtKpRbZAh6rCD9ER46d8d3C/J+siB9IwxBk6mVuxgwBD9T8BQqipCFnym4264YWzv/3kPnzvyuQK96moL7A//10PlDYMsqZOYpc65nBd5SkbxhHrJyT9Nim0EhjWAcBTtrwMUe+ZTeDMIasK/Drc8wXVqhvvi1RoBRFcjrTbEj6DwKnDGzihyJmXe74xUKuv0sr0HAggKdWqigKwZG+1Q01uvWJxwd5ry4yEOpZdhZ+bLyLvOQdYNnXr2B4cDZmJPpjcDPgN18HxjwGw99LilXagnYj2JTOMBioGhCWi34t8z5ZZXDPI+Lxts24KCqypejywiPMrdRckcUe8l8nUOLvKWqB+tSi2bo7bwO+B4X607e3R5y5lLC7dxDh23wOyxSavaPHQSd6Vm3f6JRASixwwwveSr6ArB2CVlD8XcLr7wRANtibl5FtFLi1C42v/CdY70IfKbKcsYoPAR431PhZyl3UucGTzlzgW9WWMYRFPsAtnNtCTmrA//2lPM+tV7y+QJ8B//jU48TfzRsDfzeQjJ9bgRiopG1yxuE34SvnVlENnDskE2Rh1E7rcCI2HLVBODUgIqaQuScANiLsMOh84GLyDEWdSFjkyxN0VKvI8uA3SPLFHo49McxcmoO8OuAQswAfI9Ed5ZzWoCcdtqwN+wizJNnKLB59tkx+91F+L+FnflJZFk2xH8eBXB9jJy6gPng+czW22kh8oAjcGmAnFozNrIM2+M/pAH8mQrOGtQULJDRPQGFWgQUnbLpSk4vLDxLo7mCCL8/4HD8T1WD+QI2R9g4YBXqFyTqNBoTJGoZcEqEvr0JDxI1EYtJ3DxgYeJ8to878gAWSDpU1nBsBl4v3gL2jtDzc4S/GI/QDLECuwI70RIyHEB8oMgB1C9QZPDSEgsU6eNa35H7aNaH3w42Jwg5l9fOPUQsFYEdsMlS1aFiJxBh4QPWwsy1oYwnYkjskRA/YZsDnEQWfTRQ5hBspRAyy+5MC3AJERY37Naz0Vi4mlAuZ3kJFt0R4CjMayWU6Fu3sNNFQzFD1QRsT6Irr6YlwFTsbT01SxO1nw/sT9ytZ0uJmFg2FcAuxL+VE7PKLf12YHb3wdmn9IYK1ssdQPjEt50WYOeyejQFWCzhRyMrCuBl4BSg6LhaPcqyKtaz+QbN6Iongc81uix1BXMtuwhbT8cyH7uI4qvUcczE3vZdgasJ2y/ozDLMJvDpvVkUiwBSdATch5nAtdjWbeU9A3ZC+tvA9VRjc5gKDKtaz1Aafm+gZJZDSRfIDj5UoROyu38mS5oiuyhqmqSZzrkPCnTpLwt2vansAqkhstvNNqtItzZJV0g6rf0aukbSIxpAO9kb8UtZePRasVB2Q1ebpPey3w2QnZIapOJjV2WYKLs6NjeqyacebKYfskXa0+mxl0f3WDAL4snA2w19dOV4GwvzFmzISmRgFrWRwDMNfZRhTAVOpKJIaYkMYA/MmteI7d8iWoE/khNTqCfSlGMS8HnZxc2HSNq2weo8Kek2Sbc5515rsC7BNGUD6AgWlWRf2bXuw1VxTJ4uWCALGnGvLO5x1XGR6krTN4COYJs3W8gCU28v6QvZ/4Mvesx4S2ZDeEEWyXuypOezwBXLBctVA+gO7OLFdWUNYZAsjJpkl0VJH10eNUdmI5gt6Q3nXKXxfRKJRCKRSCQSiUQikUgkEolEIpFIJBKJRCKRSCQSiUQikUgkEolEIpFIJBKJRKIa/gcwDwvHA5bksQAAAABJRU5ErkJggg==",
	side_audio = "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",
	side_server = "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAABmJLR0QA/wD/AP+gvaeTAAAEyUlEQVR4nO3cTWgdVRjG8f9bq2lo8BM/EamxLWqFgGh1owtBEIofSFdSUEGKKzcqIgjiSrFWXAnuCm66aMxCbCkIBld20YVYbEAt6cLW+oVfaJqUPC7mRlrFO8mcmXuSe57fdm7e85Jz7twzc+c+YGZmZmZmZmZmZmZmZmZmQyi6HkDSGHBN1+MMIQGnI2Kuy0FaXwCSNgK7gEeB+4CxtscozBngU+B94FBEnGuzeKsLQNJu4DXgujbr2j8+B56NiM/aKtjKApA0ArwHPNlGPetLwIsRsbeNYskLQNI6YAp4JL0dW4GXIuLN1CLrWmjkVTz5Obwu6aHUIklnAEmbgBlgJLURa+QUsCUi/mxaIPUM8Aqe/JxuAJ5LKdD4DCDpYqpLlCtSGrBkJyLilqZ/vD5h4O3UT/4M8AJwPGGcUgXwAPA2/e+ljEu6IyKODaatHklPqL/53h7BEkh6uOb/LEk7m9ZP2QPU3ew5HhGzCfUNiIgPga9qXnZj0/opC+CSmuPzCbXtQr/VHG+8EU/ZA7RG0jhwK/Ad8EVELGRuqRht3AhqTNLVkiaBb4CPgKPAMUn35+yrJLnPAPupdrrn2woclLQtIk4ut5CkzcBO4LIW++vCr8CBiPg6dyOQcQFIup3/Tv6SjcBTVN8sLqfWVcAeYLSV5rp3j6RnIuKn3I3k/AjYXHN8ywpqTbB2Jh+qXidyNwF5F8DPNcdX8u44ldJIJqui55wL4AjwbZ/jU8stFBEzwD7gbGJPg3AW2NfrObtse4CIWJC0C5gErjzv0CLwRkRMr7DefkkHgA3tddmJubYf60qR9SogIqYlbQWeBm6jug/wQUQcbVjvHPBHiy0OvdyXgfR2wm/l7qNUKXuAxQ5r24Xq/pd1c9G4cD/f1xzfJummhPoGSBoFbq552Y9N66csgLq7dCPApKTrE8YoWm/y3wUur3lpv6upvlKeCNpA9UTQpTUv/YvqgRA1Hatgm6m/tT0PXBsRvzQZoPEmMCLmJE1R/1uAUeDOpuNYremmkw/pTwWPU727654NsO48GBEfN/3jpJ16RJygembN8jiYMvnQzi+D1gOH+f9v9qwbs8D2iPghpUjytXrv7ttjQNJKtBU5CexInXxo6WZNRPwO7AD2AqvmPveQOgTcHRFftlGsi3yAe4F3gLuAi9quX6hFqp+GvxwRh9ss7HyAtcX5AOZ8AKs4H6Bwzgcw5wOUzvkA5nyAYeV8AHM+QPGcD2DgfADrivMBCpf7DOB8gMycD5CH8wFwPoDzAWqOOx9gAJwPMHjOBwDnA+RuYonzAQqX+zLQ+QCZOR9gbXA+QKmcD1Aw5wOY8wGslvMBCud8gII5H6BgszgfoFjOByiY8wEK5HwAA5wPYDgfwHqcD1A45wOY8wFK53wAcz7AsHI+gDkfoHjOBzBwPoB1xfkAhct9BnA+QGbOB8jD+QA4H8D5ADXHnQ8wAM4HGDznA4DzAXI3scT5AIXLfRnofIDMnA+wNjgfoFTOByiY8wHM+QBWy/kAhXM+QMGcD1CwWZwPUCznAxRs1ecDTADPA49TPdhh6RaAT4A9qZ/5/9b6AlgiaYzq8m8T1SPknY01xM4Ap4EjKZd6ZmZmZmZmZmZmZmZmZlaivwHRkjhZQi5U/wAAAABJRU5ErkJggg==",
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
		local assetVersion = name == "mascot" and "v3" or "v2"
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
local function make(class, props, children)
	if class == "CanvasGroup" and Env.lite then
		class = "Frame"
		if props then
			props.GroupTransparency = nil
			props.ClipsDescendants = true
		end
	end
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
		Size = UDim2.fromOffset(46, 28),
		BackgroundColor3 = initial and accent or C.Off,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner("full") })
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, initial and 32 or 14, 0.5, 0),
		Size = UDim2.fromOffset(22, 22),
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
		tween(knob, 0.1, { Size = UDim2.fromOffset(28, 22) }, EASE.Quad)
		tween(knob, 0.38, { Position = UDim2.new(0, v and 32 or 14, 0.5, 0) }, EASE.Back)
		task.delay(0.1, function()
			tween(knob, 0.25, { Size = UDim2.fromOffset(22, 22) }, EASE.Back)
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
		Size = UDim2.fromOffset(cfg.width or 140, 34),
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
			Size = UDim2.new(0, 36, 1, 0),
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
		Size = UDim2.new(1, 0, 0, 32),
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
	local h = cfg.tall and 108 or (hasStatus and 78 or 64)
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
	local y0 = hasStatus and 14 or 13
	local title = text({
		Text = cfg.title,
		Font = F.Bold,
		TextSize = 15,
		Position = UDim2.fromOffset(20, y0),
		Size = UDim2.new(1, -(20 + right), 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local tallExtra = cfg.tall and 16 or 0
	local desc = text({
		Text = cfg.desc or "",
		TextSize = 12,
		TextColor3 = C.Dim,
		Position = UDim2.fromOffset(20, y0 + 20),
		Size = UDim2.new(1, -(20 + (cfg.tall and 176 or right)), 0, cfg.tall and 32 or 16),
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
G.WIN_W, G.WIN_H = 1000, 640
G.SIDE_W, G.HEAD_H = 190, 100
G.TAB_H, G.TAB_GAP = 48, 5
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
	home = "home", optimize = "activity", network = "wifi", visual = "eye", audio = "speaker", server = "server",
	protect = "shield", settings = "gear", custom = "globe", presets = "layers", tweaks = "sliders", farm = "moon", hud = "layout",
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
	local tile = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = C.Surface2,
		BorderSizePixel = 0,
		Parent = b,
	}, { corner(12), stroke(C.Stroke, 1, 0.2) })
	local tileScale = make("UIScale", { Parent = tile })
	local img = Ext.icon(tile, SIDE_PIC[grp.id], 21, grp.accent)
	local fg, holes = {}, {}
	if not img then
		local _
		_, fg, holes = Ext.drawIcon(tile, SIDE_GLYPH[grp.id] or grp.icon, 22)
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
		Position = UDim2.fromOffset(58, 0),
		Size = UDim2.new(1, -58, 1, 0),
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
		Size = UDim2.fromOffset(n * itemW, 40),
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
			Position = UDim2.new(0, 16, 0.5, 0),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Parent = b,
		})
		local ifg, iholes = {}, {}
		local iimg = Ext.icon(iconHolder, it.pic, 18, C.Dim)
		if not iimg then
			local _
			_, ifg, iholes = Ext.drawIcon(iconHolder, it.glyph, 18)
		end
		local label = text({
			Text = it.name,
			Font = F.Bold,
			TextSize = 13,
			TextColor3 = C.Dim,
			Position = UDim2.fromOffset(40, 0),
			Size = UDim2.new(1, -46, 1, 0),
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
	local holder = make("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Parent = parent })
	text({ Text = cfg.label, Font = F.Bold, TextSize = 12, TextColor3 = C.Sub, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, -84, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder })
	local box = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(72, 24),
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
			Position = UDim2.new(anchorX, 0, 0, 30),
			Size = UDim2.fromOffset(30, 30),
			Parent = holder,
		}, { corner(10) })
	end
	local minus, plus = stepButton("-", 0), stepButton("+", 1)
	local hit = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(38, 30), Size = UDim2.new(1, -76, 0, 30), Parent = holder })
	local rail = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(1, -20, 0, 8), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = hit }, { corner("full") })
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Dim, BorderSizePixel = 0, Parent = rail }, { corner("full") })
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2, Parent = rail }, { corner("full") })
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
	local HEAD = 78
	local card, st = Ext.card(parent, order, cfg.slider and 164 or HEAD)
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
	local tx = hasIcon and 66 or 18
	if hasIcon then
		local tile = make("Frame", { Position = UDim2.fromOffset(16, 20), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.Surface2, BorderSizePixel = 0, Parent = card }, { corner(11) })
		Ext.icon(tile, cfg.icon, 22, accent)
	end
	text({ Text = cfg.title, Font = F.Bold, TextSize = 15, Position = UDim2.fromOffset(tx, 14), Size = UDim2.new(1, -(tx + 80), 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	text({ Text = cfg.desc or "", TextSize = 12, TextColor3 = C.Dim, Position = UDim2.fromOffset(tx, 34), Size = UDim2.new(1, -(tx + 80), 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	local dot = make("Frame", { Position = UDim2.fromOffset(tx, 59), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.Dim, BorderSizePixel = 0, Parent = card }, { corner("full") })
	local sl = text({ Text = "Desligado", Font = F.Bold, TextSize = 11, TextColor3 = C.Dim, Position = UDim2.fromOffset(tx + 12, 54), Size = UDim2.new(1, -(tx + 92), 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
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
		api.slider.frame.Size = UDim2.new(1, -32, 0, 60)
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
	local premiumText = text({ Text = premium and "Roblox Premium" or "Conta Roblox", Font = F.Semi, TextSize = 11, TextColor3 = premium and C.Gold or C.Sub, Position = UDim2.fromOffset(70, 73), Size = UDim2.new(1, -82, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local accountAgeText = text({ Text = "Conta com " .. fmtNum(LocalPlayer.AccountAge) .. " dias", Font = F.Semi, TextSize = 11, TextColor3 = C.Sub, Position = UDim2.fromOffset(70, 89), Size = UDim2.new(1, -82, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd, Parent = profile })
	local manageProfile = Button(profile, { text = "Gerenciar perfis", style = "tinted", accent = A, size = UDim2.new(1, -26, 0, 27), position = UDim2.fromOffset(13, 111), textSize = 11, radius = 9 })
	manageProfile.Activated:Connect(function() selectTab(G.TI.profiles, false) end)
	task.spawn(function()
		local ok, image = pcall(function() return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and image and avatar.Parent then avatar.Image = image end
	end)

	local system = card(right, 2, 176)
	smallLabel(system, "STATUS DO SISTEMA", 14, 13, 170, C.Peach)
	local presetStatus, presetDot = statusLine(system, 40, "Preset", State.preset and State.preset.name or "Manual", C.Good)
	local optionStatus, optionDot = statusLine(system, 68, "Otimizações", tostring(countActive(OPTIONS)), C.Good)
	local protectStatus, protectDot = statusLine(system, 96, "Proteção", tostring(countActive(G.PROTECT_LIST)), C.Good)
	local hudStatus, hudDot = statusLine(system, 124, "HUD", Hud.Visible and "Ativo" or "Desligado", Hud.Visible and C.Good or C.Dim)
	local networkStatus, networkDot = statusLine(system, 152, "Rede", tostring(countActive(G.NETWORK_OPTIONS)), C.Good)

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

