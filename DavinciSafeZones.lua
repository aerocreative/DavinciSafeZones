-- DavinciSafeZones: shows what social apps put on top of a vertical video.
-- The pictures float over the viewer in their own windows. They are never on the
-- timeline, so they can't end up in an export.

local ui = fusion.UIManager
local disp = bmd.UIDispatcher(ui)

local PANEL = "com.aerocreative.DavinciSafeZones"
local MAC = not os.getenv("PROGRAMDATA")
local FOLDER = MAC and "/Library/Application Support/Blackmagic Design/DaVinci Resolve/DavinciSafeZones/"
    or os.getenv("PROGRAMDATA") .. "/Blackmagic Design/DaVinci Resolve/Support/DavinciSafeZones/"
local SETTINGS = MAC and os.getenv("HOME") .. "/Library/Preferences/com.aerocreative.DavinciSafeZones.txt"
    or FOLDER .. "settings.txt"
local APPS = { { "tiktok", "TikTok" }, { "reels", "Instagram Reels" }, { "shorts", "YouTube Shorts" } }

-- What Resolve calls its viewer on each page. Media is left out because it shows source clips.
local VIEWERS = {
    edit = "UiPlayerViewerWidget", cut = "UiPlayerViewerWidget", fairlight = "UiPlayerViewerWidget",
    color = "UiMainViewer", deliver = "UiMainViewer", fusion = "Fusion::GLView",
}

local open_panel = ui:FindWindow(PANEL)
if open_panel then
    open_panel:Show()
    open_panel:Raise()
    return
end

-- Each Resolve page has its viewer in a different place, so each keeps its own spot.
local spots, shown, snap = {}, {}, true
local corner -- where you left the panel, on Windows

local function LoadSettings()
    local file = io.open(SETTINGS, "r")
    if not file then return end
    for line in file:lines() do
        local page, x, y, w, h = line:match("^spot (%w+) (-?%d+) (-?%d+) (%d+) (%d+)$")
        if page then
            spots[page] = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
        end
        local app = line:match("^show (%w+)$")
        if app then shown[app] = true end
        if line == "snap off" then snap = false end
        local left, top = line:match("^panel (-?%d+) (-?%d+)$")
        if left then corner = { tonumber(left), tonumber(top) } end
    end
    file:close()
end

local function SaveSettings()
    local file = io.open(SETTINGS, "w")
    if not file then return false end
    for page, s in pairs(spots) do
        file:write(string.format("spot %s %d %d %d %d\n", page, s.x, s.y, s.w, s.h))
    end
    for _, app in ipairs(APPS) do
        if shown[app[1]] then file:write("show " .. app[1] .. "\n") end
    end
    if not snap then file:write("snap off\n") end
    if corner then file:write(string.format("panel %d %d\n", corner[1], corner[2])) end
    file:close()
    return true
end

local function Round(n) return math.floor(n + 0.5) end

-- The largest 9:16 frame in the middle of the spot, so 16:9 timelines show the vertical crop.
local function Frame(spot)
    local w = Round(math.min(spot.w, spot.h * 9 / 16))
    local h = Round(w * 16 / 9)
    return Round(spot.x + (spot.w - w) / 2), Round(spot.y + (spot.h - h) / 2), w, h
end

LoadSettings()
-- Resolve hides its viewer from macOS Accessibility, so on a Mac you line the overlay up yourself.
if MAC then snap = false end

local overlays = {}
for _, app in ipairs(APPS) do
    local win = disp:AddWindow({
        ID = PANEL .. "." .. app[1],
        WindowTitle = "DavinciSafeZones " .. app[2],
        Geometry = { 0, 0, 270, 480 },
        Margin = 0,
        Spacing = 0,
        WindowFlags = {
            Window = true, Tool = true, FramelessWindowHint = true,
            WindowStaysOnTopHint = true, WindowTransparentForInput = true,
        },
        ui:Label({ ID = "Picture", MinimumSize = { 1, 1 } }),
    })
    win:SetAttribute("WA_TranslucentBackground", true)
    win:SetAttribute("WA_TransparentForMouseEvents", true)
    win:SetAttribute("WA_ShowWithoutActivating", true)
    win:SetAttribute("WA_MacAlwaysShowToolWindow", true) -- or it hides when you click in Resolve
    overlays[app[1]] = win
end

