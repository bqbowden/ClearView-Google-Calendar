
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

function Get-Feeds {
    $path = Join-Path $PSScriptRoot 'Calendars.json'

    if (Test-Path -LiteralPath $path) {
        $json = Get-Content -LiteralPath $path -Raw

        if (![string]::IsNullOrWhiteSpace($json)) {
            $calendars = ConvertFrom-Json -InputObject $json

            foreach ($calendar in $calendars) {
                Write-Output $calendar
            }
        }

        return
    }

    $legacy = Join-Path $PSScriptRoot 'CalendarURL.txt'

    if (Test-Path -LiteralPath $legacy) {
        $url = Get-Content -LiteralPath $legacy -Raw
        $url = ([string]$url + '').Trim()

        if ($url) {
            return [pscustomobject]@{
                Name    = 'Primary'
                Url     = $url
                Enabled = $true
                Color   = '#FFFFFF'
            }
        }
    }
}

function Test-FeedUrl {
    param([string]$url)

    $url = ($url + '').Trim()

    return ($url -match '^https://calendar\.google\.com/calendar/ical/[^\s]+$')
}

function Read-Feed {
    param([string]$url)

    $url = ($url + '').Trim()

    if ([string]::IsNullOrWhiteSpace($url)) {
        throw 'Calendar URL is empty.'
    }

    if (!(Test-FeedUrl $url)) {
        throw 'Invalid Google iCal URL.'
    }

    $calendarUri = [System.Uri]$url

    $response = Invoke-WebRequest `
        -Uri $calendarUri `
        -UseBasicParsing `
        -TimeoutSec 30 `
        -ErrorAction Stop

    $raw = [string]$response.Content

    if ($raw -notmatch 'BEGIN:VCALENDAR') {
        throw 'Invalid calendar response.'
    }

    return $raw
}

function Write-LocalFile {
    param($path, $lines)

    $temp = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'

    try {
        [IO.File]::WriteAllLines(
            $temp,
            [string[]]$lines,
            (New-Object Text.UTF8Encoding($false))
        )

        if ([IO.File]::Exists($path)) {
            [IO.File]::Replace(
                $temp,
                $path,
                ($path + '.bak')
            )
        } else {
            [IO.File]::Move($temp, $path)
        }
    } finally {
        if (Test-Path -LiteralPath $temp) {
            Remove-Item -LiteralPath $temp -Force
        }
    }
}
