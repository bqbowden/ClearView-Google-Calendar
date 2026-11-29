
local events, slots, upcoming = {}, {}, {}
local year, month, selected, last, tick, status
local syncTime = nil

function put(m, k, v)
    SKIN:Bang('!SetOption', m, k, tostring(v))
end

function Initialize()
    dofile(SKIN:GetVariable('@') .. 'Common.lua')
    local t = os.date('*t')

    year = t.year
    month = t.month
    tick = 0
    last = ''
    status = 'Waiting for calendar'

    Reload()
end

function Reload(fetched)
    events = {}

    status = 'Set CalendarURL.txt, then refresh'

    local f = io.open(
        SKIN:GetVariable('@') .. 'Events.tsv',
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

function key(y, m, d)
    return string.format(
        '%04d-%02d-%02d', y, m, d
    )
end

function Draw()
    local today = os.date('%Y-%m-%d')

    local first = os.time{
        year = year,
        month = month,
        day = 1,
        hour = 12
    }

    local offset = os.date('*t', first).wday - 1

    local count = os.date('*t', os.time{
        year = year,
        month = month + 1,
        day = 0,
        hour = 12
    }).day

    put('Month', 'Text', os.date('%B %Y', first))

    slots = {}

    for i = 1, 42 do
        local d = i - offset
        local meter = 'Day' .. i

        if d >= 1 and d <= count then
            local k = key(year, month, d)

            slots[i] = k

            local n = 0
            local tips = {}

            for _, e in ipairs(events) do
                if e.day <= k and e.endDay >= k then
                    n = n + 1

                    if n <= 5 then
                        tips[#tips + 1] =
                            FormatTime(e.time)
                            .. '  '
                            .. e.title
                    end
                end
            end

            local dayText = tostring(d)

            if n > 0 and SKIN:GetVariable('Markers') ~= '0' then
                dayText = dayText .. '*'
            end

            put(meter, 'Text', dayText)

            if k == today and SKIN:GetVariable('HighlightToday') ~= '0' then
                put(
                    meter,
                    'FontColor',
                    SKIN:GetVariable('Accent')
                )
            else
                put(
                    meter,
                    'FontColor',
                    SKIN:GetVariable('TextColor')
                )
            end

            put(
                meter,
                'ToolTipText',
                table.concat(tips, '\n')
            )

            SKIN:Bang('!ShowMeter', meter)
        else
            SKIN:Bang('!HideMeter', meter)
        end
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    tick = tick + 1

    if tick % (60 * math.max(1, tonumber(SKIN:GetVariable('SyncMinutes')) or 5)) == 0 then
        SKIN:Bang(
            '!CommandMeasure',
            'Fetch',
            'Run'
        )
    end

    local now = os.date('%Y-%m-%d %H:%M')

    if now ~= last then
        last = now
        Draw()
    end

    return 0
end

function Move(n)
    local t = os.date('*t', os.time{
        year = year,
        month = month + n,
        day = 1,
        hour = 12
    })

    year = t.year
    month = t.month

    Close()
    Draw()
end

function Today()
    local t = os.date('*t')

    year = t.year
    month = t.month

    Close()
    Draw()
end

function Select(i)
    if SKIN:GetVariable('Popups') == '0' then return end
    if not slots[i] then
        return
    end

    selected = slots[i]

    put(
        'PopupTitle',
        'Text',
        FormatDate(selected, true)
    )

    local n = 0

    for _, e in ipairs(events) do
        if e.day <= selected and e.endDay >= selected then
            n = n + 1

            if n <= 4 then
                local eventText =
                    FormatTime(e.time)
                    .. '  '
                    .. e.title

                put(
                    'Pop' .. n,
                    'Text',
                    eventText
                )

                put(
                    'Pop' .. n,
                    'ToolTipText',
                    eventText
                )
            end
        end
    end

    for j = math.min(n, 4) + 1, 4 do
        put(
            'Pop' .. j,
            'Text',
            j == 1 and 'No appointments' or ''
        )

        put('Pop' .. j, 'ToolTipText', '')
    end

    if n > 4 then
        put(
            'Pop4',
            'Text',
            'More events - open Google Calendar'
        )
    end

    SKIN:Bang('!ShowMeterGroup', 'Popup')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Close()
    SKIN:Bang('!HideMeterGroup', 'Popup')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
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

function Open(i)
    browser(slots[i])
end

function OpenSelected()
    browser(selected)
end

function OpenEvent(i)
    if upcoming[i] then
        browser(upcoming[i].day)
    end
end

function Add()
    if selected then
        local k = selected:gsub('-', '')

        local y, m, d = selected:match(
            '(%d+)-(%d+)-(%d+)'
        )

        local nextday = os.date(
            '%Y%m%d',
            os.time{
                year = tonumber(y),
                month = tonumber(m),
                day = tonumber(d) + 1,
                hour = 12
            }
        )

        SKIN:Bang(
            '["https://calendar.google.com/calendar/u/0/r/eventedit?dates='
            .. k
            .. '/'
            .. nextday
            .. '"]'
        )
    end
end
