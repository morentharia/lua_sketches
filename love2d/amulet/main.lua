local utf8 = require("utf8")

local seed = os.time()
local amulet = {}
local cipherCache = {}
local parchmentMesh = nil

local secretPhrase = "HELLSING • GOETIA • ARS NOTORIA • "
local typingMode = false
local lastSavedMsg = ""

local function hashCode(str)
	local h = 2166136261
	for i = 1, #str do
		h = (h * 16777619 + str:byte(i)) % 2147483647
	end
	return h
end

-- Генерация сложного асимметричного сигила (ветвистая структура с крючками, крестами и полумесяцами)
local function createComplexSigil(gSeed, complexity, scale)
	local rng = love.math.newRandomGenerator(gSeed)
	local strokes = {}
	local ornaments = {}

	local nodes = {}
	local curX, curY = rng:random(-1, 1) * 0.5, rng:random(-1, 1) * 0.5
	table.insert(nodes, { x = curX, y = curY })

	-- Основная ломаная линия + ответвления
	for i = 1, complexity do
		local parent = nodes[rng:random(1, #nodes)]
		local angle = (rng:random(0, 7) * math.pi / 4) + (rng:random() - 0.5) * 0.15
		local len = rng:random(45, 115) * 0.01 * scale
		local nx = parent.x + math.cos(angle) * len
		local ny = parent.y + math.sin(angle) * len

		table.insert(nodes, { x = nx, y = ny })
		table.insert(strokes, { x1 = parent.x, y1 = parent.y, x2 = nx, y2 = ny })

		-- Иногда добавляем поперечную перекладину (как на печатях демонов)
		if rng:random() < 0.45 then
			local mx = (parent.x + nx) * 0.5
			local my = (parent.y + ny) * 0.5
			local perp = angle + math.pi * 0.5
			local barLen = scale * 0.18
			table.insert(strokes, {
				x1 = mx - math.cos(perp) * barLen,
				y1 = my - math.sin(perp) * barLen,
				x2 = mx + math.cos(perp) * barLen,
				y2 = my + math.sin(perp) * barLen,
			})
		end
	end

	-- Украшения на узлах: кольца, точки, полумесяцы, кресты, трезубцы
	for idx, n in ipairs(nodes) do
		local roll = rng:random()
		if idx == 1 or roll < 0.22 then
			table.insert(ornaments, { type = "circle", x = n.x, y = n.y, r = scale * rng:random(12, 22) * 0.01 })
		elseif roll < 0.42 then
			table.insert(ornaments, { type = "dot", x = n.x, y = n.y, r = scale * 0.09 })
		elseif roll < 0.62 then
			table.insert(ornaments, { type = "cross", x = n.x, y = n.y, r = scale * 0.16 })
		elseif roll < 0.80 then
			table.insert(ornaments, {
				type = "arc",
				x = n.x,
				y = n.y,
				r = scale * 0.22,
				a = rng:random() * math.pi * 2,
			})
		end
	end

	return { strokes = strokes, ornaments = ornaments }
end

-- Малый глиф для шифра по кругу
local function getGlyphForChar(char)
	if char == " " then
		return nil
	end
	local key = seed .. "_" .. char
	if not cipherCache[key] then
		cipherCache[key] = createComplexSigil(hashCode(key), 4, 9.5)
	end
	return cipherCache[key]
end

local function drawSigil(sigil)
	if not sigil then
		return
	end
	for _, s in ipairs(sigil.strokes) do
		love.graphics.line(s.x1, s.y1, s.x2, s.y2)
	end
	for _, o in ipairs(sigil.ornaments) do
		if o.type == "circle" then
			love.graphics.circle("line", o.x, o.y, o.r)
		elseif o.type == "dot" then
			love.graphics.circle("fill", o.x, o.y, o.r)
		elseif o.type == "cross" then
			love.graphics.line(o.x - o.r, o.y, o.x + o.r, o.y)
			love.graphics.line(o.x, o.y - o.r, o.x, o.y + o.r)
		elseif o.type == "arc" then
			love.graphics.arc("line", "open", o.x, o.y, o.r, o.a, o.a + math.pi * 1.1)
		end
	end
end

-- Генерация "магического квадрата" с прочерченным маршрутом внутри
local function createMagicSquare(rng, x, y, size)
	local grid = rng:random(3, 4)
	local path = {}
	local used = {}
	local steps = rng:random(5, grid * grid - 1)

	for i = 1, steps do
		local gx, gy
		repeat
			gx = rng:random(0, grid - 1)
			gy = rng:random(0, grid - 1)
		until not used[gx .. "_" .. gy]
		used[gx .. "_" .. gy] = true

		local cell = size / grid
		local px = x - size * 0.5 + (gx + 0.5) * cell
		local py = y - size * 0.5 + (gy + 0.5) * cell
		table.insert(path, { x = px, y = py })
	end

	return { x = x, y = y, size = size, grid = grid, path = path }
end

local function generateAmulet()
	love.math.setRandomSeed(seed)
	cipherCache = {}

	local rng = love.math.newRandomGenerator(seed)

	amulet = {
		rings = {},
		eccentricCircles = {},
		polys = {},
		rays = {},
		subSigils = {},
		squares = {},
		mainSigil = createComplexSigil(seed * 97 + 13, rng:random(10, 16), 95),
		glyphRadius = 238,
		hasOuterText = rng:random() < 0.85,
		hasInnerText = rng:random() < 0.55,
		innerGlyphRadius = 152,
		crescentAngle = rng:random() * math.pi * 2,
		hasCrescent = rng:random() < 0.65,
	}

	-- 1. Основные внешние кольца (некоторые с засечками и пунктиром)
	local baseRadii = { 172, 218, 258, 272, 305 }
	for _, r in ipairs(baseRadii) do
		if rng:random() < 0.88 then
			table.insert(amulet.rings, {
				x = 0,
				y = 0,
				r = r,
				width = (r == 272 or r == 218) and 2.2 or 1.1,
				style = rng:random(1, 3), -- 1: сплошной, 2: пунктир, 3: с рисками
			})
		end
	end

	-- 2. АСИММЕТРИЧНЫЕ смещённые кольца и дуги (как в лунных/алхимических печатях)
	local eccCount = rng:random(2, 4)
	for i = 1, eccCount do
		local angle = rng:random() * math.pi * 2
		local dist = rng:random(18, 65)
		table.insert(amulet.eccentricCircles, {
			x = math.cos(angle) * dist,
			y = math.sin(angle) * dist,
			r = rng:random(45, 135),
			width = rng:random(10, 20) * 0.1,
			partial = rng:random() < 0.45,
			a1 = rng:random() * math.pi * 2,
			a2 = rng:random() * math.pi * 1.5,
		})
	end

	-- 3. Асимметричные лучи (не обязательно равномерно по кругу!)
	local rayCount = rng:random(5, 13)
	for i = 1, rayCount do
		local a = (rng:random() < 0.65) and ((i / rayCount) * math.pi * 2) or (rng:random() * math.pi * 2)
		table.insert(amulet.rays, {
			angle = a,
			rStart = rng:random(40, 110),
			rEnd = rng:random(180, 272),
			fork = rng:random(1, 4),
		})
	end

	-- 4. Кривые или сдвинутые звёзды / треугольники
	local polyCount = rng:random(1, 3)
	for i = 1, polyCount do
		local sides = rng:random(3, 7)
		local step = math.floor(sides / 2)
		if step < 2 then
			step = 1
		end
		local offA = rng:random() * math.pi * 2
		local offD = (rng:random() < 0.5) and 0 or rng:random(10, 35)
		table.insert(amulet.polys, {
			x = math.cos(offA) * offD,
			y = math.sin(offA) * offD,
			sides = sides,
			step = step,
			r = rng:random(110, 210),
			rot = rng:random() * math.pi * 2,
		})
	end

	-- 5. Малые спутниковые печати по краям и внутри (разного размера и в случайных зонах)
	local subCount = rng:random(3, 6)
	for i = 1, subCount do
		local a = rng:random() * math.pi * 2
		local dist = rng:random(85, 195)
		local sx = math.cos(a) * dist
		local sy = math.sin(a) * dist
		local sr = rng:random(18, 34)
		table.insert(amulet.subSigils, {
			x = sx,
			y = sy,
			r = sr,
			hasBorder = rng:random() < 0.75,
			sigil = createComplexSigil(seed * 13 + i * 41, rng:random(5, 8), sr * 0.65),
		})
	end

	-- 6. Один или два магических квадрата (камеи) внутри композиции
	if rng:random() < 0.75 then
		local a = rng:random() * math.pi * 2
		local dist = rng:random(55, 115)
		table.insert(amulet.squares, createMagicSquare(rng, math.cos(a) * dist, math.sin(a) * dist, rng:random(44, 68)))
	end
end

-- Текстура старого пергамента с виньеткой
local function buildParchmentTexture()
	local w, h = 860, 860
	local imgData = love.image.newImageData(w, h)
	imgData:mapPixel(function(x, y)
		local nx = (x / w) * 2 - 1
		local ny = (y / h) * 2 - 1
		local dist = math.sqrt(nx * nx + ny * ny)
		local n1 = love.math.noise(x * 0.015, y * 0.015)
		local n2 = love.math.noise(x * 0.08, y * 0.08) * 0.25
		local grain = (n1 + n2) * 0.08
		local vignette = math.max(0, 1 - dist * 0.65)

		local r = (0.11 + grain) * vignette
		local g = (0.09 + grain * 0.85) * vignette
		local b = (0.08 + grain * 0.7) * vignette
		return r, g, b, 1
	end)
	parchmentMesh = love.graphics.newImage(imgData)
end

local function exportSVG()
	local lines = {}
	local function add(s)
		table.insert(lines, s)
	end

	add('<svg xmlns="http://w3.org" viewBox="-340 -340 680 680" width="900" height="900">')
	add('<rect x="-340" y="-340" width="680" height="680" fill="#120f0d"/>')
	add('<g stroke="#e8d5b7" fill="none" stroke-linecap="round" stroke-linejoin="round">')

	for _, ring in ipairs(amulet.rings) do
		local dash = (ring.style == 2) and ' stroke-dasharray="6 7"' or ""
		add(
			string.format(
				'<circle cx="%.1f" cy="%.1f" r="%.1f" stroke-width="%.1f"%s/>',
				ring.x,
				ring.y,
				ring.r,
				ring.width,
				dash
			)
		)
	end

	for _, ec in ipairs(amulet.eccentricCircles) do
		if not ec.partial then
			add(string.format('<circle cx="%.1f" cy="%.1f" r="%.1f" stroke-width="%.1f"/>', ec.x, ec.y, ec.r, ec.width))
		end
	end

	local function dumpSigilSVG(sigil, ox, oy)
		add(string.format('<g transform="translate(%.2f, %.2f)">', ox, oy))
		for _, s in ipairs(sigil.strokes) do
			add(string.format("", s.x1, s.y1, s.x2, s.y2))
		end
		for _, o in ipairs(sigil.ornaments) do
			if o.type == "circle" then
				add(string.format("", o.x, o.y, o.r))
			elseif o.type == "dot" then
				add(string.format("", o.x, o.y, o.r))
			elseif o.type == "cross" then
				add(string.format("", o.x - o.r, o.y, o.x + o.r, o.y))
				add(string.format("", o.x, o.y - o.r, o.x, o.y + o.r))
			end
		end
		add("")
	end
	dumpSigilSVG(amulet.mainSigil, 0, 0)
	for _, sub in ipairs(amulet.subSigils) do
		if sub.hasBorder then
			add(string.format("", sub.x, sub.y, sub.r))
		end
		dumpSigilSVG(sub.sigil, sub.x, sub.y)
	end
	add("")
	local filename = "grimoire_seal_" .. seed .. ".svg"
	love.filesystem.write(filename, table.concat(lines, "\n"))
	return love.filesystem.getSaveDirectory() .. "/" .. filename
end
function love.load()
	love.window.setTitle("Asymmetric Grimoire & Sigil Generator")
	love.window.setMode(860, 860, { msaa = 8 })
	love.keyboard.setKeyRepeat(true)
	buildParchmentTexture()
	generateAmulet()
end
function love.textinput(t)
	if typingMode then
		secretPhrase = secretPhrase .. t
	end
end
function love.keypressed(key)
	if typingMode then
		if key == "return" or key == "escape" then
			typingMode = false
		elseif key == "backspace" then
			local byteoffset = utf8.offset(secretPhrase, -1)
			if byteoffset then
				secretPhrase = string.sub(secretPhrase, 1, byteoffset - 1)
			end
		end
		return
	end
	if key == "space" then
		seed = seed + 1
		generateAmulet()
	elseif key == "t" then
		typingMode = true
	elseif key == "s" then
		love.graphics.captureScreenshot("grimoire_seal_" .. seed .. ".png")
		local path = exportSVG()
		lastSavedMsg = "Сохранено PNG + SVG: " .. path
	end
end
local function drawStarPolygon(ox, oy, r, sides, step, rot)
	local verts = {}
	for i = 0, sides - 1 do
		local a = rot + (i / sides) * math.pi * 2
		verts[i + 1] = { ox + math.cos(a) * r, oy + math.sin(a) * r }
	end
	for i = 1, sides do
		local nextIdx = ((i - 1 + step) % sides) + 1
		love.graphics.line(verts[i][1], verts[i][2], verts[nextIdx][1], verts[nextIdx][2])
	end
end
function love.draw()
	love.graphics.setColor(1, 1, 1, 1)
	if parchmentMesh then
		love.graphics.draw(parchmentMesh, 0, 0)
	end
	local cx, cy = love.graphics.getWidth() / 2, love.graphics.getHeight() / 2
	local chars = {}
	for _, c in utf8.codes(secretPhrase) do
		table.insert(chars, utf8.char(c))
	end
	if #chars == 0 then
		chars = { "*" }
	end
	love.graphics.push()
	love.graphics.translate(cx, cy)
	-- Два прохода: мягкий кроваво-охристый оттиск и чёткая линия туши
	for pass = 1, 2 do
		if pass == 1 then
			love.graphics.setColor(0.75, 0.14, 0.12, 0.18)
			love.graphics.setLineWidth(5)
		else
			love.graphics.setColor(0.92, 0.84, 0.70, 0.92)
			love.graphics.setLineWidth(1.4)
		end
		-- 1. Внешние кольца
		for _, ring in ipairs(amulet.rings) do
			if pass == 2 then
				love.graphics.setLineWidth(ring.width)
			end
			if ring.style == 2 then
				local segs = 72
				for s = 0, segs - 1, 2 do
					local a1 = (s / segs) * math.pi * 2
					local a2 = ((s + 1) / segs) * math.pi * 2
					love.graphics.arc("line", "open", ring.x, ring.y, ring.r, a1, a2)
				end
			elseif ring.style == 3 then
				love.graphics.circle("line", ring.x, ring.y, ring.r)
				local ticks = 36
				for t = 0, ticks - 1 do
					local a = (t / ticks) * math.pi * 2
					love.graphics.line(
						math.cos(a) * (ring.r - 4),
						math.sin(a) * (ring.r - 4),
						math.cos(a) * (ring.r + 4),
						math.sin(a) * (ring.r + 4)
					)
				end
			else
				love.graphics.circle("line", ring.x, ring.y, ring.r)
			end
		end
		-- 2. Эксцентрические (смещённые) круги и дуги
		for _, ec in ipairs(amulet.eccentricCircles) do
			if pass == 2 then
				love.graphics.setLineWidth(ec.width)
			end
			if ec.partial then
				love.graphics.arc("line", "open", ec.x, ec.y, ec.r, ec.a1, ec.a1 + ec.a2)
			else
				love.graphics.circle("line", ec.x, ec.y, ec.r)
			end
		end
		-- 3. Асимметричные лучи и ветки
		if pass == 2 then
			love.graphics.setLineWidth(1.3)
		end
		for _, ray in ipairs(amulet.rays) do
			love.graphics.push()
			love.graphics.rotate(ray.angle)
			love.graphics.line(0, ray.rStart, 0, ray.rEnd)
			if ray.fork == 1 then
				love.graphics.line(-8, ray.rEnd - 14, 0, ray.rEnd, 8, ray.rEnd - 14)
			elseif ray.fork == 2 then
				love.graphics.circle("line", 0, ray.rEnd - 8, 7)
			elseif ray.fork == 3 then
				love.graphics.line(-10, ray.rEnd - 18, 10, ray.rEnd - 18)
				love.graphics.line(-6, ray.rEnd - 26, 6, ray.rEnd - 26)
			end
			love.graphics.pop()
		end
		-- 4. Смещённые звёзды / многоугольники
		if pass == 2 then
			love.graphics.setLineWidth(1.4)
		end
		for _, p in ipairs(amulet.polys) do
			drawStarPolygon(p.x, p.y, p.r, p.sides, p.step, p.rot)
		end
		-- 5. Магические квадраты (камеи) с ломаным сигилом внутри
		for _, sq in ipairs(amulet.squares) do
			if pass == 2 then
				love.graphics.setLineWidth(0.9)
			end
			love.graphics.rectangle("line", sq.x - sq.size * 0.5, sq.y - sq.size * 0.5, sq.size, sq.size)
			local step = sq.size / sq.grid
			for g = 1, sq.grid - 1 do
				local off = -sq.size * 0.5 + g * step
				love.graphics.line(sq.x + off, sq.y - sq.size * 0.5, sq.x + off, sq.y + sq.size * 0.5)
				love.graphics.line(sq.x - sq.size * 0.5, sq.y + off, sq.x + sq.size * 0.5, sq.y + off)
			end
			if pass == 2 then
				love.graphics.setLineWidth(1.8)
			end
			for k = 1, #sq.path - 1 do
				love.graphics.line(sq.path[k].x, sq.path[k].y, sq.path[k + 1].x, sq.path[k + 1].y)
			end
			if #sq.path > 0 then
				love.graphics.circle("line", sq.path[1].x, sq.path[1].y, 3.5)
				love.graphics.circle("fill", sq.path[#sq.path].x, sq.path[#sq.path].y, 2.5)
			end
		end
		-- 6. Круговые письмена
		if pass == 2 then
			love.graphics.setLineWidth(1.3)
		end
		if amulet.hasOuterText then
			for i, ch in ipairs(chars) do
				local g = getGlyphForChar(ch)
				local a = ((i - 1) / #chars) * math.pi * 2
				love.graphics.push()
				love.graphics.rotate(a)
				love.graphics.translate(0, -amulet.glyphRadius)
				if g then
					drawSigil(g)
				else
					love.graphics.circle("fill", 0, 0, 1.8)
				end
				love.graphics.pop()
			end
		end
		-- 7. Спутниковые печати в случайных зонах
		for _, sub in ipairs(amulet.subSigils) do
			if pass == 2 then
				love.graphics.setLineWidth(1.1)
			end
			if sub.hasBorder then
				love.graphics.circle("line", sub.x, sub.y, sub.r)
			end
			love.graphics.push()
			love.graphics.translate(sub.x, sub.y)
			drawSigil(sub.sigil)
			love.graphics.pop()
		end
		-- 8. Главный центральный асимметричный сигил (жирный)
		if pass == 2 then
			love.graphics.setLineWidth(2.4)
		end
		drawSigil(amulet.mainSigil)
	end
	love.graphics.pop()
	-- Подсказки
	love.graphics.setColor(0.75, 0.70, 0.62, 0.85)
	love.graphics.print(
		"Seed: "
			.. seed
			.. "   |   [SPACE] Новый амулет   |   [T] Ввести шифр   |   [S] Сохранить PNG + SVG",
		16,
		14
	)
	local prefix = typingMode and "ВВОД ТЕКСТА (Enter — готово): "
		or "Надпись по кругу: "
	love.graphics.setColor(typingMode and { 0.95, 0.35, 0.30, 1 } or { 0.60, 0.56, 0.50, 0.85 })
	love.graphics.print(prefix .. secretPhrase .. (typingMode and "_" or ""), 16, 36)
	if lastSavedMsg ~= "" then
		love.graphics.setColor(0.45, 0.85, 0.55, 0.9)
		love.graphics.print(lastSavedMsg, 16, love.graphics.getHeight() - 28)
	end
end
