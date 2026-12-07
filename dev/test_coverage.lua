-- Which of the mod's lines and functions do the tests run? Runs every test in tests/ with a hook
-- that notes each line reached and each function called, and prints, for init.lua, settings.lua
-- and every .lua file under files/: lines the game could run, lines reached, functions, functions called;
-- then the functions never called and the lines never reached.
--
-- A line counts as reached if any part of it ran: `if a then b end` on one line is reached even
-- if b never ran. dev/test_mutants.py asks the harder question, whether the tests notice a change.
--
-- Usage (from the mod folder): luajit dev/test_coverage.lua
--        (luajit dev/test_coverage.lua --one <test>: what the report runs for each test)

local function norm(src) return (src:gsub("^@", ""):gsub("^%./", ""):gsub("\\", "/")) end

if arg[1] == "--one" then
  -- one test, under the hook; what it reached is printed after the line "--reached--"
  jit.off()
  local lines, funcs = {}, {}
  debug.sethook(function(event, line)
    local info = debug.getinfo(2, "S")
    if info.what == "C" then return end
    local t = event == "line" and lines or funcs
    local of = t[info.source]
    if not of then of = {}; t[info.source] = of end
    of[event == "line" and line or info.linedefined] = true
  end, "lc")
  local test = arg[2]
  arg = { [0] = test }
  local ok, err = pcall(dofile, test)
  debug.sethook()
  io.write("\n--reached--\n", ok and "OK" or ("ERR " .. tostring(err):gsub("\n", " ")), "\n")
  for src, t in pairs(lines) do for l in pairs(t) do io.write("L\t", norm(src), "\t", l, "\n") end end
  for src, t in pairs(funcs) do for l in pairs(t) do io.write("F\t", norm(src), "\t", l, "\n") end end
  return
end

if not io.open("tests/support/stubs.lua") then
  print("Run this from the mod folder: luajit dev/test_coverage.lua")
  os.exit(1)
end

local windows = package.config:sub(1, 1) == "\\"
-- the names in a folder: its .lua files, or its folders
local function names_in(dir, folders)
  local cmd
  if windows then cmd = 'dir /b ' .. (folders and '/ad' or '/a-d') .. ' "' .. dir:gsub("/", "\\") .. '" 2>nul'
  else cmd = 'ls -p "' .. dir .. '" | grep ' .. (folders and '' or '-v ') .. '/$' end
  local names = {}
  local p = io.popen(cmd)
  for name in p:lines() do
    name = name:gsub("/$", "")
    if folders or name:match("%.lua$") then names[#names + 1] = dir .. "/" .. name end
  end
  p:close()
  table.sort(names)
  return names
end
-- the .lua files directly in a folder
local function list(dir) return names_in(dir, false) end
-- and those in its folders too, however deep: a folder's own files first
local function list_all(dir, into)
  into = into or {}
  for _, f in ipairs(list(dir)) do into[#into + 1] = f end
  for _, d in ipairs(names_in(dir, true)) do list_all(d, into) end
  return into
end

-- every test, each in a LuaJIT of its own, as tests/run_tests.sh runs them
local hit_lines, hit_funcs = {}, {}
local tests = list("tests")
for _, test in ipairs(tests) do
  local p = io.popen('luajit dev/test_coverage.lua --one "' .. test .. '" 2>&1')
  local reached = false
  for line in p:lines() do
    if reached == true then
      reached = 1
      if not line:match("^OK") then print("fails under the hook: " .. test .. ": " .. line) end
    elseif reached then
      local kind, src, l = line:match("^(%a)\t([^\t]+)\t(%d+)$")
      if kind then
        local t = kind == "L" and hit_lines or hit_funcs
        t[src] = t[src] or {}
        t[src][tonumber(l)] = true
      end
    elseif line == "--reached--" then
      reached = true
    end
  end
  p:close()
  if not reached then print("gave nothing: " .. test) end
end

-- the lines the game could run, and the functions, from each file's bytecode
local jutil = require("jit.util")
local function walk(f, lines, funcs, top)
  local info = jutil.funcinfo(f)
  if not top then funcs[#funcs + 1] = { info.linedefined, info.lastlinedefined } end
  for pc = 1, info.bytecodes - 1 do
    local l = jutil.funcinfo(f, pc).currentline
    if l and l > 0 then lines[l] = true end
  end
  for i = -1, -info.gcconsts, -1 do
    local k = jutil.funck(f, i)
    if type(k) == "proto" then walk(k, lines, funcs, false) end
  end
end

local files = { "init.lua", "settings.lua" }
for _, f in ipairs(list_all("files")) do files[#files + 1] = f end

local total = { 0, 0, 0, 0 }
local detail = {}
print(string.format("%d tests\n\n%-32s %6s %7s %5s   %5s %6s", #tests, "file", "lines", "reached", "", "funcs", "called"))
for _, path in ipairs(files) do
  local lines, funcs = {}, {}
  walk(assert(loadfile(path)), lines, funcs, true)
  local text = {}
  for s in io.lines(path) do text[#text + 1] = s end
  local hl, hf = hit_lines[path] or {}, hit_funcs[path] or {}
  local n, h, missed = 0, 0, {}
  for l in pairs(lines) do
    n = n + 1
    if hl[l] then h = h + 1 else missed[#missed + 1] = l end
  end
  table.sort(missed)
  table.sort(funcs, function(a, b) return a[1] < b[1] end)
  local called, uncalled = 0, {}
  for _, fr in ipairs(funcs) do
    if hf[fr[1]] then called = called + 1 else uncalled[#uncalled + 1] = fr end
  end
  print(string.format("%-32s %6d %7d %4.0f%%   %5d %6d", path, n, h, n > 0 and 100 * h / n or 100, #funcs, called))
  total[1], total[2], total[3], total[4] = total[1] + n, total[2] + h, total[3] + #funcs, total[4] + called
  detail[#detail + 1] = { path = path, missed = missed, uncalled = uncalled, text = text }
end
print(string.format("%-32s %6d %7d %4.0f%%   %5d %6d", "all", total[1], total[2], 100 * total[2] / total[1], total[3], total[4]))

print("\nFunctions never called:")
for _, d in ipairs(detail) do
  for _, fr in ipairs(d.uncalled) do
    print(string.format("  %s:%d  %s", d.path, fr[1], (d.text[fr[1]] or ""):gsub("^%s+", ""):sub(1, 100)))
  end
end
print("\nLines never reached (runs of them, with the first line's text):")
for _, d in ipairs(detail) do
  local i = 1
  while i <= #d.missed do
    local a = d.missed[i]
    local b = a
    while d.missed[i + 1] and d.missed[i + 1] <= b + 2 do i = i + 1; b = d.missed[i] end
    print(string.format("  %s:%d%s  %s", d.path, a, b > a and ("-" .. b) or "", (d.text[a] or ""):gsub("^%s+", ""):sub(1, 100)))
    i = i + 1
  end
end
