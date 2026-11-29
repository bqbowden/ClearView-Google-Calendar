-- Shared display and event parsing helpers.
function FormatTime(value)
    if value == 'All day' then
        return 'All day'
    end

    local h, m = value:match('^(%d+):(%d+)')

    if not h then
        return value
    end

    h = tonumber(h)

    if SKIN:GetVariable('TimeFormat') == '24' then return string.format('%02d:%s', h, m) end
    local suffix = 'AM'

    if h >= 12 then
        suffix = 'PM'
    end

    h = h % 12

    if h == 0 then
        h = 12
    end

    return string.format('%d:%s %s', h, m, suffix)
end

function FormatDate(value, full)
    local y, m, d = value:match(
        '^(%d+)-(%d+)-(%d+)$'
    )

    if not y then
        return value
    end

    local stamp = os.time{
        year = tonumber(y),
        month = tonumber(m),
        day = tonumber(d),
        hour = 12
    }

    if full then
        return os.date('%A, %B ', stamp)
            .. tonumber(d)
    end

    local style = SKIN:GetVariable('DateFormat')
    return os.date(style == 'ISO' and '%Y-%m-%d' or style == 'DMY' and '%d %b %a' or '%b %d %a', stamp)
end

function ParseEvent(line)
    line = line:gsub('\r$', ''):gsub('^\239\187\191', '')
    local fields = {}
    for field in (line .. '\t'):gmatch('(.-)\t') do
        fields[#fields + 1] = field
    end
    local function trim(s)
        return (s:gsub('^%s+', ''):gsub('%s+$', ''))
    end
    local function date(s)
        return s and s:match('^%d%d%d%d%-%d%d%-%d%d$')
    end
    local day, time, endDay, endTime, title
    if #fields >= 5 and date(trim(fields[3])) then
        day, time = trim(fields[1]), trim(fields[2])
        endDay, endTime = trim(fields[3]), trim(fields[4])
        title = table.concat(fields, '\t', 5)
    elseif #fields >= 3 then
        day, time = trim(fields[1]), trim(fields[2])
        title = table.concat(fields, '\t', 3)
        -- Recover an end date embedded in the title by a legacy parser.
        local d, t, rest = title:match('^%s*(%d%d%d%d%-%d%d%-%d%d)%s+(All day)%s+(.*)$')
        if not d then
            d, t, rest = title:match('^%s*(%d%d%d%d%-%d%d%-%d%d)%s+(%d%d:%d%d)%s+(.*)$')
        end
        if d then endDay, endTime, title = d, t, rest end
    end
    if not date(day) then return nil end
    endDay, endTime = endDay or day, endTime or time
    if endDay < day then endDay, endTime = day, time end
    return {day=day, time=time, endDay=endDay, endTime=endTime, title=title}
end

