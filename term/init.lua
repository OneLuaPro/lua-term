-- Copyright (c) 2009 Rob Hoelz <rob@hoelzro.net>
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.

do -- set console to utf-8 and enable ANSI escape sequences on Windows
  local ok, sys = pcall(require, "system")
  if ok and sys.setconsoleflags and sys.windows then
    sys.setconsoleoutputcp(sys.CODEPAGE_UTF8)
    for _, file in ipairs { io.stdout, io.stderr } do
      -- isatty() is also true for the device NUL, which has no console flags.
      -- getconsoleflags() returns nil then.
      local flags = io.type(file) == 'file' and sys.isatty(file)
                    and sys.getconsoleflags(file)
      if flags then
        sys.setconsoleflags(file, flags + sys.COF_VIRTUAL_TERMINAL_PROCESSING)
      end
    end
  end
end

local term    = require 'term.core'
local sformat = string.format
local iotype  = io.type
local stdout  = io.stdout

function term.maketermfunc(sequence_fmt)
  sequence_fmt = '\027[' .. sequence_fmt

  return function(handle, ...)
    -- A closed file is a handle, too: write() raises the error for it.
    if iotype(handle) then
      return handle:write(sformat(sequence_fmt, ...))
    end

    return stdout:write(sformat(sequence_fmt, handle, ...))
  end
end

term.colors = require 'term.colors'
term.cursor = require 'term.cursor'

term.clear    = term.maketermfunc '2J'
term.cleareol = term.maketermfunc 'K'
term.clearend = term.maketermfunc 'J'

term.maketermfunc = nil

return term
