# lua-term

`lua-term` writes in color, clears the screen and moves the cursor in a terminal window. It works with every terminal that understands ANSI escape sequences: all common ones on Linux, and the console of Windows 10 and later. The version for Windows is part of [OneLuaPro](https://github.com/OneLuaPro).

```lua
local term = require "term"
local colors = term.colors

print(colors.green "passed")
print(colors.bright .. colors.red .. "failed" .. colors.reset)
```

## Colors

`term.colors` contains these values, `require "term.colors"` returns the same table:

| Foreground | Background  |
| ---------- | ----------- |
| `black`    | `onblack`   |
| `red`      | `onred`     |
| `green`    | `ongreen`   |
| `yellow`   | `onyellow`  |
| `blue`     | `onblue`    |
| `magenta`  | `onmagenta` |
| `cyan`     | `oncyan`    |
| `white`    | `onwhite`   |

| Attribute                   | Meaning                                       |
| --------------------------- | --------------------------------------------- |
| `reset`, `clear`, `default` | back to normal text, all three mean the same  |
| `bright`                    | bold or brighter                              |
| `dim`                       | darker                                        |
| `underscore`                | underlined                                    |
| `blink`                     | blinking                                      |
| `reverse`                   | foreground and background exchanged           |
| `hidden`                    | invisible                                     |

The terminal decides how a color looks. Some terminals do not show every attribute.

### Colors as functions

A color can be called with a text. It returns the text in this color, followed by `reset`:

```lua
print(colors.red "stop" .. " or " .. colors.green "go")
```

### Colors as strings

A color can also be joined with other strings. It then applies until the next `reset`, even after the end of the script. This is the way to combine several colors and attributes:

```lua
print(colors.black .. colors.onyellow .. " warning " .. colors.reset)
```

`print` also accepts a color as an argument of its own. `io.write` does not, there the color must be joined with a string:

```lua
print(colors.red, "with tabs in between", colors.reset)
io.write(colors.red .. "without tabs" .. colors.reset .. "\n")
```

## Clearing the screen

The functions for the screen and the cursor write to `io.stdout`. To write to another file, for example `io.stderr`, pass it as first argument.

### term.clear([file])

Clears the whole window. The cursor stays where it is, [term.cursor.jump](#termcursorjumpfile-row-column) moves it to the upper left corner:

```lua
term.clear()
term.cursor.jump(1, 1)
```

### term.cleareol([file])

Clears from the cursor to the end of the line.

### term.clearend([file])

Clears from the cursor to the end of the window.

## Moving the cursor

### term.cursor.jump([file,] row, column)

Moves the cursor to a row and a column. The upper left corner is row 1, column 1.

```lua
term.cursor.jump(5, 20)             -- row 5, column 20
term.cursor.jump(io.stderr, 5, 20)  -- the same with another file
```

`term.cursor["goto"]` is the older name of the same function. It needs the brackets, because `goto` is a reserved word since Lua 5.2.

### term.cursor.goup([file,] rows)

Moves the cursor up. The number is required here and in the next three functions. It is an integer from 1 on.

### term.cursor.godown([file,] rows)

Moves the cursor down.

### term.cursor.goright([file,] columns)

Moves the cursor to the right.

### term.cursor.goleft([file,] columns)

Moves the cursor to the left.

### term.cursor.save([file])

Stores the position of the cursor. The terminal keeps one position only.

### term.cursor.restore([file])

Moves the cursor back to the stored position.

## Terminal or file

### term.isatty(file)

Returns `true` if the file is a terminal, otherwise `false`. This is useful because `lua-term` always writes its escape sequences, also when the output of the script goes to a file. There they appear as characters such as `[31m`:

```lua
local function red(text)
   return term.isatty(io.stdout) and colors.red(text) or text
end

print(red "only colored in a terminal")
```

- On Windows, the answer is also `true` for the device `NUL`.
- `lua-term` recognizes only `io.stdin`, `io.stdout` and `io.stderr` as a terminal in OneLuaPro. All other files return `false`.
- The author of `lua-term` recommends the function `isatty` of [LuaSystem](https://github.com/lunarmodules/luasystem) for new scripts. It gives the same answers and is part of OneLuaPro, too.

### term._VERSION

The version of the module as text, for example `lua-term 0.8`.

## Examples

A progress display that stays in one line. `flush` is necessary because the line does not end:

```lua
local term = require "term"
local lsleep = require "lsleep"

for percent = 0, 100, 10 do
   io.write("\r", percent, " %")
   term.cleareol()
   io.stdout:flush()
   lsleep.sleep(0.2)
end
print()
```

Several lines that are overwritten together:

```lua
local term = require "term"
local lsleep = require "lsleep"

local tasks = {"read", "compute", "write"}
for step = 0, #tasks do
   if step > 0 then
      term.cursor.goup(#tasks)
   end
   for i, task in ipairs(tasks) do
      term.cleareol()
      print(task, i <= step and term.colors.green "done" or "waiting")
   end
   lsleep.sleep(0.5)
end
```

## Points to note

- `require "term"` prepares the console on Windows. It uses [LuaSystem](https://github.com/lunarmodules/luasystem) to switch on the escape sequences and to set the output to UTF-8. Without LuaSystem, for example outside of OneLuaPro, the script has to do this itself.
- `require "term.colors"` alone does not prepare the console.
- The console of Windows 7 does not know escape sequences. They appear as characters there.
- A closed file and a missing number are mistakes in the script and raise a Lua error.

## Differences to the original

This is a fork of [hoelzro/lua-term](https://github.com/hoelzro/lua-term) 0.8 for [OneLuaPro](https://github.com/OneLuaPro). It has the same functions and these corrections:

- `term.isatty` no longer ends the program without a message if the file is closed or if about 60 files are open.
- `require "term"` works on Windows if the output goes to `NUL`.
- `term.clear` and the other functions raise an error for a closed file. They wrote to the screen before.
- `io.stdout` can be replaced by an object with a method `write`, before `lua-term` is loaded. This was an endless loop.

## Tests

The [repository](https://github.com/OneLuaPro/lua-term) contains `test/regression.lua`:

```
lua test/regression.lua
```

## License

`lua-term` is covered by the [MIT license](https://github.com/OneLuaPro/lua-term/blob/master/COPYING).
