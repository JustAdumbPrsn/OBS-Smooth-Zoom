#requires -Version 5.1

$ErrorActionPreference = 'Stop'
$luaDll = 'C:\Program Files\obs-studio\bin\64bit\lua51.dll'
if (-not (Test-Path -LiteralPath $luaDll)) {
    throw "OBS Lua runtime not found at $luaDll"
}

if (-not ('Lua51CoordinateTestHost' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class Lua51CoordinateTestHost
{
    private const string LuaDll = @"C:\Program Files\obs-studio\bin\64bit\lua51.dll";

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr luaL_newstate();

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl)]
    private static extern void luaL_openlibs(IntPtr state);

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl, CharSet = CharSet.Ansi)]
    private static extern int luaL_loadfile(IntPtr state, string path);

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl)]
    private static extern int lua_pcall(IntPtr state, int args, int results, int errorFunction);

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl)]
    private static extern IntPtr lua_tolstring(IntPtr state, int index, IntPtr length);

    [DllImport(LuaDll, CallingConvention = CallingConvention.Cdecl)]
    private static extern void lua_close(IntPtr state);

    public static void Run(string path)
    {
        IntPtr state = luaL_newstate();
        if (state == IntPtr.Zero)
            throw new InvalidOperationException("luaL_newstate failed");

        try {
            luaL_openlibs(state);
            int result = luaL_loadfile(state, path);
            if (result == 0)
                result = lua_pcall(state, 0, -1, 0);
            if (result != 0) {
                IntPtr message = lua_tolstring(state, -1, IntPtr.Zero);
                throw new InvalidOperationException(
                    message == IntPtr.Zero ? "Unknown Lua error" : Marshal.PtrToStringAnsi(message));
            }
        }
        finally {
            lua_close(state);
        }
    }
}
'@
}

$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    [Lua51CoordinateTestHost]::Run((Join-Path $PSScriptRoot 'test_coordinate_mapping.lua'))
    [Lua51CoordinateTestHost]::Run((Join-Path $PSScriptRoot 'test_win32_monitor_mapping.lua'))
}
finally {
    Pop-Location
}
