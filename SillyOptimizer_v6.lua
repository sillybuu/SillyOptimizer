--- SillyOptimizer_v6 (3).lua	2026-12-11
+++ SillyOptimizer_v6 (3).lua	2026-12-11
@@ -1721,7 +1721,8 @@
 	-- A pausa acontece antes da próxima criação, apenas durante a montagem.
 	if G.Boot.active and coroutine.running() == G.Boot.thread then
 		G.Boot.created = (G.Boot.created or 0) + 1
-		if G.Boot.created % 16 == 0 then Ext.bootSlice() end
+		-- Check the existing cooperative budget more often while creating GUI objects.
+		if G.Boot.created % 8 == 0 then Ext.bootSlice() end
 	end
 	if class == "CanvasGroup" and Env.lite then
 		class = "Frame"
@@ -21629,12 +21630,12 @@
 		if intro and intro.connection then intro.connection:Disconnect() end
 		if intro then
 			for _, e in ipairs(intro.props) do
-				if e.obj.Parent and e.obj[e.prop] == e.last then e.obj[e.prop] = e.target end
+				if e.obj.Parent and e.last ~= e.target and e.obj[e.prop] == e.last then e.obj[e.prop] = e.target end
 			end
 			for _, e in ipairs(intro.labels) do
 				if e.obj.Parent then
-					if e.obj.MaxVisibleGraphemes == e.lastMax then e.obj.MaxVisibleGraphemes = e.max end
-					if e.obj.TextColor3 == e.lastColor then e.obj.TextColor3 = e.color end
+					if e.lastMax ~= e.max and e.obj.MaxVisibleGraphemes == e.lastMax then e.obj.MaxVisibleGraphemes = e.max end
+					if e.lastColor ~= e.color and e.obj.TextColor3 == e.lastColor then e.obj.TextColor3 = e.color end
 				end
 			end
 			if intro.shield and intro.shield.Parent then intro.shield:Destroy() end
@@ -21647,6 +21648,11 @@
 			for _, shadow in ipairs(G.Shadows) do
 				shadow.frame.BackgroundTransparency = G.isOpen and shadow.shown or 1
 			end
+		end
+		if intro and intro.first and intro.metrics then
+			local m = intro.metrics
+			print(string.format("[UI startup] collect=%.2f ms | fade passes=%d | fade total=%.2f ms | fade max=%.2f ms | props=%d | labels=%d",
+				m.collect*1000,m.passes,m.total*1000,m.peak*1000,#intro.props,#intro.labels))
 		end
 		if G.syncMonitor and not Destroyed then G.syncMonitor() end
 		G.markInteractive()
@@ -21736,7 +21742,11 @@
 			end
 			visit(Window,0,0,top,top+height)
 		end
+		local collectStart = os.clock()
 		collect()
+		if first then
+			intro.metrics = {collect=os.clock()-collectStart, passes=0, total=0, peak=0}
+		end
 		revealEnd = math.max(0.24,revealEnd)
 		local function fadeStep(elapsed)
 			for _, e in ipairs(intro.props) do
@@ -21800,7 +21810,8 @@
 					{make("UIGradient",{Rotation=55,Color=ColorSequence.new(C.Pink,C.Peach)})})
 			end
 		end
-		local function paint()
+		local lastFadeElapsed, lastFadeAt = nil, nil
+		local function paint(forceFade)
 			local p = intro.progress
 			local reveal = p
 			if first then
@@ -21819,12 +21830,31 @@
 				end
 				reveal = math.clamp((startupElapsed-0.12)/0.96,0,1)
 			end
-			fadeStep(reveal*revealEnd)
+			-- Keep window geometry at render cadence; sample the expensive per-widget
+			-- reveal at ~30 Hz only for the first opening. Always paint the final state.
+			local fadeElapsed = reveal*revealEnd
+			local due = not first or forceFade or p >= 1 or lastFadeAt == nil
+				or startupElapsed-lastFadeAt >= (1/30-0.0001)
+			if due and (fadeElapsed ~= lastFadeElapsed or forceFade) then
+				local started = first and os.clock()
+				fadeStep(fadeElapsed)
+				lastFadeElapsed, lastFadeAt = fadeElapsed, startupElapsed
+				if first then
+					local spent = os.clock()-started
+					local m = intro.metrics
+					m.passes += 1
+					m.total += spent
+					m.peak = math.max(m.peak, spent)
+				end
+			end
 			for _, shadow in ipairs(G.Shadows) do
-				shadow.frame.BackgroundTransparency = 1-(1-shadow.shown)*smooth(reveal)
-			end
-		end
-		paint()
+				local target = 1-(1-shadow.shown)*smooth(reveal)
+				if math.abs(shadow.frame.BackgroundTransparency-target)>0.0001 then
+					shadow.frame.BackgroundTransparency = target
+				end
+			end
+		end
+		paint(true)
 		releaseSplash()
 		intro.connection=RunService.RenderStepped:Connect(function(dt)
 			local ok,err=pcall(function()
