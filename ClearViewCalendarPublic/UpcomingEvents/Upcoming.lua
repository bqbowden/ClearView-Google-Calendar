
local events, upcoming = {}, {}
local tick, status

function put(m, k, v)
    SKIN:Bang('!SetOption', m, k, tostring(v))
end

function Initialize()
    dofile(SKIN:GetVariable('SharedPath') .. 'Common.lua')
    tick = 0
    status = 'Waiting for calendar'

    Reload()
end

function Reload()
    events = {}

    status = 'Open Manage Calendars to connect a calendar'

    local f = io.open(
        SKIN:GetVariable('SharedPath') .. 'Events.tsv',
        'r'
    )

    if f then
        status = f:read('*l') or 'No calendar data'

        for line in f:lines() do
            local event = ParseEvent(line)
            if event then events[#events + 1] = event end
        end

        f:close()
    end

    table.sort(events, function(a, b)
        if a.day ~= b.day then
            return a.day < b.day
        end

        if a.time == b.time then
            return a.title < b.title
        end

        if a.time == 'All day' then
            return true
        end

        if b.time == 'All day' then
            return false
        end

        return a.time < b.time
    end)


    Draw()
end

function Draw()
    local today = os.date('%Y-%m-%d')
    upcoming = {}

    local now = os.date('%H:%M')

    for _, e in ipairs(events) do
        if e.endDay > today or
            (
                e.endDay == today and
                (
                    e.time == 'All day'
                    or e.endTime >= now
                )
            )
        then
            upcoming[#upcoming + 1] = e
        end
    end

    local count = math.max(1, math.min(8, tonumber(SKIN:GetVariable('EventCount')) or 4))
    for i = 1, 8 do
        SKIN:Bang(i <= count and '!ShowMeter' or '!HideMeter', 'Event' .. i)
        local e = upcoming[i]
        local eventText = ''

        if e then
            eventText =
                FormatDate(e.day, false)
                .. (e.endDay > e.day and (' - ' .. FormatDate(e.endDay, false)) or '')
                .. '  '
                .. FormatTime(e.time)
                .. '  '
                .. e.title
        elseif i == 1 then
            eventText = 'No upcoming events'
        end

        put('Event' .. i, 'Text', eventText)

        put(
            'Event' .. i,
            'ToolTipText',
            eventText
        )
    end

    put('Status', 'Text', status)

    put(
        'Status',
        'ToolTipText',
        'Click to synchronize Google Calendar'
    )

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    tick = tick + 1
    if tick == 1 or tick % 10 == 0 then Reload() end
    return 0
end

function browser(k)
    if k then
        SKIN:Bang(
            '["https://calendar.google.com/calendar/u/0/r/day/'
            .. k:gsub('-', '/')
            .. '"]'
        )
    end
end

function OpenEvent(i)
    if upcoming[i] then
        browser(upcoming[i].day)
    end
end


function RefreshCalendar()
    SKIN:Bang('!CommandMeasure', 'Fetch', 'Run', 'ClearViewCalendarPublic')
end
