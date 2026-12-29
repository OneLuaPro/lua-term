-- Regression tests of lua-term. Run them with the Lua that has lua-term
-- installed:
--
--   lua test/regression.lua
--
-- Each test runs in a process of its own, because some of the bugs ended or
-- blocked the whole process.

local windows = package.config:sub(1, 1) == '\\'
local null = windows and 'NUL' or '/dev/null'

-- What term writes when fn is called with a file, as a string
local function written(fn, ...)
  local file = assert(io.tmpfile())
  fn(file, ...)
  file:seek('set')
  local text = file:read('*a')
  file:close()
  return text
end

local function equal(got, expected, name)
  if got ~= expected then
    error(('%s: got %q, expected %q'):format(name, tostring(got),
                                             tostring(expected)), 0)
  end
end

local function closedFile()
  local file = assert(io.open(null))
  file:close()
  return file
end

-- name, output redirection of the process, function
local tests = {
  {'isatty with a closed file', '', function()
    local ok, message = pcall(require('term').isatty, closedFile())
    equal(ok, false, 'pcall')
    assert(message:find('closed file', 1, true), message)
  end},

  {'isatty with many open files', '', function()
    local term = require 'term'
    local files = {}
    for i = 1, 400 do
      files[i] = assert(io.open(arg[0]))
      equal(term.isatty(files[i]), false, 'file ' .. i)
    end
  end},

  {'stdout is ' .. null, '>' .. null, function() require 'term' end},

  {'stderr is ' .. null, '2>' .. null, function() require 'term' end},

  {'clear with a closed file', '', function()
    local ok, message = pcall(require('term').clear, closedFile())
    equal(ok, false, 'pcall')
    assert(message:find('closed file', 1, true), message)
  end},

  {'io.stdout replaced by an object', '', function()
    local text = {}
    io.stdout = {write = function(_, s) text[#text + 1] = s end}
    local term = require 'term'
    -- This was an endless loop.
    debug.sethook(function() error('endless loop', 0) end, '', 100000)
    term.clear()
    term.cursor.jump(2, 3)
    debug.sethook()
    equal(table.concat(text), '\27[2J\27[2;3H', 'text')
  end},

  {'escape sequences', '', function()
    local term = require 'term'
    local cursor = term.cursor
    equal(written(term.clear), '\27[2J', 'clear')
    equal(written(term.cleareol), '\27[K', 'cleareol')
    equal(written(term.clearend), '\27[J', 'clearend')
    equal(written(cursor.jump, 5, 7), '\27[5;7H', 'jump')
    equal(written(cursor['goto'], 5, 7), '\27[5;7H', 'goto')
    equal(written(cursor.goup, 2), '\27[2A', 'goup')
    equal(written(cursor.godown, 2), '\27[2B', 'godown')
    equal(written(cursor.goright, 2), '\27[2C', 'goright')
    equal(written(cursor.goleft, 2), '\27[2D', 'goleft')
    equal(written(cursor.save), '\27[s', 'save')
    equal(written(cursor.restore), '\27[u', 'restore')
    equal(term.colors.red 'x', '\27[31mx\27[0m', 'red')
    equal(term.colors.onblue .. 'x', '\27[44mx', 'onblue')
  end},

  {'README.md describes everything', '', function()
    local term = require 'term'
    local folder = arg[0]:match '^(.*[/\\])' or ''
    local file = assert(io.open(folder .. '../README.md'))
    local manual = file:read('*a')
    file:close()
    local function check(text)
      assert(manual:find(text, 1, true), text .. ' is missing')
    end
    for name, value in pairs(term) do
      if type(value) == 'function' then
        check('\n### term.' .. name .. '(')
      end
    end
    for name in pairs(term.cursor) do
      check(name == 'goto' and '`term.cursor["goto"]`'
              or '\n### term.cursor.' .. name .. '(')
    end
    for name in pairs(term.colors) do
      check('`' .. name .. '`')
    end
    check('`' .. term._VERSION .. '`')
  end},
}

-- Process of a single test
if arg[1] then
  local ok, message = pcall(tests[tonumber(arg[1])][3])
  if not ok then
    io.stderr:write('  ', tostring(message), '\n')
  end
  os.exit(ok and 0 or 1)
end

local failed = 0
for i, test in ipairs(tests) do
  local command = ('"%s" "%s" %d %s'):format(arg[-1], arg[0], i, test[2])
  if windows then
    command = '"' .. command .. '"'
  end
  local ok, _, code = os.execute(command)
  if type(ok) == 'number' then -- Lua 5.1
    ok, code = ok == 0, ok
  end
  if not ok then
    failed = failed + 1
  end
  print(('%s  %s%s'):format(ok and 'ok    ' or 'FAILED', test[1],
                            ok and '' or (' (exit code %d)'):format(code)))
end
print(('%d tests, %d failed'):format(#tests, failed))
os.exit(failed == 0 and 0 or 1)
