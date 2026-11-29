local choices = {
    Scale = {"0.75","0.9","1","1.25","1.5"},
    FontFace = {"Segoe UI","Arial","Calibri","Tahoma","Verdana","Consolas","Times New Roman","Georgia"},
    TextColor = {"255,255,255,255","30,30,30,255","220,230,240,255"},
    Accent = {"100,200,255,255","255,190,80,255","120,220,160,255"},
    Shadow = {"0,0,0,220","0,0,0,0"},
    PopupColor = {"15,22,30,235","45,45,45,255"},
    BackgroundColor = {"0,0,0,1","0,0,0,160","20,25,30,255"},
    SyncMinutes = {"1","5","10","15","30"},
    AgendaWidth = {"400","500","600","750"},
    EventCount = {"1","2","3","4","5","6","7","8"},
    TimeFormat = {"12","24"},
    DateFormat = {"MDY","DMY","ISO"},
    Markers = {"1","0"},
    HighlightToday = {"1","0"},
    Popups = {"1","0"},
}
for _,key in ipairs({"MonthFontSize","CalendarFontSize","AgendaFontSize","EventFontSize","StatusFontSize","PopupFontSize"}) do
    choices[key] = {}
    for n=8,24 do choices[key][#choices[key]+1] = tostring(n) end
end
choices.FontWeight = {"Normal","Bold"}
choices.TextShadow = {"Shadow","None"}
function Initialize() end
function Step(key, delta)
    local n = tonumber(SKIN:GetVariable(key)) or 12
    Save(key, tostring(math.max(8, math.min(24,n+delta))))
end
function Save(key, value)
    SKIN:Bang('!WriteKeyValue','Variables',key,value,SKIN:GetVariable('@') .. 'Settings.inc')
    SKIN:Bang('!SetVariable',key,value)
    SKIN:Bang('!UpdateMeter','*')
    SKIN:Bang('!Redraw')
end
function Update() return 0 end
function Cycle(key)
    local values = choices[key]
    if not values then return end
    local current = SKIN:GetVariable(key)
    local nextValue = values[1]
    for i,v in ipairs(values) do
        if v == current then nextValue = values[i % #values + 1]; break end
    end
    SKIN:Bang('!WriteKeyValue','Variables',key,nextValue,SKIN:GetVariable('@') .. 'Settings.inc')
    SKIN:Bang('!SetVariable',key,nextValue)
    SKIN:Bang('!UpdateMeter','*')
    SKIN:Bang('!Redraw')
end
function Apply()
    SKIN:Bang('!Refresh','ClearViewCalendarPublic')
    SKIN:Bang('!Refresh','ClearViewCalendarPublic\\UpcomingEvents')
    SKIN:Bang('!Refresh')
end
function Reset()
    local base = SKIN:GetVariable('@')
    local f = io.open(base .. 'Defaults.inc','rb')
    if not f then return end
    local data = f:read('*a'); f:close()
    local out = io.open(base .. 'Settings.inc','wb')
    if not out then return end
    out:write(data); out:close()
    Apply()
end
