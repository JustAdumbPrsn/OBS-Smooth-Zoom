obslua = {
    obs_get_version_string = function()
        return "32.1.2"
    end
}

dofile("OBS-Smooth-Zoom.lua")

local ffi = require("ffi")
assert(ffi.os == "Windows", "Win32 monitor test requires Windows")

-- Obtain a real monitor_id exactly as OBS does, then require the script's
-- matcher to resolve it back to the same virtual-desktop monitor rectangle.
local selected_id = nil
local callback = ffi.cast("MONITORENUMPROC_SCRIPT", function(handle, _, _, _)
    local monitor = ffi.new("MONITORINFOEXA_SCRIPT")
    monitor.cbSize = ffi.sizeof("MONITORINFOEXA_SCRIPT")
    if ffi.C.GetMonitorInfoA(handle, monitor) ~= 0 then
        local device = ffi.new("DISPLAY_DEVICEA_SCRIPT")
        device.cb = ffi.sizeof("DISPLAY_DEVICEA_SCRIPT")
        if ffi.C.EnumDisplayDevicesA(ffi.string(monitor.szDevice), 0, device, 1) ~= 0 then
            selected_id = ffi.string(device.DeviceID)
            return 0
        end
    end
    return 1
end)

ffi.C.EnumDisplayMonitors(nil, nil, callback, 0)
callback:free()

assert(selected_id ~= nil, "could not obtain a Win32 display device path")
local geometry = assert(get_windows_monitor_geometry(selected_id),
    "script could not match the OBS-style display device path")
assert(geometry.right > geometry.left, "monitor width must be positive")
assert(geometry.bottom > geometry.top, "monitor height must be positive")

print(string.format("Win32 monitor mapping test passed (%d,%d %dx%d, dpi=%dx%d)",
    geometry.left, geometry.top, geometry.right - geometry.left, geometry.bottom - geometry.top,
    geometry.dpi_x or 0, geometry.dpi_y or 0))
