@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$lines=[IO.File]::ReadAllLines('%~f0',[Text.Encoding]::UTF8);$i=[Array]::IndexOf($lines,'#PS#')+1;Invoke-Expression (($lines[$i..($lines.Length-1)]) -join \"`n\")"
exit /b
#PS#
$Host.UI.RawUI.WindowTitle='NEON SNAKE'
[Console]::OutputEncoding=[Text.Encoding]::UTF8
[Console]::CursorVisible=$false
Add-Type -Name Win -Namespace Native -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);'
[void][Native.Win]::ShowWindow([Native.Win]::GetConsoleWindow(), 3)
Add-Type -Name ConMode -Namespace Native -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int n); [DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out uint m); [DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, uint m);'
$hin=[Native.ConMode]::GetStdHandle(-10);[uint32]$cm=0
if([Native.ConMode]::GetConsoleMode($hin,[ref]$cm)){[void][Native.ConMode]::SetConsoleMode($hin,($cm -band (-bnot 0x40)) -bor 0x80)}
Start-Sleep -Milliseconds 150
[Console]::BackgroundColor='Black'
[Console]::ForegroundColor='White'
Clear-Host
$lang='RU';$snd=$true;$spdIdx=1;$bgIdx=0;$wrap=$false
$W=54;$H=22;$speeds=@(145,105,70)
$dirSave=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes'
$bestFile=Join-Path $dirSave 'snake_best.txt'
$langFile=Join-Path $dirSave 'lang.txt'
if(Test-Path -LiteralPath $langFile){
  $lv=([IO.File]::ReadAllText($langFile)).Trim()
  if($lv -eq 'RU' -or $lv -eq 'EN'){$lang=$lv}
}
$best=0
if(Test-Path -LiteralPath $bestFile){[void][int]::TryParse(([IO.File]::ReadAllText($bestFile)).Trim(),[ref]$best)}