local rows = { Spacing = 8 }
for _, app in ipairs(APPS) do
    rows[#rows + 1] = ui:CheckBox({ ID = app[1], Text = app[2], Checked = shown[app[1]] or false, Weight = 0 })
end
if not MAC then
    rows[#rows + 1] = ui:CheckBox({ ID = "Snap", Text = "Snap to the viewer", Checked = snap, Weight = 0 })
end
rows[#rows + 1] = ui:Button({ ID = "LineUp", Text = "Line up with the viewer", Enabled = not snap, Weight = 0 })
rows[#rows + 1] = ui:Label({ ID = "Status", WordWrap = true, Alignment = { AlignTop = true }, Weight = 1 })

local panel = disp:AddWindow({
    ID = PANEL,
    WindowTitle = "DavinciSafeZones",
    Geometry = { 100, 100, 260, 250 },
    WindowFlags = { Window = true, WindowStaysOnTopHint = true },
    ui:VGroup(rows),
})
local items = panel:GetItems()

local framer = disp:AddWindow({
    ID = PANEL .. ".framer",
    WindowTitle = "Cover the picture with this window",
    Geometry = { 300, 200, 270, 480 },
    Margin = 0,
    WindowFlags = { Window = true, WindowStaysOnTopHint = true },
    WindowOpacity = 0.6,
    ui:VGroup({
        ui:Label({
            Text = "Move and resize this window until it covers the picture in the viewer, then click Done in the panel.",
            WordWrap = true, Alignment = { AlignCenter = true }, MinimumSize = { 1, 1 },
        }),
    }),
})

-- Resolve's scripting can't say where the viewer is, but Windows UI Automation can.
-- The numbers passed to Call are positions in the IUIAutomation interfaces.
local has_ffi, ffi = pcall(require, "ffi")
local user32, shcore, dwmapi, uia, main, panel_window
local cf, cg
local conditions, types = {}, {}

-- LuaJIT never frees a parsed signature and stops after about 16,000, so each is parsed once.
local function Call(object, slot, signature, ...)
    types[signature] = types[signature] or ffi.typeof(signature)
    return ffi.cast(types[signature], ffi.cast("DSZ_Object*", object).methods[slot])(object, ...)
end

local function Release(object) Call(object, 2, "unsigned (*)(void*)") end

-- ffi.gc releases the object if an error skips the Drop.
local function Own(out)
    if out[0] == nil then error("nothing returned") end
    return ffi.gc(out[0], Release)
end

local function Drop(object)
    if object then Release(ffi.gc(object, nil)) end
end

local function Check(result)
    if result < 0 then error("UI Automation error " .. result) end
end

local function StartAutomation()
    ffi.cdef([[
        typedef struct { long left, top, right, bottom; } DSZ_Rect;
        typedef struct { unsigned long size; DSZ_Rect monitor, work; unsigned long flags; } DSZ_Monitor;
        typedef struct { void** methods; } DSZ_Object;
        typedef struct { unsigned short type, a, b, c; void* value; void* unused; } DSZ_Variant;
        typedef struct { unsigned int a; unsigned short b, c; unsigned char d[8]; } DSZ_Guid;
        int CoInitializeEx(void*, unsigned int);
        int CoCreateInstance(const DSZ_Guid*, void*, unsigned int, const DSZ_Guid*, void**);
        void* SysAllocString(const wchar_t*);
        void SysFreeString(void*);
        unsigned int SysStringLen(void*);
        void* FindWindowExA(void*, void*, const char*, const char*);
        void* GetAncestor(void*, unsigned int);
        void* GetWindow(void*, unsigned int);
        void* GetForegroundWindow();
        unsigned long GetWindowThreadProcessId(void*, unsigned long*);
        int IsWindow(void*);
        int IsIconic(void*);
        int IsWindowVisible(void*);
        long GetWindowLongA(void*, int);
        int GetWindowRect(void*, DSZ_Rect*);
        int SetWindowPos(void*, void*, int, int, int, int, unsigned int);
        int DwmGetWindowAttribute(void*, unsigned int, int*, unsigned int);
        void* SetThreadDpiAwarenessContext(void*);
        void* MonitorFromRect(const DSZ_Rect*, unsigned long);
        int GetMonitorInfoA(void*, DSZ_Monitor*);
        int GetDpiForMonitor(void*, int, unsigned int*, unsigned int*);
        void* ShellExecuteA(void*, const char*, const char*, const char*, const char*, int);
    ]])
    user32, shcore, dwmapi = ffi.load("user32"), ffi.load("shcore"), ffi.load("dwmapi")
    local ole32 = ffi.load("ole32")
    user32.SetThreadDpiAwarenessContext(ffi.cast("void*", -4)) -- real pixels on every monitor
    ole32.CoInitializeEx(nil, 0)
    local class = ffi.new("DSZ_Guid", { 0xff48dba4, 0x60ef, 0x4201, { 0xaa, 0x87, 0x54, 0x10, 0x3e, 0xef, 0x59, 0x4e } })
    local interface = ffi.new("DSZ_Guid", { 0x30cbe57d, 0xd9d0, 0x452a, { 0xab, 0x13, 0x7a, 0xc5, 0xac, 0x48, 0x25, 0xee } })
    local out = ffi.new("void*[1]")
    Check(ole32.CoCreateInstance(class, nil, 1, interface, out))
    uia = Own(out)
end

local function StartMac()
    ffi.cdef([[
        const void* CGWindowListCopyWindowInfo(uint32_t, uint32_t);
        extern const void* const kCGWindowLayer;
        extern const void* const kCGWindowOwnerName;
        long CFArrayGetCount(const void*);
        const void* CFArrayGetValueAtIndex(const void*, long);
        const void* CFDictionaryGetValue(const void*, const void*);
        unsigned char CFNumberGetValue(const void*, long, void*);
        unsigned char CFStringGetCString(const void*, char*, long, uint32_t);
        void CFRelease(const void*);
    ]])
    local frameworks = "/System/Library/Frameworks/"
    cf = ffi.load(frameworks .. "CoreFoundation.framework/CoreFoundation")
    cg = ffi.load(frameworks .. "CoreGraphics.framework/CoreGraphics")
end

local function Condition(class)
    if not conditions[class] then
        local oleaut32 = ffi.load("oleaut32")
        local text = ffi.new("wchar_t[?]", #class + 1)
        for i = 1, #class do text[i - 1] = class:byte(i) end
        local variant, out = ffi.new("DSZ_Variant"), ffi.new("void*[1]")
        variant.type, variant.value = 8, oleaut32.SysAllocString(text)
        local result = Call(uia, 23, "int (*)(void*, int, DSZ_Variant*, void**)", 30012, variant, out)
        oleaut32.SysFreeString(variant.value)
        Check(result)
        conditions[class] = Own(out)
    end
    return conditions[class]
end

local function FindAll(root, class)
    local out, count, found = ffi.new("void*[1]"), ffi.new("int[1]"), {}
    Check(Call(root, 6, "int (*)(void*, int, void*, void**)", 4, Condition(class), out))
    local list = Own(out)
    Check(Call(list, 3, "int (*)(void*, int*)", count))
    for i = 0, count[0] - 1 do
        Check(Call(list, 4, "int (*)(void*, int, void**)", i, out))
        found[#found + 1] = Own(out)
    end
    Drop(list)
    return found
end

local function Rect(element)
    local rect, offscreen = ffi.new("DSZ_Rect"), ffi.new("int[1]")
    Check(Call(element, 43, "int (*)(void*, DSZ_Rect*)", rect))
    Check(Call(element, 38, "int (*)(void*, int*)", offscreen))
    if offscreen[0] ~= 0 or rect.right <= rect.left or rect.bottom <= rect.top then error("not on screen") end
    return rect
end

local function Percent(element)
    local out, text = ffi.new("void*[1]"), {}
    Check(Call(element, 23, "int (*)(void*, void**)", out))
    if out[0] == nil then return end
    local oleaut32, name = ffi.load("oleaut32"), ffi.cast("wchar_t*", out[0])
    for i = 0, math.min(oleaut32.SysStringLen(out[0]), 12) - 1 do
        text[#text + 1] = name[i] < 128 and string.char(name[i]) or "?"
    end
    oleaut32.SysFreeString(out[0])
    return tonumber(table.concat(text):match("^([%d.]+)%%$"))
end

-- The panel belongs to Resolve's main window. A folder with the same name open in Explorer doesn't.
local function MainWindow()
    if main and user32.IsWindow(main) ~= 0 then return main end
    main = nil
    local window = user32.FindWindowExA(nil, nil, nil, "DavinciSafeZones")
    while window ~= nil do
        if user32.GetWindow(window, 4) ~= nil then
            main, panel_window = user32.GetAncestor(window, 3), window
            return main
        end
        window = user32.FindWindowExA(nil, window, nil, "DavinciSafeZones")
    end
end

-- macOS lists every window from front to back. Layer 0 leaves out panels and overlays.
local function MacInFront()
    if not cg then return true end
    local list, front = cg.CGWindowListCopyWindowInfo(17, 0), nil
    if list == nil then return true end
    local layer, name = ffi.new("int[1]"), ffi.new("char[256]")
    for i = 0, tonumber(cf.CFArrayGetCount(list)) - 1 do
        local window = cf.CFArrayGetValueAtIndex(list, i)
        cf.CFNumberGetValue(cf.CFDictionaryGetValue(window, cg.kCGWindowLayer), 9, layer)
        local owner = cf.CFDictionaryGetValue(window, cg.kCGWindowOwnerName)
        if layer[0] == 0 and owner ~= nil and cf.CFStringGetCString(owner, name, 256, 0x08000100) ~= 0 then
            front = ffi.string(name)
            break
        end
    end
    cf.CFRelease(list)
    return front == nil or front:find("Resolve") ~= nil or front:find("[Ff]u[Ss]cript") ~= nil
end

local page, framing, unsaved = nil, false, false
local viewer, zoom, timeline, seen
local behind = false
local ticks, misses = 0, 0

local function Touch(a, b)
    return a.left < b.right and b.left < a.right and a.top < b.bottom and b.top < a.bottom
end

-- Windows hides some windows itself, such as those on another virtual desktop.
local function Cloaked(window)
    local cloaked = ffi.new("int[1]")
    return dwmapi.DwmGetWindowAttribute(window, 14, cloaked, 4) == 0 and cloaked[0] ~= 0
end

local function Over(window, area)
    local rect = ffi.new("DSZ_Rect")
    return user32.IsWindowVisible(window) ~= 0 and user32.GetWindowRect(window, rect) ~= 0 and Touch(rect, area)
end

-- Whether another program's window sits on this area.
local function Covers(window, resolve_id, area)
    local id = ffi.new("unsigned long[1]")
    user32.GetWindowThreadProcessId(window, id)
    return id[0] ~= resolve_id and Over(window, area)
        -- Skips see-through layers, such as those of screen recorders.
        and bit.band(user32.GetWindowLongA(window, -20), 0x08000020) == 0 and not Cloaked(window)
end

local function Covered(window, resolve_id)
    local ok, area = pcall(Rect, viewer)
    -- Windows leaves the Start menu out of its list, so the window in front is checked first.
    if not ok or Covers(user32.GetForegroundWindow(), resolve_id, area) then return true end
    for _ = 1, 1000 do -- windows can change places while this looks at them
        window = user32.GetWindow(window, 3) -- the next one up
        if window == nil then return false end
        if Covers(window, resolve_id, area) then return true end
    end
    return true
end

local function InSight()
    if MAC then return MacInFront() end
    if not uia then return true end
    local window = MainWindow()
    if not window then return true end
    if user32.IsIconic(window) ~= 0 or Cloaked(window) then return false end
    local ours, front = ffi.new("unsigned long[1]"), ffi.new("unsigned long[1]")
    user32.GetWindowThreadProcessId(window, ours)
    local top = user32.GetForegroundWindow()
    user32.GetWindowThreadProcessId(top, front)
    local was_behind = behind
    behind = ours[0] ~= front[0]
    if not behind then
        -- While you work in Resolve, only a window of its own, such as Project Settings, can be in the way.
        if top == window or top == panel_window or not viewer then return true end
        local ok, area = pcall(Rect, viewer)
        return not ok or not Over(top, area)
    end
    -- Resolve hides the overlay when another program comes to the front. Saying no once gets it shown again.
    return was_behind and snap and viewer ~= nil and not Covered(window, ours[0])
end

local function Forget()
    Drop(viewer)
    Drop(zoom)
    viewer, zoom = nil, nil
end

local function FindTimeline()
    local project = resolve:GetProjectManager():GetCurrentProject()
    local current = project and project:GetCurrentTimeline()
    timeline = current and {
        w = tonumber(current:GetSetting("timelineResolutionWidth")),
        h = tonumber(current:GetSetting("timelineResolutionHeight")),
    }
    return timeline
end

local function FindViewer()
    Forget()
    page = resolve:GetCurrentPage() or page
    if not FindTimeline() then return end
    local window = MainWindow()
    if not window or not VIEWERS[page] then return end
    local out = ffi.new("void*[1]")
    Check(Call(uia, 6, "int (*)(void*, void*, void**)", window, out))
    local root, area = Own(out), nil
    -- With two viewers open, the timeline is in the right one.
    for _, element in ipairs(FindAll(root, VIEWERS[page])) do
        local ok, rect = pcall(Rect, element)
        if ok and (not area or rect.left > area.left) then
            Drop(viewer)
            viewer, area, seen = element, rect, rect
        else
            Drop(element)
        end
    end
    if viewer then
        for _, element in ipairs(FindAll(root, "BmdDavUI::UiMenuButton")) do
            local ok, rect = pcall(Rect, element)
            if ok and not zoom and rect.left >= area.left and rect.right <= area.right
                and rect.bottom <= area.top and Percent(element) then
                zoom = element
            else
                Drop(element)
            end
        end
    end
    Drop(root)
end

-- Searching is slow work for Resolve, so the viewer is only looked up again when it has changed.
local function Recheck()
    local ok, area = false, nil
    -- A page that is just opening can show its viewer before its zoom. Some never show a zoom.
    if viewer and (zoom or ticks > 50) then ok, area = pcall(Rect, viewer) end
    if not ok or area.left ~= seen.left or area.top ~= seen.top or area.right ~= seen.right
        or area.bottom ~= seen.bottom or not pcall(FindTimeline) or not timeline then
        Forget()
    end
end

-- Returns the picture in the units windows are placed in, and how it is zoomed.
local function ViewerSpot()
    local area = Rect(viewer)
    local w, h = area.right - area.left, area.bottom - area.top
    local scale, zoomed = math.min(w / timeline.w, h / timeline.h), nil
    local percent = zoom and Percent(zoom)
    if percent and math.abs(percent - scale * 100) > 1 then
        scale, zoomed = percent / 100, "zoomed"
    end
    local picture_w, picture_h = timeline.w * scale, timeline.h * scale
    if math.min(picture_h, picture_w * 16 / 9) > h + 2 then zoomed = "too big" end

    local screen = user32.MonitorFromRect(area, 2)
    local info, dpi = ffi.new("DSZ_Monitor"), ffi.new("unsigned int[2]")
    info.size = ffi.sizeof(info)
    if user32.GetMonitorInfoA(screen, info) == 0 then error("no monitor") end
    Check(shcore.GetDpiForMonitor(screen, 0, dpi, dpi + 1))
    local unit = dpi[0] / 96
    local left, top = info.monitor.left, info.monitor.top
    return {
        x = left + (area.left + (w - picture_w) / 2 - left) / unit,
        y = top + (area.top + (h - picture_h) / 2 - top) / unit,
        w = picture_w / unit,
        h = picture_h / unit,
    }, zoomed
end

local function FindSpot()
    if viewer then
        local ok, spot, zoomed = pcall(ViewerSpot)
        if ok then return spot, zoomed end
    end
    -- Try for a second, since a page that is just opening has no viewer yet. Then slow down.
    if uia and (misses < 10 or ticks % 10 == 0) and pcall(FindViewer) and viewer then
        local ok, spot, zoomed = pcall(ViewerSpot)
        if ok then
            misses = 0
            return spot, zoomed
        end
    end
    misses = misses + 1
    Forget()
end

local placed, status = {}, nil

local function Place(spot)
    local x, y, w, h
    if spot then x, y, w, h = Frame(spot) end
    local raised = false
    for _, app in ipairs(APPS) do
        local id, win = app[1], overlays[app[1]]
        local where = spot and shown[id] and table.concat({ x, y, w, h }, " ") or "hidden"
        if placed[id] ~= where then
            placed[id] = where
            if where == "hidden" then
                win:Hide()
            else
                win:GetItems().Picture.Text = string.format('<img src="%s%s.png" width="%d" height="%d">', FOLDER, id, w, h)
                win:Resize({ w, h })
                win:Move({ x, y })
                win:Show()
                raised = true
            end
        end
    end
    if raised and not MAC then panel:Raise() end -- or the pictures cover it
end

local function Say(text)
    if text ~= status then
        status = text
        items.Status.Text = text
    end
end

local function Refresh()
    if framing then
        Place(nil)
        return Say("Cover the whole picture but leave out the black bars.")
    end
    if not next(shown) then
        Place(nil)
        return Say("Tick an app to see what it covers.")
    end
    if not snap then
        Place(spots[page])
        if unsaved then return Say("Couldn't save this spot. You'll have to line it up again next time.") end
        if not spots[page] then return Say("You haven't lined it up on the " .. tostring(page) .. " page yet.") end
        return Say("This won't show in your export. If you zoom or resize the viewer, line it up again.")
    end
    if not VIEWERS[page] then
        Place(nil)
        return Say("The " .. tostring(page) .. " page doesn't show your timeline, so the overlay is hidden.")
    end
    local spot, zoomed = FindSpot()
    if zoomed == "too big" then
        Place(nil)
        Say("You're zoomed in too far. Set the viewer to Fit to see the overlay.")
    elseif spot then
        Place(spot)
        Say(zoomed and "The viewer isn't on Fit, so the overlay may be a little off." or "This won't show in your export.")
    elseif uia and not timeline then
        Place(nil)
        Say("Open a timeline to see the overlay.")
    elseif uia and misses < 10 then
        Place(nil)
    else
        Place(spots[page])
        Say(spots[page] and "Can't find the viewer, so the overlay is where you last lined it up."
            or "Can't find the viewer. Untick Snap to the viewer and line it up yourself.")
    end
end

local timer = ui:Timer({ ID = "Follow", Interval = 100 })
local following = false

local function Update()
    page = resolve:GetCurrentPage() or page
    items.LineUp.Text = framing and "Done" or "Line up with the viewer"
    items.LineUp.Enabled = not snap
    local follow = framing or next(shown) ~= nil
    ticks, misses = 0, 0
    if follow ~= following then
        following = follow
        if follow then timer:Start() else timer:Stop() end
    end
    Forget()
    Refresh()
end

local function StopFraming()
    framing = false
    framer:Hide()
    Update()
end

for _, app in ipairs(APPS) do
    panel.On[app[1]].Clicked = function()
        shown[app[1]] = items[app[1]].Checked or nil
        SaveSettings()
        Update()
    end
end

if not MAC then
    function panel.On.Snap.Clicked()
        snap = items.Snap.Checked
        SaveSettings()
        StopFraming()
    end
end

function panel.On.LineUp.Clicked()
    if framing then
        local g = framer.Geometry
        spots[page] = { x = g[1], y = g[2], w = g[3], h = g[4] }
        unsaved = not SaveSettings()
        StopFraming()
        return
    end
    framing = true
    Update()
    local s = spots[page]
    if s then
        framer:Resize({ s.w, s.h })
        framer:Move({ s.x, s.y })
    end
    framer:Show()
    framer:Raise()
end

framer.On[PANEL .. ".framer"].Close = StopFraming

panel.On[PANEL].Close = function()
    local rect = uia and MainWindow() and user32.IsIconic(panel_window) == 0 and ffi.new("DSZ_Rect")
    if rect and user32.GetWindowRect(panel_window, rect) ~= 0 then
        corner = { rect.left, rect.top }
        SaveSettings()
    end
    disp:ExitLoop()
end

function disp.On.Timeout(ev)
    if ev.who ~= "Follow" or not following then return end
    if not framing and not InSight() then return Place(nil) end
    ticks = ticks + 1
    if ticks % 4 == 0 then
        local now = resolve:GetCurrentPage()
        if now and now ~= page then return StopFraming() end
    end
    if ticks % 10 == 0 then Recheck() end
    Refresh()
end

if has_ffi then pcall(MAC and StartMac or StartAutomation) end
panel:Show()
-- Opens the panel where you left it, unless that screen is gone.
if corner and uia and MainWindow() then
    local place = ffi.new("DSZ_Rect", corner[1], corner[2], corner[1] + 100, corner[2] + 30)
    if user32.MonitorFromRect(place, 0) ~= nil then
        user32.SetWindowPos(panel_window, nil, corner[1], corner[2], 0, 0, 0x15)
    end
end
Update()
-- Asks if you want a newer version, when there is one.
if uia then pcall(function() ffi.load("shell32").ShellExecuteA(nil, "open", FOLDER .. "DavinciSafeZones-Update.exe", nil, nil, 1) end) end
disp:RunLoop()
timer:Stop()
Forget()
for _, condition in pairs(conditions) do Drop(condition) end
Drop(uia)
framer:Hide()
for _, win in pairs(overlays) do win:Hide() end
panel:Hide()
