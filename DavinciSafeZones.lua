-- DavinciSafeZones: shows what social apps put on top of a vertical video.
-- The pictures float over the viewer in their own windows. They are never on the
-- timeline, so they can't end up in an export.

local ui = fusion.UIManager
local disp = bmd.UIDispatcher(ui)

local PANEL = "com.aerocreative.DavinciSafeZones"
local FOLDER = os.getenv("PROGRAMDATA") .. "/Blackmagic Design/DaVinci Resolve/Support/DavinciSafeZones/"
local SETTINGS = FOLDER .. "settings.txt"
local APPS = { { "tiktok", "TikTok" }, { "reels", "Instagram Reels" }, { "shorts", "YouTube Shorts" } }

local open_panel = ui:FindWindow(PANEL)
if open_panel then
    open_panel:Show()
    open_panel:Raise()
    return
end

-- Each Resolve page has its viewer in a different place, so each keeps its own spot.
local spots, shown = {}, {}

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
    file:close()
    return true
end

-- The largest 9:16 frame in the middle of the spot, so 16:9 timelines show the vertical crop.
local function Frame(spot)
    local w = math.floor(math.min(spot.w, spot.h * 9 / 16) + 0.5)
    local h = math.floor(w * 16 / 9 + 0.5)
    return spot.x + math.floor((spot.w - w) / 2), spot.y + math.floor((spot.h - h) / 2), w, h
end

LoadSettings()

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
    overlays[app[1]] = win
end

local rows = { Spacing = 8 }
for _, app in ipairs(APPS) do
    rows[#rows + 1] = ui:CheckBox({ ID = app[1], Text = app[2], Checked = shown[app[1]] or false, Weight = 0 })
end
rows[#rows + 1] = ui:Button({ ID = "LineUp", Text = "Line up with the viewer", Weight = 0 })
rows[#rows + 1] = ui:Label({ ID = "Status", WordWrap = true, Alignment = { AlignTop = true }, Weight = 1 })

local panel = disp:AddWindow({
    ID = PANEL,
    WindowTitle = "DavinciSafeZones",
    Geometry = { 100, 100, 260, 220 },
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
            Text = "Move and resize this window until it covers the picture in the viewer. Then click Done in the panel.",
            WordWrap = true, Alignment = { AlignCenter = true }, MinimumSize = { 1, 1 },
        }),
    }),
})

local page, framing = nil, false

local function Refresh()
    local spot = spots[page]
    for _, app in ipairs(APPS) do
        local win = overlays[app[1]]
        if shown[app[1]] and spot and not framing then
            local x, y, w, h = Frame(spot)
            win:GetItems().Picture.Text = string.format('<img src="%s%s.png" width="%d" height="%d">', FOLDER, app[1], w, h)
            win:Resize({ w, h })
            win:Move({ x, y })
            win:Show()
        else
            win:Hide()
        end
    end
    items.LineUp.Text = framing and "Done" or "Line up with the viewer"
    if framing then
        items.Status.Text = "Cover the whole picture, without the black bars around it."
    elseif not spot then
        items.Status.Text = "Not lined up on the " .. tostring(page) .. " page yet."
    else
        items.Status.Text = "Never part of your export. Line it up again if you zoom or resize the viewer."
    end
end

for _, app in ipairs(APPS) do
    panel.On[app[1]].Clicked = function()
        shown[app[1]] = items[app[1]].Checked
        SaveSettings()
        Refresh()
    end
end

function panel.On.LineUp.Clicked()
    if framing then
        local g = framer.Geometry
        spots[page] = { x = g[1], y = g[2], w = g[3], h = g[4] }
        framer:Hide()
        framing = false
        local saved = SaveSettings()
        Refresh()
        if not saved then items.Status.Text = "This spot couldn't be saved, so it will be gone next time." end
        return
    end
    framing = true
    local s = spots[page]
    if s then
        framer:Resize({ s.w, s.h })
        framer:Move({ s.x, s.y })
    end
    Refresh()
    framer:Show()
    framer:Raise()
end

local function StopFraming()
    framing = false
    framer:Hide()
    Refresh()
end
framer.On[PANEL .. ".framer"].Close = StopFraming

panel.On[PANEL].Close = function() disp:ExitLoop() end

local timer = ui:Timer({ ID = "PageCheck", Interval = 400 })
function disp.On.Timeout(ev)
    if ev.who ~= "PageCheck" then return end
    local now = resolve:GetCurrentPage()
    if now and now ~= page then
        page = now
        StopFraming()
    end
end

page = resolve:GetCurrentPage()
Refresh()
panel:Show()
timer:Start()
disp:RunLoop()
timer:Stop()
framer:Hide()
for _, win in pairs(overlays) do win:Hide() end
panel:Hide()