function Sfx([string]$t){
  if(-not $script:snd){return}
  if($t -eq 'eat'){[Console]::Beep(880,45)}
  elseif($t -eq 'bonus'){[Console]::Beep(1040,45);[Console]::Beep(1320,60)}
  elseif($t -eq 'hit'){[Console]::Beep(240,180)}
  else{[Console]::Beep(660,30)}
}
function Tr([string]$ru,[string]$en){
  if($script:lang -eq 'RU'){return $ru}
  return $en
}
function SaveLang{
  if(-not (Test-Path -LiteralPath $script:dirSave)){[void](New-Item -ItemType Directory -Path $script:dirSave)}
  [IO.File]::WriteAllText($script:langFile,$script:lang)
}
function SaveBest{
  if(-not (Test-Path -LiteralPath $script:dirSave)){[void](New-Item -ItemType Directory -Path $script:dirSave)}
  [IO.File]::WriteAllText($script:bestFile,[string]$script:best)
}
function SpdName{
  if($script:spdIdx -eq 0){return (Tr 'Медленно' 'Slow')}
  if($script:spdIdx -eq 1){return (Tr 'Норма' 'Normal')}
  return (Tr 'Быстро' 'Fast')
}
function BgName{
  if($script:bgIdx -eq 0){return (Tr 'Звёзды' 'Stars')}
  if($script:bgIdx -eq 1){return (Tr 'Волны' 'Waves')}
  return (Tr 'Пусто' 'Off')
}
function WallName{
  if($script:wrap){return (Tr 'Портал' 'Portal')}
  return (Tr 'Смерть' 'Solid')
}
function CenterLine([string]$txt,[int]$w){
  if($txt.Length -ge $w){return $txt.Substring(0,$w)}
  $lp=[int](($w-$txt.Length)/2)
  $rp=$w-$lp-$txt.Length
  return ((' '*$lp)+$txt+(' '*$rp))
}
function PutAt([int]$x,[int]$y,[string]$txt,[ConsoleColor]$fg){
  $lim=[Math]::Min([Console]::WindowWidth,[Console]::BufferWidth)-2
  $ch=[Console]::WindowHeight
  if($y -lt 0 -or $y -ge $ch -or $x -ge $lim){return}
  if($x -lt 0){$txt=$txt.Substring(-$x);$x=0}
  if($x+$txt.Length -gt $lim){$txt=$txt.Substring(0,[Math]::Max(0,$lim-$x))}
  [Console]::SetCursorPosition($x,$y)
  [Console]::ForegroundColor=$fg
  [Console]::Write($txt)
}
$script:bgColors=@('DarkCyan','DarkMagenta','DarkBlue')
$script:lastBoxKey=''
$script:lastSz=''
function DrawBgFrame([int]$tick,[int]$boxL,[int]$boxT,[int]$boxR,[int]$boxB){
  if($script:bgIdx -eq 2){return}
  $cw=[Math]::Min([Console]::WindowWidth,[Console]::BufferWidth)-2
  $ch=[Console]::WindowHeight-1
  if($cw -le 4 -or $ch -le 2){return}
  $per=if($script:bgIdx -eq 0){6}else{14}
  for($y=0;$y -lt $ch;$y++){
    $dir=if(($y % 2) -eq 0){1}else{-1}
    $off=(($tick*$dir) % $per + $per) % $per
    $ci=([int]($y/2)+[int]($tick/4)) % 3
    $fg=[ConsoleColor]$script:bgColors[$ci]
    $inBox=($y -ge $boxT -and $y -le $boxB)
    $row=[char[]]::new($cw)
    for($x=0;$x -lt $cw;$x++){
      if($inBox -and $x -ge $boxL -and $x -le $boxR){$row[$x]=' ';continue}
      $mx=($x+$off) % $per
      if($script:bgIdx -eq 0){
        if($mx -eq 0 -and ((($y+$dir) % 3) -eq 0)){$row[$x]='.'}else{$row[$x]=' '}
      }else{
        $w=($mx+$y*3) % 14
        if($w -lt 2){$row[$x]='~'}
        elseif($w -eq 2 -or $w -eq 3){$row[$x]='-'}
        elseif($w -eq 4){$row[$x]='.'}
        else{$row[$x]=' '}
      }
    }
    $full=-join $row
    if(-not $inBox){
      PutAt 0 $y $full $fg
    }else{
      if($boxL -gt 0){PutAt 0 $y $full.Substring(0,$boxL) $fg}
      $rx=$boxR+1
      if($rx -lt $cw){PutAt $rx $y $full.Substring($rx) $fg}
    }
  }
}
function ShowBox([string]$title,[string[]]$lines,[int]$tick=0){
  [Console]::BackgroundColor='Black'
  $bw=44
  $left=[Math]::Max(0,[int](([Console]::WindowWidth-($bw+2))/2))
  $top=[Math]::Max(0,[int](([Console]::WindowHeight-($lines.Count+3))/2))
  $right=$left+$bw+1
  $bottom=$top+3+$lines.Count
  $sz="$left|$top"
  if($script:lastSz -and $script:lastSz -ne $sz){Clear-Host;$script:lastBoxKey=''}
  $script:lastSz=$sz
  $key="$title|$($lines -join '|')|$sz"
  if($key -ne $script:lastBoxKey){
    $script:lastBoxKey=$key
    $hr='-'*$bw
    PutAt $left $top ('+'+$hr+'+') 'Magenta'
    PutAt $left ($top+1) '|' 'Magenta'
    PutAt ($left+1) ($top+1) (CenterLine $title $bw) 'Cyan'
    PutAt $right ($top+1) '|' 'Magenta'
    PutAt $left ($top+2) ('+'+$hr+'+') 'Magenta'
    for($i=0;$i -lt $lines.Count;$i++){
      $ry=$top+3+$i
      PutAt $left $ry '|' 'Magenta'
      PutAt ($left+1) $ry (CenterLine $lines[$i] $bw) 'White'
      PutAt $right $ry '|' 'Magenta'
    }
    $by=$top+3+$lines.Count
    PutAt $left $by ('+'+$hr+'+') 'Magenta'
  }
  DrawBgFrame $tick ($left-1) ($top-1) ($right+1) $bottom
}
function SettingsMenu{
  [Console]::BackgroundColor='Black'
  Clear-Host
  $script:lastBoxKey=''
  $t=0
  while($true){
    $sn=if($script:snd){Tr 'Вкл' 'On'}else{Tr 'Выкл' 'Off'}
    $ls=@(
      '',
      "(1) $(Tr 'Скорость' 'Speed'): $(SpdName)",
      "(2) $(Tr 'Фон' 'Background'): $(BgName)",
      "(3) $(Tr 'Стены' 'Walls'): $(WallName)",
      "(4) $(Tr 'Язык' 'Language'): $script:lang",
      "(5) $(Tr 'Звук' 'Sound'): $sn",
      '',
      "(Esc) $(Tr 'Назад' 'Back')",
      ''
    )
    ShowBox (Tr 'НАСТРОЙКИ' 'SETTINGS') $ls $t
    Start-Sleep -Milliseconds 90
    $t++
    if([Console]::KeyAvailable){
      $k=[Console]::ReadKey($true).Key
      if($k -eq 'Escape' -or $k -eq 'M'){Sfx 'ui';$script:lastBoxKey='';Clear-Host;return}
      if($k -eq 'D1' -or $k -eq 'NumPad1'){$script:spdIdx=($script:spdIdx+1)%3;$script:lastBoxKey='';Sfx 'ui'}
      elseif($k -eq 'D2' -or $k -eq 'NumPad2'){$script:bgIdx=($script:bgIdx+1)%3;$script:lastBoxKey='';Clear-Host;Sfx 'ui'}
      elseif($k -eq 'D3' -or $k -eq 'NumPad3'){$script:wrap=-not $script:wrap;$script:lastBoxKey='';Sfx 'ui'}
      elseif($k -eq 'D4' -or $k -eq 'NumPad4'){$script:lang=if($script:lang -eq 'RU'){'EN'}else{'RU'};SaveLang;$script:lastBoxKey='';Clear-Host;Sfx 'ui'}
      elseif($k -eq 'D5' -or $k -eq 'NumPad5'){$script:snd=-not $script:snd;$script:lastBoxKey='';Sfx 'ui'}
    }
  }
}
function SpawnFood($body,$other){
  while($true){
    $x=Get-Random -Minimum 1 -Maximum ($script:W-1)
    $y=Get-Random -Minimum 1 -Maximum ($script:H-1)
    $ok=$true
    foreach($p in $body){if($p[0] -eq $x -and $p[1] -eq $y){$ok=$false;break}}
    if($ok -and $null -ne $other -and $other[0] -eq $x -and $other[1] -eq $y){$ok=$false}
    if($ok){return [int[]]@($x,$y)}
  }
}
function NewSnakeBody{
  $b=[Collections.ArrayList]::new()
  [void]$b.Add([int[]]@(27,11))
  [void]$b.Add([int[]]@(26,11))
  [void]$b.Add([int[]]@(25,11))
  return ,$b
}
function DrawFrameBorder([int]$left,[int]$top){
  $hr='='*$script:W
  PutAt $left ($top+1) ('+'+$hr+'+') 'Magenta'
  for($y=0;$y -lt $script:H;$y++){
    PutAt $left ($top+2+$y) '|' 'Magenta'
    PutAt ($left+$script:W+1) ($top+2+$y) '|' 'Magenta'
  }
  PutAt $left ($top+2+$script:H) ('+'+$hr+'+') 'Magenta'
  $ft=CenterLine (Tr 'WASD/Стрелки | P пауза | M звук | Esc меню' 'WASD/Arrows | P pause | M sound | Esc menu') ($script:W+2)
  PutAt $left ($top+3+$script:H) $ft 'DarkGray'
}
function DrawPauseBox([int]$left,[int]$top){
  $bw=30
  $bx=$left+1+[int](($script:W-$bw)/2)
  $by=$top+2+[int](($script:H-8)/2)
  $lines=@(
    (Tr 'ПАУЗА' 'PAUSE'),
    '',
    "(1) $(Tr 'Продолжить' 'Resume')",
    "(2) $(Tr 'Заново' 'Restart')",
    "(3) $(Tr 'Настройки' 'Settings')",
    "(4) $(Tr 'В главное меню' 'Main menu')"
  )
  PutAt $bx $by ('+'+('-'*($bw-2))+'+') 'Yellow'
  for($i=0;$i -lt $lines.Count;$i++){
    $col=if($i -eq 0){'Yellow'}else{'White'}
    PutAt $bx ($by+1+$i) ('|'+(CenterLine $lines[$i] ($bw-2))+'|') $col
  }
  PutAt $bx ($by+1+$lines.Count) ('+'+('-'*($bw-2))+'+') 'Yellow'
}
function DrawSnake($body,[int]$left,[int]$top){
  for($i=$body.Count-1;$i -ge 0;$i--){
    $ch=if($i -eq 0){'@'}else{'O'}
    $col=if($i -eq 0){'White'}elseif(($i % 2) -eq 0){'Cyan'}else{'DarkCyan'}
    PutAt ($left+1+$body[$i][0]) ($top+2+$body[$i][1]) $ch $col
  }
}
function RedrawField($body,$food,$bonus,[int]$left,[int]$top){
  $blank=' '*$script:W
  for($y=0;$y -lt $script:H;$y++){PutAt ($left+1) ($top+2+$y) $blank 'Black'}
  PutAt ($left+1+$food[0]) ($top+2+$food[1]) '*' 'Green'
  if($null -ne $bonus){PutAt ($left+1+$bonus[0]) ($top+2+$bonus[1]) '$' 'Yellow'}
  DrawSnake $body $left $top
}
function PlaySnake{
  [Console]::BackgroundColor='Black'
  Clear-Host
  $left=[Math]::Max(0,[int](([Console]::WindowWidth-($script:W+2))/2))
  $top=[Math]::Max(0,[int](([Console]::WindowHeight-($script:H+4))/2))
  DrawFrameBorder $left $top
  $body=NewSnakeBody
  $dx=1;$dy=0;$score=0;$paused=$false;$over=$false;$bonus=$null;$bonusTick=0
  $food=SpawnFood $body $null
  RedrawField $body $food $bonus $left $top
  $lastHdr=''
  while($true){
    $hdr=" NEON SNAKE [$script:lang]   $(Tr 'Счёт' 'Score'): $score   $(Tr 'Рекорд' 'Best'): $script:best"
    if($hdr -ne $lastHdr){PutAt $left $top ($hdr.PadRight($script:W+2)) 'Cyan';$lastHdr=$hdr}
    $restart=$false
    while([Console]::KeyAvailable){
      $k=[Console]::ReadKey($true).Key
      if($paused){
        if($k -eq 'D1' -or $k -eq 'NumPad1' -or $k -eq 'P' -or $k -eq 'Spacebar' -or $k -eq 'Escape'){
          $paused=$false;Sfx 'ui';RedrawField $body $food $bonus $left $top
        }elseif($k -eq 'D2' -or $k -eq 'NumPad2'){
          $restart=$true;Sfx 'ui';break
        }elseif($k -eq 'D3' -or $k -eq 'NumPad3'){
          Sfx 'ui';SettingsMenu;Clear-Host;DrawFrameBorder $left $top;RedrawField $body $food $bonus $left $top;DrawPauseBox $left $top;$lastHdr=''
        }elseif($k -eq 'D4' -or $k -eq 'NumPad4'){
          Sfx 'ui';return
        }
        continue
      }
      if($k -eq 'Escape'){Sfx 'ui';return}
      if($k -eq 'M'){$script:snd=-not $script:snd;Sfx 'ui'}
      elseif(($k -eq 'P' -or $k -eq 'Spacebar') -and -not $over){
        $paused=$true;Sfx 'ui';DrawPauseBox $left $top
      }elseif($over -and $k -eq 'R'){
        $restart=$true;break
      }elseif(-not $over){
        if(($k -eq 'UpArrow' -or $k -eq 'W') -and $dy -ne 1){$dx=0;$dy=-1}
        elseif(($k -eq 'DownArrow' -or $k -eq 'S') -and $dy -ne -1){$dx=0;$dy=1}
        elseif(($k -eq 'LeftArrow' -or $k -eq 'A') -and $dx -ne 1){$dx=-1;$dy=0}
        elseif(($k -eq 'RightArrow' -or $k -eq 'D') -and $dx -ne -1){$dx=1;$dy=0}
      }
    }
    if($restart){
      Clear-Host
      DrawFrameBorder $left $top
      $body=NewSnakeBody
      $dx=1;$dy=0;$score=0;$paused=$false;$over=$false;$bonus=$null;$bonusTick=0
      $food=SpawnFood $body $null
      RedrawField $body $food $bonus $left $top
      $lastHdr=''
      continue
    }
    if(-not $paused -and -not $over){
      $nx=$body[0][0]+$dx;$ny=$body[0][1]+$dy
      $hit=$false
      if($script:wrap){
        if($nx -lt 0){$nx=$script:W-1}
        elseif($nx -ge $script:W){$nx=0}
        if($ny -lt 0){$ny=$script:H-1}
        elseif($ny -ge $script:H){$ny=0}
      }else{
        $hit=($nx -lt 0 -or $nx -ge $script:W -or $ny -lt 0 -or $ny -ge $script:H)
      }
      if(-not $hit){
        foreach($p in $body){if($p[0] -eq $nx -and $p[1] -eq $ny){$hit=$true;break}}
      }
      if($hit){
        $over=$true;Sfx 'hit'
        if($score -gt $script:best){$script:best=$score;SaveBest}
        $bw=28;$bx=$left+1+[int](($script:W-$bw)/2);$by=$top+1+[int]($script:H/2)
        $msg=Tr 'КОНЕЦ ИГРЫ  (R / Esc)' 'GAME OVER  (R / Esc)'
        PutAt $bx $by ('+'+('-'*($bw-2))+'+') 'Magenta'
        PutAt $bx ($by+1) ('|'+(CenterLine $msg ($bw-2))+'|') 'Magenta'
        PutAt $bx ($by+2) ('+'+('-'*($bw-2))+'+') 'Magenta'
      }else{
        $body.Insert(0,[int[]]@($nx,$ny))
        if($nx -eq $food[0] -and $ny -eq $food[1]){
          $score+=10;Sfx 'eat'
          $food=SpawnFood $body $bonus
          PutAt ($left+1+$food[0]) ($top+2+$food[1]) '*' 'Green'
          if($null -eq $bonus -and (Get-Random -Minimum 0 -Maximum 4) -eq 0){
            $bonus=SpawnFood $body $food;$bonusTick=38
            PutAt ($left+1+$bonus[0]) ($top+2+$bonus[1]) '$' 'Yellow'
          }
        }elseif($null -ne $bonus -and $nx -eq $bonus[0] -and $ny -eq $bonus[1]){
          $score+=30;Sfx 'bonus';$bonus=$null
        }else{
          $tail=$body[$body.Count-1]
          PutAt ($left+1+$tail[0]) ($top+2+$tail[1]) ' ' 'Black'
          $body.RemoveAt($body.Count-1)
        }
        DrawSnake $body $left $top
        if($null -ne $bonus){
          $bonusTick--
          if($bonusTick -le 0){
            PutAt ($left+1+$bonus[0]) ($top+2+$bonus[1]) ' ' 'Black'
            $bonus=$null
          }
        }
      }
    }
    $base=$script:speeds[$script:spdIdx]
    $delay=[Math]::Max(45,$base-[int]($score/30)*5)
    if($dy -ne 0){$delay=[int]($delay*1.25)}
    Start-Sleep -Milliseconds $delay
  }
}
Clear-Host
$script:lastBoxKey=''
$mt=0
while($true){
  $menu=@(
    '',
    'N E O N   S N A K E',
    '',
    "(1) $(Tr 'Играть' 'Play')",
    "(2) $(Tr 'Настройки' 'Settings')",
    "(Esc) $(Tr 'Выход' 'Exit')",
    '',
    "$(Tr 'Рекорд' 'Best'): $best",
    ''
  )
  ShowBox "NEON SNAKE  [$lang]" $menu $mt
  Start-Sleep -Milliseconds 90
  $mt++
  if([Console]::KeyAvailable){
    $k=[Console]::ReadKey($true).Key
    if($k -eq 'Escape'){Sfx 'ui';[Console]::CursorVisible=$true;[Console]::ResetColor();exit}
    if($k -eq 'D1' -or $k -eq 'NumPad1'){Sfx 'ui';PlaySnake;$script:lastBoxKey='';Clear-Host}
    elseif($k -eq 'D2' -or $k -eq 'NumPad2'){Sfx 'ui';SettingsMenu;$script:lastBoxKey='';Clear-Host}
  }
}