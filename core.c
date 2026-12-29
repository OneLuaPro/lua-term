#define _POSIX_C_SOURCE 200112L

#include <lua.h>
#include <lauxlib.h>
#include <lualib.h>

#ifdef _WIN32
# include <io.h>
# define isatty _isatty
# define fileno _fileno
#else
# ifndef _MSC_VER
#  include <unistd.h>
# endif
#endif

static int
lua_isatty(lua_State *L)
{
    int fd;
#if LUA_VERSION_NUM == 501
    /* Lua 5.1 and LuaJIT: the FILE pointer of a closed file is NULL */
    FILE *file = *(FILE **) luaL_checkudata(L, 1, LUA_FILEHANDLE);
    int closed = (file == NULL);
#else
    /* Lua 5.2+: 'closef' of a closed file is NULL, the FILE pointer is stale */
    luaL_Stream *stream = (luaL_Stream *) luaL_checkudata(L, 1, LUA_FILEHANDLE);
    FILE *file = stream->f;
    int closed = (stream->closef == NULL);
#endif

    /* Without this check Windows ends the process: isatty(-1) is an invalid
       parameter for the C runtime, which pcall cannot catch. */
    if (closed) {
        return luaL_error(L, "attempt to use a closed file");
    }

    fd = fileno(file);
#if defined(_MSC_VER) && !defined(_DLL)
    /* Static C runtime (/MT): this module has its own table of open files, only
       the descriptors 0-2 are the same as in Lua. Looking up any other one gives
       a wrong result, or ends the process beyond the end of the table. */
    if (fd > 2) {
        lua_pushboolean(L, 0);
        return 1;
    }
#endif

    lua_pushboolean(L, isatty(fd));
    return 1;
}

LUALIB_API int
luaopen_term_core(lua_State *L)
{
    lua_newtable(L);
    lua_pushstring(L, "lua-term 0.8");
    lua_setfield(L, -2, "_VERSION");
    lua_pushcfunction(L, lua_isatty);
    lua_setfield(L, -2, "isatty");

    return 1;
}
