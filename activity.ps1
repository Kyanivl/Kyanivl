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

# 从最近一周开始蛇形扫描，按格子在路径中的位置同步消隐。
$year=@($result.data.user.contributionsCollection.contributionCalendar.weeks | Select-Object -Last 52)
if ($year.Count -ne 52){throw '年度日历不完整'}
$grid=''; $path='M960 24'; $step=0
for ($i=51;$i -ge 0;$i--){
    $x=11+18*$i
    foreach($k in 0..6){
        $j=if($i%2){$k}else{6-$k}
        $y=17+18*$j
        $path+=" L$($x+7) $($y+7)"
        $step++
        $day=$year[$i].contributionDays[$j]
        if (!$day){continue}
        $v=$day.contributionCount
        $fill=if(!$v){'#1c2b40'}elseif($v -lt 4){'#327679'}elseif($v -lt 10){'#29acae'}else{'#73ffda'}
        $anim=''
        if($v){
            $t=($step/372).ToString('0.00000',[cultureinfo]::InvariantCulture)
            $anim="<animate attributeName='opacity' values='1;.15;1;1' keyTimes='0;$t;0.99;1' calcMode='discrete' dur='26s' repeatCount='indefinite'/>"
        }
        $grid+="<rect x='$x' y='$y' width='14' height='14' rx='3' fill='$fill'>$anim</rect>"
    }
}
$path+=' L-126 24'
$snake=@"
<svg xmlns="http://www.w3.org/2000/svg" width="954" height="156" viewBox="0 0 954 156">
<title>最近 52 周贡献 · $end</title><rect width="954" height="156" rx="14" fill="#0a1222"/>
$grid
<path d="$path" fill="none" stroke="#b69aff" stroke-width="11" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="90 8000" stroke-dashoffset="90"><animate attributeName="stroke-dashoffset" from="90" to="-6606" dur="26s" repeatCount="indefinite"/></path>
<circle cx="0" cy="0" r="7" fill="#fff"><animateMotion path="$path" dur="26s" repeatCount="indefinite"/></circle></svg>
"@
[void][xml]$snake
$snake | Set-Content assets/snake.svg
