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
	sidebarCollapsed = false,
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
	["Cabeçalhos: ícones da navegação reaproveitados e cinco subabas Universal com altura compacta fixa no PC e celular."] = "Headers: reused navigation icons and five Universal sub-tabs with fixed compact headers on desktop and mobile.",
	["Skin Changer: miniatura oficial do Headless Horseman; preview com rotação, zoom e poses ao vivo no Skin Cloner."] = "Skin Changer: official Headless Horseman thumbnail; preview rotation, zoom and live poses in Skin Cloner.",
	["Skin Changer e Skin Cloner: novo palco 3D, cartões e ícones aprovados."] = "Skin Changer and Skin Cloner: new 3D stage, cards and approved icons.",
	["Personalize a aparência do seu avatar."] = "Customize your avatar appearance.",
	["Mais opções de personalização em breve."] = "More customization options coming soon.",
	["Próximas opções"] = "Coming next",
	["Funções detectadas neste ambiente. O suporte pode variar por ajuste."] = "Functions detected in this environment. Support can vary by setting.",
	["Leve no celular e no PC"] = "Lightweight on mobile and PC",
	["Veja o que mudou na versão atual"] = "See what changed in this version",
	["Abrir em Visual"] = "Open Visual settings",
	["Segure o botão flutuante sem mover para ocultar a interface."] = "Hold the floating button without moving it to hide the interface.",
	["Captura limpa"] = "Clean screenshot",
	["Capturas de tela"] = "Screenshots",
	["O botão no tamanho e na opacidade escolhidos."] = "The button at your selected size and opacity.",
	["Pré-visualização"] = "Preview",
	["Incluir configurações de"] = "Include settings from",
	["Nome do perfil"] = "Profile name",
	["Perfis salvos"] = "Saved profiles",
	["Manutenção"] = "Maintenance",
	["Versão atual"] = "Current version",
	["Função gethui detectada no ambiente"] = "Availability of the gethui function",
	["Copie os recursos detectados e as falhas registradas."] = "Copy detected capabilities and logged errors.",
	["Relatório técnico"] = "Technical report",
	["Recursos detectados"] = "Detected capabilities",
	["Sistema"] = "System",
	["Compatibilidade"] = "Compatibility",
	["Controles"] = "Controls",
	["Inicialização"] = "Startup",
	["Nova sub-aba Movement em EXPLOITS › Universal: WalkSpeed, Fly, Infinite Jump e NoClip"] = "New Movement sub-tab in EXPLOITS › Universal: WalkSpeed, Fly, Infinite Jump and NoClip",
