#!/usr/bin/env lua
-- Builds and installs hyprfm-tk421-git (HyprFM + the sidebar icon patch) and regenerates TK421-Folders.
--   lua hyprfm/update.lua            rebuild the icon theme, then build and install the latest HyprFM (asks sudo)
--   lua hyprfm/update.lua --check    compare the installed build with upstream; notify once per new commit
-- makepkg -s installs the missing make dependencies (zig) and -r removes them again after the build (lean Arch).
-- The --check mode runs from the tk421-hyprfm-check.timer user unit and never needs sudo.
-- Build files stay inside the project, in the git-ignored hyprfm/build/.

local UPSTREAM = "https://github.com/soyeb-jim285/hyprfm.git"
local PKG = "hyprfm-tk421-git"

local function q(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
local function read(cmd)
  local p = io.popen(cmd .. " 2>/dev/null")
  local out = p:read("a") or ""
  p:close()
  return (out:gsub("%s+$", ""))
end

-- Absolute paths: makepkg runs after a cd into this folder.
local here = read("realpath " .. q(arg[0]:match("^(.*)/[^/]*$") or "."))
local root = read("realpath " .. q(here .. "/.."))
local build = here .. "/build"
local function run(cmd)
  local ok, _, code = os.execute(cmd)
  return ok == true or code == 0
end

-- "r691.g232f565-1" -> "232f565"
local function installedCommit()
  local v = read("pacman -Q " .. PKG)
  return v:match("%.g(%x+)%-%d+$"), v ~= ""
end

local function check()
  local remote = read("timeout 20 git ls-remote " .. UPSTREAM .. " HEAD"):match("^(%x+)")
  if not remote then
    print("hyprfm: upstream not reachable, try later")
    return 0
  end
  local mine, installed = installedCommit()
  if not installed then
    print("hyprfm: " .. PKG .. " is not installed (run lua hyprfm/update.lua)")
    return 0
  end
  if mine and remote:sub(1, #mine) == mine then
    print("hyprfm: up to date (" .. mine .. ")")
    return 0
  end
  local short = remote:sub(1, 7)
  run("mkdir -p " .. q(build))
  local stamp = build .. "/notified"
  local f = io.open(stamp)
  local last = f and f:read("l") or ""
  if f then f:close() end
  print("hyprfm: new upstream commit " .. short .. " (installed " .. (mine or "?") .. ")")
  if last ~= short then
    run("notify-send -a HyprFM 'HyprFM update available' " ..
      q("Upstream is at " .. short .. ". Run: lua ~/Development/quickshell/hyprfm/update.lua"))
    f = io.open(stamp, "w")
    if f then f:write(short, "\n"); f:close() end
  end
  return 0
end

local function update()
  print("== TK421-Folders icon theme")
  if not run("lua " .. q(root .. "/folder-icons/build.lua")) then
    io.stderr:write("icon theme build failed\n")
    return 1
  end
  print("== " .. PKG .. ": build and install (asks for sudo)")
  local env = "BUILDDIR=" .. q(build .. "/work") .. " SRCDEST=" .. q(build .. "/sources") .. " PKGDEST=" .. q(build .. "/pkg")
  run("mkdir -p " .. q(build .. "/work") .. " " .. q(build .. "/sources") .. " " .. q(build .. "/pkg"))
  if not run("cd " .. q(here) .. " && " .. env .. " makepkg --syncdeps --rmdeps --install --clean --cleanbuild") then
    io.stderr:write([[

HyprFM was NOT updated: the build failed or was cancelled; the installed version is untouched.
If prepare() failed at "git apply", upstream changed the sidebar: refresh hyprfm/sidebar-theme-icons.patch.
]])
    return 1
  end
  os.remove(build .. "/notified")
  print("Done. Restart HyprFM to use the new build.")
  return 0
end

if arg[1] == "--check" then os.exit(check()) end
if arg[1] and arg[1] ~= "" then
  io.stderr:write("usage: lua hyprfm/update.lua [--check]\n")
  os.exit(2)
end
os.exit(update())
