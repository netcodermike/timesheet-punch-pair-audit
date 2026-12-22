param([Parameter(Mandatory, Position=0)][string]$InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Get-Report($Document) {
    if ($Document.punches -isnot [array]) { throw 'punches must be a JSON array.' }
    $rows = [System.Collections.Generic.List[object]]::new()
    $rowNumber = 0
    foreach ($punch in $Document.punches) {
        $rowNumber++
        if ($punch -isnot [System.Collections.IDictionary] -or
            $punch.employee -isnot [string] -or [string]::IsNullOrWhiteSpace($punch.employee) -or
            $punch.action -isnot [string] -or $punch.action -cnotin @('in', 'out') -or
            $punch.at -isnot [string] -or $punch.at -notmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(Z|[+-]\d\d:\d\d)$') {
            throw "Punch $rowNumber requires a nonempty employee, in/out action, and a timestamp with an offset."
        }
        $at = [DateTimeOffset]::Parse($punch.at, [CultureInfo]::InvariantCulture)
        $rows.Add([pscustomobject]@{ employee = $punch.employee; action = $punch.action; at = $at; row = $rowNumber })
    }
    $totalSeconds = 0.0
    $pairs = [System.Collections.Generic.List[object]]::new()
    $issues = [System.Collections.Generic.List[object]]::new()
    $staff = [System.Collections.Generic.List[object]]::new()
    foreach ($group in ($rows | Group-Object -Property employee -CaseSensitive)) {
        $open = $null
        $seconds = 0
        foreach ($punch in ($group.Group | Sort-Object -Property at,row)) {
            if ($punch.action -ceq 'in') {
                if ($null -ne $open) {
                    $issues.Add(@{ employee = $punch.employee; row = $punch.row; issue = 'duplicate-in' })
                } else {
                    $open = $punch
                }
            } elseif ($null -eq $open) {
                $issues.Add(@{ employee = $punch.employee; row = $punch.row; issue = 'unmatched-out' })
            } else {
                $span = ($punch.at - $open.at).TotalSeconds
                $totalSeconds += $span
                $seconds += $span
                $pairs.Add(@{ employee = $punch.employee; inRow = $open.row; outRow = $punch.row; minutes = [math]::Round($span / 60, 2) })
                $open = $null
            }
        }
        if ($null -ne $open) {
            $issues.Add(@{ employee = $open.employee; row = $open.row; issue = 'unmatched-in' })
        }
        $staff.Add(@{ employee = $group.Name; minutes = [math]::Round($seconds / 60, 2) })
    }
    return [ordered]@{ totalMinutes = [math]::Round($totalSeconds / 60, 2)
        pairCount = $pairs.Count; issueCount = $issues.Count; employees = $staff.ToArray()
        pairs = $pairs.ToArray(); issues = $issues.ToArray() }
}

try {
    $document = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable -NoEnumerate -DateKind String
    if ($document -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object.' }
    Get-Report $document | ConvertTo-Json -Depth 16 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
