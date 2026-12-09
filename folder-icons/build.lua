#!/usr/bin/env lua
-- Builds the TK421-Folders icon theme (HOLOGRAM direction, prototype prototypes/folder-icons/imperial.html).
--   lua folder-icons/build.lua [out dir]      default: folder-icons/dist/TK421-Folders (git-ignored)
-- Every folder is an Imperial cargo crate in isometric 3D (Isoflow greys, as assets/iso/); a typed folder projects a
-- Star Wars symbol above its hatch. 16 and 24 px get flat outline symbols instead (a hologram is a smudge there).
-- Only places/ is drawn; everything else comes from the inherited themes. Output is plain SVG with no ids, masks or
-- filters, so Qt's SVG renderer (HyprFM) draws it as is.

local here = arg[0]:match("^(.*)/[^/]*$") or "."
local out = arg[1] or (here .. "/dist/TK421-Folders")

local TOP, LEFT, RIGHT, LID, HATCH, LIGHT = "#acacaf", "#727275", "#555558", "#cccccf", "#959598", "#f4f2ef"
local STEEL = "#B9B6B2"

local function sh(cmd) assert(os.execute(cmd), "failed: " .. cmd) end
local function q(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

local function f(n) return (string.format("%.2f", n):gsub("%.?0+$", "")) end -- one value: gsub also returns a count

-- Curves as polylines: Qt's SVG renderer reads arc commands (A) differently from browsers (the galaxy came out
-- huge in HyprFM), so every curve is a list of computed points. Angles in degrees, SVG axes (y down).
local function arc(cx, cy, rx, ry, a0, a1, n)
  n = n or 16
  local t = {}
  for i = 0, n do
    local a = math.rad(a0 + (a1 - a0) * i / n)
    t[#t + 1] = (i == 0 and "M" or "L") .. f(cx + rx * math.cos(a)) .. " " .. f(cy + ry * math.sin(a))
  end
  return table.concat(t)
end
local function spiral(r0, gain, turns, phase)
  local t, steps = {}, math.floor(turns * 40)
  for i = 0, steps do
    local th = turns * 2 * math.pi * i / steps
    local r = r0 + gain * th
    t[#t + 1] = (i == 0 and "M" or "L") .. f(r * math.cos(th + phase)) .. " " .. f(r * math.sin(th + phase))
  end
  return table.concat(t)
end

local function makeP(k, oy)
  return function(x, y, z) return { 32 + (x - y) * 0.866 * k, oy + (x + y) * 0.5 * k - z * k } end
end
local function pts(a)
  local t = {}
  for i, p in ipairs(a) do t[i] = f(p[1]) .. "," .. f(p[2]) end
  return table.concat(t, " ")
end
local function poly(a, fill, extra) return '<polygon points="' .. pts(a) .. '" fill="' .. fill .. '"' .. (extra or "") .. "/>" end
local function line(a, stroke, w, extra)
  return '<polyline points="' .. pts(a) .. '" fill="none" stroke="' .. stroke .. '" stroke-width="' .. w .. '"' .. (extra or "") .. "/>"
end
local function box(P, x0, x1, y0, y1, z0, z1, top, left, right)
  return poly({ P(x0, y1, z1), P(x1, y1, z1), P(x1, y1, z0), P(x0, y1, z0) }, left)
      .. poly({ P(x1, y0, z1), P(x1, y1, z1), P(x1, y1, z0), P(x1, y0, z0) }, right)
      .. poly({ P(x0, y0, z1), P(x1, y0, z1), P(x1, y1, z1), P(x0, y1, z1) }, top)
end

-- Hologram symbols in a +-10 box. E = the mark, C = cut-outs, L = a lit detail.
local function symbol(kind, E, C, L)
  if kind == "home" then -- Death Star
    return '<circle r="9.5" fill="' .. E .. '"/><path d="M-9.5 1H9.5" stroke="' .. C .. '" stroke-width="1.5"/>'
        .. '<circle cx="-3.6" cy="-4" r="2.8" fill="' .. C .. '"/><circle cx="-3.6" cy="-4" r="1" fill="' .. L .. '"/>'
  elseif kind == "desktop" then -- TIE fighter cockpit window
    local s = '<circle r="9.5" fill="' .. E .. '"/>'
    for i = 0, 7 do
      local a = i * math.pi / 4
      local c, n = math.cos(a), math.sin(a)
      s = s .. '<path d="M' .. f(3.4 * c) .. " " .. f(3.4 * n) .. "L" .. f(9.5 * c) .. " " .. f(9.5 * n)
          .. '" stroke="' .. C .. '" stroke-width="1.3"/>'
    end
    return s .. '<circle r="3.4" fill="' .. C .. '"/><circle r="1.6" fill="' .. L .. '"/>'
  elseif kind == "documents" then -- data card (the plans)
    return '<path d="M-6.5-9.5H3L7.5-5V9.5H-6.5Z" fill="' .. E .. '"/>'
        .. '<path d="M-3.5-2H4.5M-3.5 2H4.5M-3.5 6H1" stroke="' .. C .. '" stroke-width="1.6"/>'
        .. '<rect x="-4" y="-7.5" width="4" height="2.4" fill="' .. L .. '"/>'
  elseif kind == "downloads" then -- dropping out of hyperspace
    return '<path d="M-7-10V-3M-2.5-10V-0.5M2.5-10V-0.5M7-10V-3" stroke="' .. E .. '" stroke-width="1.8"/>'
        .. '<path d="M-9 1.5L0 9L9 1.5" fill="none" stroke="' .. E .. '" stroke-width="3.2" stroke-linejoin="miter"/>'
        .. '<circle cy="9" r="1.4" fill="' .. L .. '"/>'
  elseif kind == "pictures" then -- binary sunset
    return '<circle cx="-3.5" cy="-2" r="4.4" fill="' .. E .. '"/><circle cx="5" cy="-0.5" r="2.8" fill="' .. E .. '"/>'
        .. '<path d="M-10 9.5V4.5Q-5 1.5 0 4.5Q5 7 10 3.5V9.5Z" fill="' .. E .. '"/>'
        .. '<path d="M-10 4.2Q-5 1.2 0 4.2Q5 6.7 10 3.2" fill="none" stroke="' .. C .. '" stroke-width="1.2"/>'
  elseif kind == "music" then -- holo spectrum
    local h, s = { 6, 13, 19, 11, 5 }, ""
    for j = 1, 5 do
      s = s .. '<rect x="' .. f(-9.5 + (j - 1) * 4) .. '" y="' .. f(-h[j] / 2) .. '" width="2.8" height="' .. h[j] .. '" fill="' .. E .. '"/>'
    end
    return s .. '<rect x="-1.5" y="-1" width="2.8" height="2" fill="' .. L .. '"/>'
  elseif kind == "videos" then -- Leia's hologram
    return '<path d="M-2 8L-8-9.5H8L2 8Z" fill="' .. E .. '" fill-opacity="0.4"/>'
        .. '<circle cy="-5" r="2.3" fill="' .. E .. '"/><path d="M-3-2H3L4.2 5H-4.2Z" fill="' .. E .. '"/>'
        .. '<rect x="-6" y="7.5" width="12" height="2.5" fill="' .. E .. '"/><rect x="-1" y="7.5" width="2" height="1.2" fill="' .. L .. '"/>'
  elseif kind == "development" then -- Imperial probe droid
    return '<path d="M2.5-8.5V-11" stroke="' .. E .. '" stroke-width="1.2"/>'
        .. '<circle cy="-4" r="5.2" fill="' .. E .. '"/><path d="M-5.2-2.6H5.2" stroke="' .. C .. '" stroke-width="1"/>'
        .. '<circle cx="-1.6" cy="-5" r="1.5" fill="' .. L .. '"/>'
        .. '<path d="M-3.5 1L-7 9.5M-1.2 1.2L-2 10.5M1.2 1.2L2 10.5M3.5 1L7 9.5" stroke="' .. E .. '" stroke-width="1.3"/>'
  elseif kind == "remote" then -- relay tower
    return '<path d="M0-4V9.5M-4.5 9.5H4.5" stroke="' .. E .. '" stroke-width="2"/>'
        .. '<path d="' .. arc(0, -4, 4.8, 4.8, 135, 225) .. arc(0, -4, 4.8, 4.8, -45, 45) .. arc(0, -4, 8.6, 8.6, 140, 220) .. arc(0, -4, 8.6, 8.6, -40, 40) .. '" fill="none" stroke="' .. E .. '" stroke-width="1.5"/>'
        .. '<circle cy="-4" r="2" fill="' .. L .. '"/>'
  elseif kind == "trash" then -- trash compactor
    return '<rect x="-10" y="-9.5" width="4" height="19" fill="' .. E .. '"/><rect x="6" y="-9.5" width="4" height="19" fill="' .. E .. '"/>'
        .. '<path d="M-4-3.5L-0.8 0L-4 3.5M4-3.5L0.8 0L4 3.5" fill="none" stroke="' .. E .. '" stroke-width="1.6"/>'
        .. '<rect x="-1" y="6" width="2" height="2" fill="' .. L .. '"/>'
  end
  return ""
end

-- Flat outline symbols for 16 and 24 px, in the same +-10 box (viewBox -12 -12 24 24, stroke 1.6).
local function small(kind)
  local S = STEEL
  local g = '<g fill="none" stroke="' .. S .. '" stroke-width="1.6" stroke-linejoin="miter">'
  local body = ({
    home = '<circle r="8.5"/><path d="M-8.5 1H8.5"/><circle cx="-3.3" cy="-3.6" r="2.2"/>',
    desktop = '<circle r="8.5"/><circle r="3"/><path d="M-2.1-2.1L-6-6M2.1-2.1L6-6M-2.1 2.1L-6 6M2.1 2.1L6 6M-8.5 0H-3M3 0H8.5"/>',
    documents = '<path d="M-6-8.5H3L6.5-5V8.5H-6Z"/><path d="M-3-1H3.5M-3 3H3.5"/>',
    downloads = '<path d="M-6-9V-3M0-9V0M6-9V-3"/><path d="M-8 2L0 8.5L8 2"/>',
    pictures = '<circle cx="-3" cy="-2.5" r="3.6"/><circle cx="4.8" cy="-1" r="2.2"/><path d="M-9.5 6.5Q-5 3.5 0 6Q5 8.5 9.5 5"/>',
    music = '<path d="M-8-2V2M-4-5.5V5.5M0-9V9M4-4.5V4.5M8-1.5V1.5"/>',
    videos = '<path d="M-1.5 6.5L-7-8.5H7L1.5 6.5"/><path d="M-5.5 9H5.5"/>',
    development = '<circle cy="-4" r="4.5"/><path d="M-3 1L-6 9M-1 1.5L-1.5 9.5M1 1.5L1.5 9.5M3 1L6 9M2-8.5V-10.5"/>',
    remote = '<path d="M0-3V9M-4 9H4"/><path d="' .. arc(0, -3.5, 4.2, 4.2, 135, 225) .. arc(0, -3.5, 4.2, 4.2, -45, 45) .. arc(0, -3.5, 8, 8, 140, 220) .. arc(0, -3.5, 8, 8, -40, 40) .. '"/>',
    trash = '<path d="M-8.5-8.5V8.5M8.5-8.5V8.5"/><path d="M-4.5-3.5L-1 0L-4.5 3.5M4.5-3.5L1 0L4.5 3.5"/>',
  })[kind]
  return g .. body .. "</g>"
end

-- The crate: X and Y 36, Z 12 world units, tab on the back-left edge. simple = no lights, vents or hatch detail.
local function crate(P, open, simple)
  local X, Y, Z = 36, 36, 12
  local s = box(P, 0, X, 0, Y, 0, Z, TOP, LEFT, RIGHT)
  if not simple then
    s = s .. poly({ P(0, Y, 2.6), P(X, Y, 2.6), P(X, Y, 0), P(0, Y, 0) }, "#606063")
    s = s .. poly({ P(X, 0, 2.6), P(X, Y, 2.6), P(X, Y, 0), P(X, 0, 0) }, "#454548")
    for i = 0, 2 do
      local x = 23 + i * 3.8
      s = s .. poly({ P(x, Y, 8), P(x + 2.2, Y, 8), P(x + 2.2, Y, 5.8), P(x, Y, 5.8) }, LIGHT)
    end
    for v = 0, 3 do
      local y = 6 + v * 3.4
      s = s .. line({ P(X, y, 9.2), P(X, y, 4.4) }, "#3c3c3f", 1)
    end
    s = s .. line({ P(0, Y, Z), P(X, Y, Z), P(X, 0, Z) }, "#e4e4e6", 0.9, ' stroke-opacity="0.55"')
  end
  if open then
    s = s .. poly({ P(8, 8, Z), P(32, 8, Z), P(32, 32, Z), P(8, 32, Z) }, "#29292c")
    s = s .. poly({ P(11, 11, Z), P(29, 11, Z), P(29, 29, Z), P(11, 29, Z) }, LIGHT, ' fill-opacity="0.2"')
    s = s .. poly({ P(15, 15, Z), P(25, 15, Z), P(25, 25, Z), P(15, 25, Z) }, LIGHT, ' fill-opacity="0.25"')
  else
    s = s .. poly({ P(8, 8, Z), P(32, 8, Z), P(32, 32, Z), P(8, 32, Z) }, HATCH)
    if not simple then
      s = s .. poly({ P(8, 8, Z), P(32, 8, Z), P(32, 9.8, Z), P(9.8, 9.8, Z), P(9.8, 32, Z), P(8, 32, Z) }, "#6a6a6d")
      s = s .. line({ P(8, 32, Z), P(32, 32, Z), P(32, 8, Z) }, "#d6d6d8", 0.7)
    end
  end
  s = s .. box(P, 0, 5, 3, 19, Z, Z + 4, LID, "#8d8d90", "#7a7a7d")
  if open then s = s .. box(P, 14, 36, 4, 26, Z + 7, Z + 9, "#b4b4b7", "#7a7a7d", "#5f5f62") end
  return s
end

local function svg(inner, view)
  return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="' .. (view or "0 0 64 64") .. '">' .. inner .. "</svg>\n"
end

-- Big icon: a plain crate fills the box; a typed one is smaller and projects its symbol.
local function large(kind)
  if kind == "folder" or kind == "open" then return svg(crate(makeP(0.86, 28), kind == "open")) end
  local P = makeP(0.68, 38)
  local s = crate(P, false)
  local c = P(20, 20, 12)
  local bl, br, by = f(c[1] - 1.6), f(c[1] + 1.6), f(c[2])
  s = s .. '<polygon points="' .. bl .. "," .. by .. " " .. br .. "," .. by .. ' 42,27 22,27" fill="' .. LIGHT .. '" fill-opacity="0.07"/>'
  s = s .. '<path d="M' .. bl .. " " .. by .. "L22 27M" .. br .. " " .. by .. 'L42 27" stroke="' .. LIGHT .. '" stroke-opacity="0.5" stroke-width="0.6"/>'
  s = s .. '<ellipse cx="' .. f(c[1]) .. '" cy="' .. by .. '" rx="3.2" ry="1.6" fill="' .. LIGHT .. '"/>'
  s = s .. '<g transform="translate(32 16)" opacity="0.92">' .. symbol(kind, "#e4e4e8", "#0c0b0d", "#ffffff")
      .. '<path d="M-11-6.5H11M-11-2.5H11M-11 1.5H11M-11 5.5H11" stroke="#0c0b0d" stroke-opacity="0.45" stroke-width="0.7"/></g>'
  return svg(s)
end

-- At 16/24 px: plain and open folders stay a (simplified) crate, typed ones become the flat symbol.
local function tiny(kind)
  if kind == "folder" or kind == "open" then return svg(crate(makeP(0.86, 28), kind == "open", true)) end
  return svg(small(kind), "-12 -12 24 24")
end

-- Files (prototype prototypes/folder-icons/files.html): an Imperial datapad standing upright, dark screen, lit symbol.
local SCREEN, GLOW = "#2a2a2d", "#e4e4e8"

local function fileSymbol(kind, E, C, L)
  if kind == "image" then return symbol("pictures", E, C, L)
  elseif kind == "audio" then
    local h, s = { 6, 13, 19, 11, 5 }, ""
    for j = 1, 5 do
      s = s .. '<rect x="' .. f(-9.5 + (j - 1) * 4) .. '" y="' .. f(-h[j] / 2) .. '" width="2.8" height="' .. h[j] .. '" fill="' .. E .. '"/>'
    end
    return s
  elseif kind == "video" then
    return '<path d="M-2 8L-8-9.5H8L2 8Z" fill="' .. E .. '" fill-opacity="0.35"/>'
        .. '<circle cy="-5" r="2.3" fill="' .. E .. '"/><path d="M-3-2H3L4.2 5H-4.2Z" fill="' .. E .. '"/>'
        .. '<rect x="-6" y="7.5" width="12" height="2.5" fill="' .. E .. '"/>'
  elseif kind == "document" then
    return '<path d="M-6.5-9.5H3L7.5-5V9.5H-6.5Z" fill="' .. E .. '"/>'
        .. '<path d="M-3.5-2H4.5M-3.5 2H4.5M-3.5 6H1" stroke="' .. C .. '" stroke-width="1.6"/>'
        .. '<rect x="-4" y="-7.5" width="4" height="2.4" fill="' .. C .. '"/>'
  elseif kind == "text" then -- Aurebesh-like lines
    return '<path d="M-8-7H-2M0-7H6M-8-3H3M5-3H8M-8 1H-4M-2 1H5M-8 5H1M3 5H7M-8 9H-3" stroke="' .. E .. '" stroke-width="1.9"/>'
  elseif kind == "code" then -- astromech dome
    return '<path d="' .. arc(0, 1.5, 8, 8, 180, 360) .. 'Z" fill="' .. E .. '"/><rect x="-8" y="3" width="16" height="6.5" fill="' .. E .. '"/>'
        .. '<path d="M-8 5.6H8" stroke="' .. C .. '" stroke-width="1"/><circle cx="-2" cy="-3" r="2" fill="' .. C .. '"/>'
        .. '<circle cx="-2" cy="-3" r="0.9" fill="' .. L .. '"/><rect x="2.4" y="-3.6" width="3.2" height="2.2" fill="' .. C .. '"/>'
  elseif kind == "archive" then -- Han in carbonite
    return '<rect x="-7" y="-10" width="14" height="20" fill="' .. E .. '"/>'
        .. '<path d="M-3-6Q0-9 3-6V-1Q0 1.5-3-1Z" fill="' .. C .. '"/>'
        .. '<rect x="-5.5" y="2.5" width="2.6" height="3.2" fill="' .. C .. '"/><rect x="2.9" y="2.5" width="2.6" height="3.2" fill="' .. C .. '"/>'
        .. '<path d="M-7-8H-5M-7-4H-5M-7 0H-5M5-8H7M5-4H7M5 0H7" stroke="' .. C .. '" stroke-width="0.9"/>'
        .. '<rect x="-1" y="7" width="2" height="1.6" fill="' .. L .. '"/>'
  elseif kind == "pdf" then -- Death Star plans, wireframe
    return '<circle r="9" fill="none" stroke="' .. E .. '" stroke-width="1.4"/>'
        .. '<path d="M-9 0H9M-7.8-4.5H7.8M-7.8 4.5H7.8" stroke="' .. E .. '" stroke-width="0.9"/>'
        .. '<ellipse rx="4" ry="9" fill="none" stroke="' .. E .. '" stroke-width="0.9"/>'
        .. '<circle cx="-3.6" cy="-4.2" r="2.5" fill="' .. E .. '"/><circle r="1.4" fill="' .. L .. '"/>'
  elseif kind == "spreadsheet" then -- targeting grid
    return '<rect x="-9" y="-9" width="18" height="18" fill="none" stroke="' .. E .. '" stroke-width="1.4"/>'
        .. '<path d="M-3-9V9M3-9V9M-9-3H9M-9 3H9" stroke="' .. E .. '" stroke-width="0.9"/>'
        .. '<rect x="3" y="-3" width="6" height="6" fill="' .. E .. '"/><rect x="5.2" y="-0.8" width="1.6" height="1.6" fill="' .. C .. '"/>'
  elseif kind == "presentation" then -- holo briefing
    return '<circle cy="-2.5" r="5" fill="' .. E .. '"/><ellipse cy="-2.5" rx="9.5" ry="2.6" fill="none" stroke="' .. E .. '" stroke-width="1.2"/>'
        .. '<path d="' .. arc(0, -2.5, 5.6, 1.6, 0, 180) .. '" fill="none" stroke="' .. C .. '" stroke-width="1"/>'
        .. '<path d="M0 4V8.5M-6 9.2H6" stroke="' .. E .. '" stroke-width="1.7"/>'
  elseif kind == "executable" then -- a lit lightsaber
    return '<rect x="-2.3" y="-10.5" width="4.6" height="13" fill="' .. L .. '" fill-opacity="0.25"/>'
        .. '<rect x="-1" y="-10.5" width="2" height="13" fill="' .. L .. '"/>'
        .. '<rect x="-2" y="2.5" width="4" height="8" fill="' .. E .. '"/>'
        .. '<path d="M-2 4.6H2M-2 6.8H2" stroke="' .. C .. '" stroke-width="0.8"/>'
  elseif kind == "font" then -- an Aurebesh-like letter
    return '<path d="M-7-8H7M-7-8V0L7 8M7-8V-2M-7 8H-1" fill="none" stroke="' .. E .. '" stroke-width="2.2" stroke-linejoin="miter"/>'
  elseif kind == "disk" then -- holocron
    return '<path d="M0-9.5L8.2-4.75V4.75L0 9.5L-8.2 4.75V-4.75Z" fill="' .. E .. '"/>'
        .. '<path d="M-8.2-4.75L0 0L8.2-4.75M0 0V9.5" stroke="' .. C .. '" stroke-width="1.2"/>'
        .. '<circle cy="-4.75" r="1.4" fill="' .. C .. '"/>'
  elseif kind == "web" then -- a galaxy
    return '<path d="' .. spiral(1.2, 1.0, 1.15, 0) .. spiral(1.2, 1.0, 1.15, math.pi) .. '" fill="none" stroke="' .. E .. '" stroke-width="1.4"/>'
        .. '<circle r="1.4" fill="' .. L .. '"/>'
  end
  return '<rect x="-6" y="-2" width="5" height="4" fill="' .. E .. '"/>' -- unknown: a cursor
end

-- The datapad: W wide, T thick, H tall, standing; the front (y = T) faces left in the isometric view.
local function datapad(kind)
  local W, T, H, CUT, k = 30, 4, 42, 7, 1
  local ox = 32 - (W - T) / 2 * 0.866 * k
  local P = function(x, y, z) return { ox + (x - y) * 0.866 * k, 44 + (x + y) * 0.5 * k - z * k } end
  local s = poly({ P(-1, T + 1, 0), P(W + 1, T + 1, 0), P(W + 4, -3, 0), P(2, -3, 0) }, "#000000", ' fill-opacity="0.35"')
  s = s .. poly({ P(W, 0, H - CUT), P(W, T, H - CUT), P(W, T, 0), P(W, 0, 0) }, RIGHT)
  s = s .. poly({ P(W - CUT, 0, H), P(W - CUT, T, H), P(W, T, H - CUT), P(W, 0, H - CUT) }, "#8d8d90")
  s = s .. poly({ P(0, 0, H), P(W - CUT, 0, H), P(W - CUT, T, H), P(0, T, H) }, LID)
  s = s .. poly({ P(0, T, H), P(W - CUT, T, H), P(W, T, H - CUT), P(W, T, 0), P(0, T, 0) }, "#98989b")
  s = s .. line({ P(0, T, H), P(W - CUT, T, H), P(W, T, H - CUT) }, "#e4e4e6", 0.8, ' stroke-opacity="0.6"')
  local sx0, sx1, sz0, sz1 = 3, W - 3, 8, H - 9
  s = s .. poly({ P(sx0, T, sz1), P(sx1, T, sz1), P(sx1, T, sz0), P(sx0, T, sz0) }, SCREEN)
  s = s .. poly({ P(sx0, T, sz1), P(sx1, T, sz1), P(sx1, T, sz1 - 1.2), P(sx0 + 1.2, T, sz1 - 1.2), P(sx0 + 1.2, T, sz0), P(sx0, T, sz0) }, "#151517")
  for i = 0, 2 do
    local x = 4 + i * 3.4
    s = s .. poly({ P(x, T, 5), P(x + 2, T, 5), P(x + 2, T, 3), P(x, T, 3) }, LIGHT)
  end
  s = s .. poly({ P(W - 10, T, 5.4), P(W - 4, T, 5.4), P(W - 4, T, 2.6), P(W - 10, T, 2.6) }, "#6a6a6d")
  local c, sc = P(W / 2, T, (sz0 + sz1) / 2), 1.12
  s = s .. '<g transform="matrix(' .. table.concat({ f(sc * 0.866 * k), f(sc * 0.5 * k), "0", f(sc * k), f(c[1]), f(c[2]) }, " ") .. ')">'
      .. fileSymbol(kind, GLOW, SCREEN, "#ffffff") .. "</g>"
  return svg(s)
end

-- MIME type -> datapad kind. HyprFM asks for QMimeType::iconName() (the exact "image-png", "text-x-python") and,
-- when the theme lacks it, falls back to other themes and then to our text-x-generic, never to the generic icon.
-- So every type in the shared-mime-info database gets its own name here, as a symlink to its kind's SVG.
local KIND_BY_GENERIC = {
  ["image-x-generic"] = "image", ["x-office-drawing"] = "image", ["audio-x-generic"] = "audio",
  ["video-x-generic"] = "video", ["font-x-generic"] = "font", ["package-x-generic"] = "archive",
  ["x-office-document"] = "document", ["x-office-address-book"] = "document", ["x-office-calendar"] = "document",
  ["x-office-spreadsheet"] = "spreadsheet", ["x-office-presentation"] = "presentation", ["text-x-script"] = "code",
  ["text-html"] = "web", ["application-x-executable"] = "executable",
}
local KIND_BY_TYPE = {
  ["application/pdf"] = "pdf", ["text/html"] = "web", ["application/xhtml+xml"] = "web",
  ["text/csv"] = "spreadsheet", ["text/tab-separated-values"] = "spreadsheet", ["application/rtf"] = "document",
  ["text/rtf"] = "document", ["application/octet-stream"] = "unknown", ["application/x-executable"] = "executable",
  ["application/x-sharedlib"] = "executable", ["application/x-pie-executable"] = "executable",
  ["application/vnd.appimage"] = "executable", ["application/x-iso9660-appimage"] = "executable",
  ["application/x-msdownload"] = "executable", ["application/x-ms-dos-executable"] = "executable",
}
local PROSE = {
  ["text/plain"] = true, ["text/markdown"] = true, ["text/x-markdown"] = true, ["text/x-log"] = true,
  ["text/x-readme"] = true, ["text/x-changelog"] = true, ["text/x-copying"] = true, ["text/x-authors"] = true,
  ["text/x-install"] = true, ["text/x-credits"] = true, ["text/vtt"] = true, ["text/x-txt2tags"] = true,
}
local CODEISH = { "json", "xml", "yaml", "toml", "javascript", "typescript", "ecmascript", "python", "perl", "php",
  "ruby", "sql", "lua", "java", "wasm", "shellscript", "x%-csh", "x%-sh$", "graphql", "ipynb", "x%-m4", "x%-awk" }

local function classify(mtype, generic, textBased)
  if mtype:find("^inode/") then return nil end
  if KIND_BY_TYPE[mtype] then return KIND_BY_TYPE[mtype] end
  if PROSE[mtype] then return "text" end
  if mtype:find("disk%-image") or mtype:find("cd%-image") or mtype:find("iso9660") or mtype:find("raw%-disk")
      or mtype:find("%.iso$") or mtype:find("%-iso$")
      or mtype:find("qemu%-disk") or mtype:find("vmdk") or mtype:find("vhd") then return "disk" end
  if generic and KIND_BY_GENERIC[generic] then return KIND_BY_GENERIC[generic] end
  local media = mtype:match("^([^/]+)/")
  if media == "text" then return PROSE[mtype] and "text" or "code" end
  if media == "image" then return "image" end
  if media == "audio" then return "audio" end
  if media == "video" then return "video" end
  if media == "font" then return "font" end
  for _, pat in ipairs(CODEISH) do
    if mtype:find(pat) then return "code" end
  end
  if textBased then return "code" end
  return "unknown"
end

local function mimeNames()
  local map, files = {}, {}
  local p = io.popen("ls /usr/share/mime/packages/*.xml " .. q((os.getenv("HOME") or "") .. "/.local/share/mime/packages") .. "/*.xml 2>/dev/null")
  for path in p:lines() do files[#files + 1] = path end
  p:close()
  for _, path in ipairs(files) do
    local fh = io.open(path)
    local text = fh and fh:read("a") or ""
    if fh then fh:close() end
    for mtype, body in text:gmatch('<mime%-type%s+type="([^"]+)"[^>]*>(.-)</mime%-type>') do
      local icon = body:match('<icon%s+name="([^"]+)"') or mtype:gsub("/", "-")
      local generic = body:match('<generic%-icon%s+name="([^"]+)"')
      local textBased = body:find('<sub%-class%-of%s+type="text/plain"') ~= nil
      local kind = classify(mtype, generic, textBased)
      if kind and not map[icon] then map[icon] = kind end
      -- Aliases (application/x-cd-image, application/x-shellscript...) for apps that ask by the old name.
      for alias in body:gmatch('<alias%s+type="([^"]+)"') do
        local an = alias:gsub("/", "-")
        if kind and not map[an] then map[an] = kind end
      end
    end
  end
  -- The generic names themselves.
  for name, kind in pairs(KIND_BY_GENERIC) do map[name] = map[name] or kind end
  map["text-x-generic"], map["application-x-generic"], map["unknown"] = "text", "unknown", "unknown"
  return map
end

-- Symbolic UI icons for HyprFM's sidebar (prototype prototypes/folder-icons/sidebar.html; needs the patched build,
-- hyprfm/). One-colour outline glyphs in the bar's style; the icon provider tints them with the theme colour, the
-- steel here is only what an untinted lookup shows. 24 grid, stroke 1.5, square caps, mitred joins.
local function cog()
  local t = {}
  for d = 0, 300, 60 do
    local a = math.rad(d)
    t[#t + 1] = "M" .. f(12 + 3 * math.cos(a)) .. " " .. f(12 + 3 * math.sin(a)) .. "L" .. f(12 + 8.5 * math.cos(a)) .. " " .. f(12 + 8.5 * math.sin(a))
  end
  return table.concat(t)
end
local SYMBOLIC = {
  ["go-home"] = '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 13H20.5"/><circle cx="8.7" cy="8.4" r="2.2"/>',
  ["document-open-recent"] = '<circle cx="12" cy="12" r="8.5"/><path d="M12 3.5V6M20.5 12H18M12 20.5V18M3.5 12H6M12 12L15.5 8.5"/><rect x="11" y="11" width="2" height="2" fill="' .. STEEL .. '" stroke="none"/>',
  ["user-trash"] = '<path d="M4 3.5V20.5M20 3.5V20.5"/><path d="M7.5 8.5L11 12L7.5 15.5M16.5 8.5L13 12L16.5 15.5"/>',
  ["network-workgroup"] = '<path d="M12 9V20.5M8 20.5H16"/><path d="' .. arc(12, 8.5, 4.2, 4.2, 135, 225) .. arc(12, 8.5, 4.2, 4.2, -45, 45) .. arc(12, 8.5, 8, 8, 140, 220) .. arc(12, 8.5, 8, 8, -40, 40) .. '"/>',
  ["folder-pictures"] = '<circle cx="9" cy="9.5" r="3.6"/><circle cx="16.6" cy="11" r="2.2"/><path d="M3 18.5Q7 15.5 12 18Q17 20.5 21 17"/>',
  ["folder-download"] = '<path d="M6 3V9M12 3V12M18 3V9"/><path d="M4 14L12 20.5L20 14"/>',
  ["folder"] = '<path d="M12 6.5L20.5 10.75L12 15L3.5 10.75Z"/><path d="M3.5 10.75V14.75L12 19L20.5 14.75V10.75M12 15V19"/><path d="M5 10L9 8"/>',
  ["view-dual"] = '<path d="M3.5 4.5H11V19.5H3.5ZM13 4.5H20.5V19.5H13Z"/><path d="M8 9.5L10 12L8 14.5M16 9.5L14 12L16 14.5"/>',
  ["drive-harddisk"] = '<path d="M3.5 6.5H20.5V17.5H3.5Z"/><path d="M7 10V14M10 10V14M13 10V14"/><rect x="16" y="11" width="2" height="2" fill="' .. STEEL .. '" stroke="none"/>',
  ["drive-removable-media"] = '<path d="M9 3.5H15V13H9Z"/><path d="M12 13V20.5"/><path d="M10.5 7H13.5"/>',
  ["sidebar-show"] = '<path d="M3.5 4.5H20.5V19.5H3.5Z"/><path d="M9 4.5V19.5"/><path d="M14 9.5L16.5 12L14 14.5"/>',
  ["user-bookmarks"] = '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3"/><path d="' .. cog() .. '"/>',
}
local function symbolic(body)
  return '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
      .. '<g fill="none" stroke="' .. STEEL .. '" stroke-width="1.35" stroke-linecap="square" stroke-linejoin="miter" '
      .. 'transform="translate(12 12) scale(1.12) translate(-12 -12)">' .. body .. "</g></svg>\n"
end

-- Icon name -> symbol. HyprFM asks for: folder, folder-development, folder-documents, folder-download, folder-music,
-- folder-pictures, folder-remote, folder-videos, go-home, user-desktop, trash. The rest are the usual freedesktop
-- aliases so GTK/Qt apps that switch to this theme find them too.
local NAMES = {
  folder = { "folder", "inode-directory", "folder-visiting" },
  open = { "folder-open", "folder-drag-accept" },
  home = { "user-home", "go-home", "folder-home" },
  desktop = { "user-desktop", "folder-desktop" },
  documents = { "folder-documents", "folder-text" },
  downloads = { "folder-download", "folder-downloads" },
  pictures = { "folder-pictures", "folder-images", "folder-image" },
  music = { "folder-music", "folder-sound" },
  videos = { "folder-videos", "folder-video" },
  development = { "folder-development", "folder-code", "folder-projects" },
  remote = { "folder-remote", "folder-network", "network-workgroup" },
  trash = { "user-trash", "user-trash-full", "trash" },
}

local function write(path, text)
  local fh = assert(io.open(path, "w"))
  fh:write(text)
  fh:close()
end

sh("rm -rf " .. q(out) .. " && mkdir -p " .. q(out .. "/places/16") .. " " .. q(out .. "/places/24") .. " "
  .. q(out .. "/places/scalable") .. " " .. q(out .. "/places/symbolic") .. " " .. q(out .. "/mimetypes/scalable"))
write(out .. "/index.theme", [[
[Icon Theme]
Name=TK421-Folders
Comment=TK-421 Imperial folders and files: cargo crates that project Star Wars holograms, datapads
Inherits=Adwaita,hicolor
Directories=places/16,places/24,places/scalable,places/symbolic,mimetypes/scalable

[places/symbolic]
Size=16
MinSize=8
MaxSize=512
Context=Places
Type=Scalable

[mimetypes/scalable]
Size=64
MinSize=8
MaxSize=512
Context=MimeTypes
Type=Scalable

[places/16]
Size=16
Context=Places
Type=Fixed

[places/24]
Size=24
Context=Places
Type=Fixed

[places/scalable]
Size=64
MinSize=32
MaxSize=512
Context=Places
Type=Scalable
]])

local count = 0
for kind, names in pairs(NAMES) do
  local big, little = large(kind), tiny(kind)
  for _, name in ipairs(names) do
    write(out .. "/places/scalable/" .. name .. ".svg", big)
    write(out .. "/places/16/" .. name .. ".svg", little)
    write(out .. "/places/24/" .. name .. ".svg", little)
    count = count + 1
  end
end
for name, body in pairs(SYMBOLIC) do write(out .. "/places/symbolic/" .. name .. "-symbolic.svg", symbolic(body)) end

-- Files: one SVG per kind, every MIME icon name a relative symlink to it (HyprFM only looks at scalable/).
local KINDS = { "text", "code", "image", "audio", "video", "archive", "pdf", "document", "spreadsheet",
  "presentation", "executable", "font", "disk", "web", "unknown" }
local mdir = out .. "/mimetypes/scalable"
for _, kind in ipairs(KINDS) do write(mdir .. "/tk421-file-" .. kind .. ".svg", datapad(kind)) end
local links, names = {}, mimeNames()
for name, kind in pairs(names) do
  if not name:find("[/'\"]") then links[#links + 1] = "ln -s tk421-file-" .. kind .. ".svg " .. q(name .. ".svg") end
end
table.sort(links)
local lf = assert(io.popen("cd " .. q(mdir) .. " && sh", "w"))
lf:write(table.concat(links, "\n"), "\n")
assert(lf:close(), "symlinks failed")

print(string.format("TK421-Folders: %d folder names x 3 sizes, %d file kinds, %d MIME names -> %s",
  count, #KINDS, #links, out))
