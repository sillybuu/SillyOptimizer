local LocalizationService = game:GetService("LocalizationService")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local Destroyed = false
local Connections = {}
local function track(conn)
	if Destroyed then conn:Disconnect() else Connections[conn] = true end
	return conn
end

local function destroyAll(transfer)
	if session.closed then return end
	if Destroyed then
		if session.closer ~= coroutine.running() then session.finished.Event:Wait() end
		return
	end

	if not transfer and G.flushPreferences then pcall(G.flushPreferences) end
	Destroyed = true
	session.closer = coroutine.running()
	local function clean(fn, ...)
		if not fn then return end
		local ok, err = pcall(fn, ...)
		if not ok then warn("[Silly Hub / Destroy] " .. tostring(err)) end
	end
	if session.bootThread and session.bootThread ~= session.closer then
		clean(task.cancel, session.bootThread)
	end
	session.bootThread = nil
	for conn in pairs(Connections) do clean(conn.Disconnect, conn) end
	table.clear(Connections)
	clean(G.releaseSystems, clean)
	for thread in pairs(session.tasks) do
		if thread ~= session.closer and coroutine.status(thread) == "suspended" then
			clean(task.cancel, thread)
		end
	end
	table.clear(session.tasks)
	if session.tweens then
		for tw, connection in pairs(session.tweens) do
			clean(connection.Disconnect, connection)
			clean(tw.Cancel, tw)
			clean(tw.Destroy, tw)
		end
		table.clear(session.tweens)
	end
	if session.transients then
		for obj in pairs(session.transients) do clean(obj.Destroy, obj) end
		table.clear(session.transients)
	end
	clean(G.releaseAuxiliary, clean)

	clean(releaseRestartSkin, G.RestartEnvelope)
	if session.layer then clean(session.layer.Destroy, session.layer) end
	if session.owner then clean(session.owner.Destroy, session.owner) end

	if type(transfer)=="table" and transfer.skinOriginal and _G.__SillyOptimizerStart then
		clean(releaseRestartSkin, transfer)
		if transfer.transition then clean(transfer.transition.layer.Destroy, transfer.transition.layer) end
		transfer.transition = nil
	end
	if _G.__SillyOptimizer == session then _G.__SillyOptimizer = nil end
	session.closed = true
	session.finished:Fire()

	task.defer(session.finished.Destroy, session.finished)
	session.owner, session.layer, session.closer = nil, nil, nil
	session.Destroy = function() end
end

do
	local previous = _G.__SillyOptimizer
	_G.__SillyOptimizerStart = session
	if type(previous) == "table" and type(previous.Destroy) == "function" then previous.Destroy() end
	if _G.__SillyOptimizerStart ~= session then return end
	_G.__SillyOptimizerStart = nil
		session.tasks = setmetatable({}, {__mode = "k"})
	session.finished = Instance.new("BindableEvent")
	session.bootThread = coroutine.running()
	session.Destroy = destroyAll
	_G.__SillyOptimizer = session
	if G.RestartEnvelope and G.RestartEnvelope.transition then session.layer = G.RestartEnvelope.transition.layer end
end

local function owned(fn)
	return coroutine.create(function(...)
		local thread = coroutine.running()
		if Destroyed then session.tasks[thread] = nil; return end
		local ok,err=pcall(fn,...)
		session.tasks[thread] = nil
		if not ok then error(err,0) end
	end)
end
function G.spawn(fn, ...)
	if Destroyed then return end
	local thread = owned(fn)
	session.tasks[thread] = true
	return task.spawn(thread, ...)
end
function G.defer(fn, ...)
	if Destroyed then return end
	local thread = owned(fn)
	session.tasks[thread] = true
	return task.defer(thread, ...)
end
function G.delay(seconds, fn, ...)
	if Destroyed then return end
	local thread = owned(fn)
	session.tasks[thread] = true
	return task.delay(seconds, thread, ...)
end

function G.cancel(thread)
	if not thread or thread == coroutine.running() then return end
	local status = coroutine.status(thread)
	if status == "suspended" then task.cancel(thread)
	elseif status ~= "dead" then return end
	session.tasks[thread] = nil
end

if not game:IsLoaded() then game.Loaded:Wait() end
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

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
