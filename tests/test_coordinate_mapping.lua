package.preload["ffi"] = function()
    -- Coordinate math is platform-independent; Win32 enumeration is tested in OBS.
    return { os = "Test" }
end

obslua = {
    obs_get_version_string = function()
        return "32.1.2"
    end
}

dofile("OBS-Smooth-Zoom.lua")

local function assert_close(actual, expected, label)
    if math.abs(actual - expected) > 0.000001 then
        error(string.format("%s: expected %.6f, got %.6f", label, expected, actual))
    end
end

local function make_zoom(width, height, crop_x, crop_y)
    return {
        source_size = { width = width, height = height },
        source_crop_filter = { x = crop_x or 0, y = crop_y or 0 },
        zoom_to = 2
    }
end

local cases = {
    {
        name = "single monitor",
        monitor = { x = 0, y = 0, scale_x = 1, scale_y = 1 },
        mouse = { x = 960, y = 540 },
        zoom = make_zoom(1920, 1080),
        expected = { x = 480, y = 270 }
    },
    {
        name = "secondary monitor right with different resolution",
        monitor = { x = 1920, y = 0, scale_x = 1, scale_y = 1 },
        mouse = { x = 3200, y = 720 },
        zoom = make_zoom(2560, 1440),
        expected = { x = 640, y = 360 }
    },
    {
        name = "secondary monitor left with negative X",
        monitor = { x = -2560, y = 0, scale_x = 1, scale_y = 1 },
        mouse = { x = -1280, y = 720 },
        zoom = make_zoom(2560, 1440),
        expected = { x = 640, y = 360 }
    },
    {
        name = "secondary monitor above with negative Y",
        monitor = { x = 0, y = -1200, scale_x = 1, scale_y = 1 },
        mouse = { x = 960, y = -600 },
        zoom = make_zoom(1920, 1200),
        expected = { x = 480, y = 300 }
    },
    {
        name = "mixed DPI coordinate span to OBS source pixels",
        monitor = { x = -1536, y = 0, scale_x = 1.25, scale_y = 1.25 },
        mouse = { x = -768, y = 432 },
        zoom = make_zoom(1920, 1080),
        expected = { x = 480, y = 270 }
    }
}

for _, case in ipairs(cases) do
    local original_x = case.mouse.x
    local original_y = case.mouse.y
    local result = calculate_target_position(case.zoom, case.mouse, case.monitor)
    assert_close(result.crop.x, case.expected.x, case.name .. " crop X")
    assert_close(result.crop.y, case.expected.y, case.name .. " crop Y")

    -- Repeated target calculations must not convert the smoothing state in-place.
    calculate_target_position(case.zoom, case.mouse, case.monitor)
    assert_close(case.mouse.x, original_x, case.name .. " input X mutation")
    assert_close(case.mouse.y, original_y, case.name .. " input Y mutation")
end

-- Crop offsets are source-pixel values, so scale must be applied before crop.
local crop_order = calculate_target_position(
    make_zoom(1920, 1080, 100, 50),
    { x = 400, y = 200 },
    { x = 0, y = 0, scale_x = 1.25, scale_y = 1.25 })
assert_close(crop_order.raw_center.x, 400, "scale before crop X")
assert_close(crop_order.raw_center.y, 200, "scale before crop Y")

print(string.format("coordinate mapping tests passed (%d layouts + crop order)", #cases))
