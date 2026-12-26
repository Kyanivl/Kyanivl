$ErrorActionPreference='Stop'
function Read-GitHubJson {
    $data=gh api @args
    if ($LASTEXITCODE -ne 0) { throw '读取 GitHub 数据失败' }
    $data | ConvertFrom-Json
}
$result=Read-GitHubJson graphql -f 'query=query {user(login:"Kyanivl"){contributionsCollection{contributionCalendar{weeks{contributionDays{date contributionCount}}}}}}'
$weeks=@($result.data.user.contributionsCollection.contributionCalendar.weeks | Select-Object -Last 12)
if ($weeks.Count -ne 12) { throw '贡献日历不完整' }
$end=$weeks[-1].contributionDays[-1].date
$start=$weeks[0].contributionDays[0].date
$svg=@"
<svg xmlns="http://www.w3.org/2000/svg" width="940" height="234" viewBox="0 0 940 234" font-family="monospace" fill="#cee0f6">
<rect width="940" height="234" rx="16" fill="#0a1222"/>
<text x="28" y="36" font-size="17" fill="#79f6df">$start / $end</text>
<text x="368" y="36" font-size="17" fill="#ac9aff">FUCKGUET / COMMITS</text>
"@
for($i=0;$i -lt 12;$i++){
    $j=0
    foreach($day in $weeks[$i].contributionDays){
        $n=$day.contributionCount
        $color=if(!$n){'#1b2b44'}elseif($n -le 3){'#20637b'}elseif($n -le 10){'#27a8af'}else{'#78ffde'}
        $svg+="<rect x='$($i*24+28)' y='$($j*23+56)' width='19' height='18' rx='4' fill='$color'><title>$($day.date): $n</title></rect>"
        $j++
    }
}
$y=82
foreach($repo in 'shiguang-schedule-guet','tronclass_plus','gps-locator'){
    $people=Read-GitHubJson "repos/FuckGuet/$repo/contributors?per_page=100" --paginate --slurp
    $count=($people | ForEach-Object {$_} | Where-Object login -eq Kyanivl).contributions
    if(!$count){throw "未找到 $repo 的贡献记录"}
    $svg+="<text x='368' y='$y' font-size='21'>$repo</text><text x='903' y='$y' text-anchor='end' font-size='24' fill='#78ffde'>$count</text><path d='M368 $($y+14)h535' stroke='#263650'/>"
    $y+=54
}
$svg+='</svg>'
[void][xml]$svg
Set-Content assets/activity.svg $svg -Encoding utf8
