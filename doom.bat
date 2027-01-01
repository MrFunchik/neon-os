@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$lines=[IO.File]::ReadAllLines('%~f0',[Text.Encoding]::UTF8);$i=[Array]::IndexOf($lines,'#PS#')+1;Invoke-Expression (($lines[$i..($lines.Length-1)]) -join \"`n\")"
exit /b
#PS#
$Host.UI.RawUI.WindowTitle='NEON DOOM'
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

$lang='RU';$snd=$true;$diffIdx=1;$bgIdx=0;$showMap=$true
$dirSave=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes'
$bestFile=Join-Path $dirSave 'doom_best.txt'
$langFile=Join-Path $dirSave 'lang.txt'
if(Test-Path -LiteralPath $langFile){
  $lv=([IO.File]::ReadAllText($langFile)).Trim()
  if($lv -eq 'RU' -or $lv -eq 'EN'){$lang=$lv}
}
$best=0
if(Test-Path -LiteralPath $bestFile){[void][int]::TryParse(([IO.File]::ReadAllText($bestFile)).Trim(),[ref]$best)}

function Tr([string]$ru,[string]$en){if($script:lang -eq 'RU'){return $ru};return $en}
function Sfx([string]$t){
  if(-not $script:snd){return}
  if($t -eq 'shot'){[Console]::Beep(180,35)}
  elseif($t -eq 'kill'){[Console]::Beep(540,55)}
  elseif($t -eq 'hurt'){[Console]::Beep(130,90)}
  elseif($t -eq 'heal'){[Console]::Beep(780,45);[Console]::Beep(980,50)}
  elseif($t -eq 'win'){[Console]::Beep(660,55);[Console]::Beep(880,65);[Console]::Beep(1100,90)}
  else{[Console]::Beep(640,25)}
}
function SaveLang{
  if(-not (Test-Path -LiteralPath $script:dirSave)){[void](New-Item -ItemType Directory -Path $script:dirSave)}
  [IO.File]::WriteAllText($script:langFile,$script:lang)
}
function SaveBest{
  if(-not (Test-Path -LiteralPath $script:dirSave)){[void](New-Item -ItemType Directory -Path $script:dirSave)}
  [IO.File]::WriteAllText($script:bestFile,[string]$script:best)
}
function DiffName{
  if($script:diffIdx -eq 0){return (Tr 'Легко' 'Easy')}
  if($script:diffIdx -eq 1){return (Tr 'Норма' 'Normal')}
  return (Tr 'Хард' 'Hard')
}
function BgName{
  if($script:bgIdx -eq 0){return (Tr 'Радар' 'Radar')}
  if($script:bgIdx -eq 1){return (Tr 'Матрица' 'Matrix')}
  return (Tr 'Пусто' 'Off')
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
$script:lastBoxKey=''
$script:lastSz=''
function DrawBgFrame([int]$tick,[int]$boxL,[int]$boxT,[int]$boxR,[int]$boxB){
  if($script:bgIdx -eq 2){return}
  $cw=[Math]::Min([Console]::WindowWidth,[Console]::BufferWidth)-2
  $ch=[Console]::WindowHeight-1
  if($cw -le 4 -or $ch -le 2){return}
  $fg=if($script:bgIdx -eq 0){[ConsoleColor]'DarkCyan'}else{[ConsoleColor]'DarkGreen'}
  for($y=0;$y -lt $ch;$y++){
    $inBox=($y -ge $boxT -and $y -le $boxB)
    $row=[char[]]::new($cw)
    for($x=0;$x -lt $cw;$x++){
      if($inBox -and $x -ge $boxL -and $x -le $boxR){$row[$x]=' ';continue}
      if($script:bgIdx -eq 0){
        $diag=($x+$y*2-$tick) % 16
        if($diag -lt 0){$diag+=16}
        if($diag -eq 0){$row[$x]='/'}
        elseif(($x % 12) -eq 0 -and ($y % 4) -eq 0){$row[$x]='+'}
        else{$row[$x]=' '}
      }else{
        if(($x % 4) -ne 0){$row[$x]=' ';continue}
        $head=($tick+($x*7)) % ($ch+6)
        $dist=$head-$y
        if($dist -eq 0){$row[$x]='1'}
        elseif($dist -gt 0 -and $dist -le 4){$row[$x]=if((($x+$y+$tick) % 2) -eq 0){'0'}else{':'}}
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
    $mn=if($script:showMap){Tr 'Вкл' 'On'}else{Tr 'Выкл' 'Off'}
    $ls=@(
      '',
      "(1) $(Tr 'Сложность' 'Difficulty'): $(DiffName)",
      "(2) $(Tr 'Фон' 'Background'): $(BgName)",
      "(3) $(Tr 'Мини-карта' 'Minimap'): $mn",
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
      if($k -eq 'D1' -or $k -eq 'NumPad1'){$script:diffIdx=($script:diffIdx+1)%3;$script:lastBoxKey='';Sfx 'ui'}
      elseif($k -eq 'D2' -or $k -eq 'NumPad2'){$script:bgIdx=($script:bgIdx+1)%3;$script:lastBoxKey='';Clear-Host;Sfx 'ui'}
      elseif($k -eq 'D3' -or $k -eq 'NumPad3'){$script:showMap=-not $script:showMap;$script:lastBoxKey='';Sfx 'ui'}
      elseif($k -eq 'D4' -or $k -eq 'NumPad4'){$script:lang=if($script:lang -eq 'RU'){'EN'}else{'RU'};SaveLang;$script:lastBoxKey='';Clear-Host;Sfx 'ui'}
      elseif($k -eq 'D5' -or $k -eq 'NumPad5'){$script:snd=-not $script:snd;$script:lastBoxKey='';Sfx 'ui'}
    }
  }
}
$levels=@(
  @{
    Wall='Magenta'
    Map=@(
      '##################',
      '#......#.........#',
      '#..##..#..####...#',
      '#..#......#......#',
      '#..#..##..#..##..#',
      '#.....#......#...#',
      '####..#..##..#...#',
      '#........#.......#',
      '#..##..###..###..#',
      '#..#.............#',
      '#..#...##..##.#..#',
      '#......#......#..#',
      '#..##..#..##..#..#',
      '#................#',
      '##################'
    )
    Enemies=@(
      @{X=5.5;Y=1.5;Kind='E'},
      @{X=14.5;Y=3.5;Kind='E'},
      @{X=12.5;Y=7.5;Kind='E'},
      @{X=4.5;Y=9.5;Kind='E'},
      @{X=10.5;Y=11.5;Kind='E'},
      @{X=15.5;Y=13.5;Kind='B'}
    )
    Meds=@(@{X=3.5;Y=1.5},@{X=8.5;Y=5.5},@{X=2.5;Y=13.5})
    Ammo=@(@{X=5.5;Y=5.5},@{X=13.5;Y=9.5})
  },
  @{
    Wall='Cyan'
    Map=@(
      '##################',
      '#................#',
      '#.###.######.###.#',
      '#.#............#.#',
      '#.#.##.####.##.#.#',
      '#......#..#......#',
      '###.##.#..#.##.###',
      '#......#..#......#',
      '#.##.########.##.#',
      '#.#............#.#',
      '#.#.###.##.###.#.#',
      '#...#........#...#',
      '#.###.######.###.#',
      '#................#',
      '##################'
    )
    Enemies=@(
      @{X=8.5;Y=1.5;Kind='E'},
      @{X=14.5;Y=3.5;Kind='E'},
      @{X=2.5;Y=7.5;Kind='E'},
      @{X=15.5;Y=7.5;Kind='E'},
      @{X=6.5;Y=9.5;Kind='E'},
      @{X=11.5;Y=11.5;Kind='B'},
      @{X=15.5;Y=13.5;Kind='B'}
    )
    Meds=@(@{X=1.5;Y=5.5},@{X=16.5;Y=5.5},@{X=8.5;Y=13.5})
    Ammo=@(@{X=4.5;Y=3.5},@{X=13.5;Y=9.5})
  },
  @{
    Wall='DarkYellow'
    Map=@(
      '##################',
      '#....#......#....#',
      '#.##.#.####.#.##.#',
      '#................#',
      '####.##.##.##.####',
      '#....#..##..#....#',
      '#.##.#......#.##.#',
      '#.#..###..###..#.#',
      '#.#............#.#',
      '#.####.####.####.#',
      '#......#..#......#',
      '#.####.#..#.####.#',
      '#.#............#.#',
      '#......####......#',
      '##################'
    )
    Enemies=@(
      @{X=8.5;Y=1.5;Kind='E'},
      @{X=14.5;Y=1.5;Kind='E'},
      @{X=3.5;Y=3.5;Kind='E'},
      @{X=14.5;Y=3.5;Kind='E'},
      @{X=8.5;Y=6.5;Kind='B'},
      @{X=4.5;Y=8.5;Kind='E'},
      @{X=13.5;Y=8.5;Kind='B'},
      @{X=14.5;Y=12.5;Kind='B'}
    )
    Meds=@(@{X=1.5;Y=5.5},@{X=16.5;Y=5.5},@{X=1.5;Y=13.5},@{X=16.5;Y=13.5})
    Ammo=@(@{X=8.5;Y=3.5},@{X=5.5;Y=10.5},@{X=12.5;Y=10.5})
  }
)
$lvlIdx=0;$wallCol='Magenta'
$map=$levels[0].Map
$MW=$map[0].Length;$MH=$map.Count
$SW=58;$SH=20
$shades=@([char]0x2588,[char]0x2593,[char]0x2592,[char]0x2591,'.')
function IsWall([double]$x,[double]$y){
  $ix=[int][Math]::Floor($x);$iy=[int][Math]::Floor($y)
  if($ix -lt 0 -or $ix -ge $script:MW -or $iy -lt 0 -or $iy -ge $script:MH){return $true}
  return ($script:map[$iy][$ix] -eq '#')
}
function HasLOS([double]$x1,[double]$y1,[double]$x2,[double]$y2){
  $dx=$x2-$x1;$dy=$y2-$y1
  $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
  if($dist -lt 0.2){return $true}
  $ux=$dx/$dist;$uy=$dy/$dist
  for($t=0.1;$t -lt ($dist-0.1);$t+=0.06){
    $cx=$x1+$ux*$t;$cy=$y1+$uy*$t
    if((IsWall $cx $cy) -or (IsWall ($cx+0.12) $cy) -or (IsWall ($cx-0.12) $cy) -or (IsWall $cx ($cy+0.12)) -or (IsWall $cx ($cy-0.12))){
      return $false
    }
  }
  return $true
}
function DrawPauseBox([int]$left,[int]$top){
  $bw=30
  $bx=$left+[int](($script:SW-$bw)/2)
  $by=$top+1+[int](($script:SH-8)/2)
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
function DrawMinimap([int]$mx,[int]$my,[double]$px,[double]$py,[double]$pa,$enemies,$meds){
  $sec=$script:lvlIdx+1
  $wSym=if($script:lvlIdx -eq 0){'#'}elseif($script:lvlIdx -eq 1){'%'}else{'='}
  $wClr=if($script:lvlIdx -eq 0){[ConsoleColor]'DarkMagenta'}elseif($script:lvlIdx -eq 1){[ConsoleColor]'DarkCyan'}else{[ConsoleColor]'DarkYellow'}
  PutAt $mx $my (CenterLine "$(Tr 'КАРТА' 'MAP') $sec/3" $script:MW) 'Cyan'
  $pix=[int][Math]::Floor($px);$piy=[int][Math]::Floor($py)
  $dirCh=if([Math]::Abs([Math]::Cos($pa)) -ge [Math]::Abs([Math]::Sin($pa))){
    if([Math]::Cos($pa) -ge 0){'>'}else{'<'}
  }else{
    if([Math]::Sin($pa) -ge 0){'v'}else{'^'}
  }
  for($y=0;$y -lt $script:MH;$y++){
    $line=$script:map[$y].Replace('#',$wSym).Replace('.',' ')
    PutAt $mx ($my+1+$y) $line $wClr
    foreach($m in $meds){
      if($m.Active -and [int][Math]::Floor($m.Y) -eq $y){
        PutAt ($mx+[int][Math]::Floor($m.X)) ($my+1+$y) '+' 'Green'
      }
    }
    foreach($a in $script:ammos){
      if($a.Active -and [int][Math]::Floor($a.Y) -eq $y){
        PutAt ($mx+[int][Math]::Floor($a.X)) ($my+1+$y) 'A' 'Cyan'
      }
    }
    foreach($en in $enemies){
      if($en.Hp -gt 0 -and [int][Math]::Floor($en.Y) -eq $y){
        $ec=if($en.Kind -eq 'B'){'B'}else{'E'}
        $ecl=if($en.Kind -eq 'B'){'Yellow'}else{'Red'}
        PutAt ($mx+[int][Math]::Floor($en.X)) ($my+1+$y) $ec $ecl
      }
    }
    if($piy -eq $y){PutAt ($mx+$pix) ($my+1+$y) $dirCh 'White'}
  }
  $l1=Tr 'E/B враг  + жизнь' 'E/B foe   + heal'
  $l2=Tr 'A патроны  ^ вы'   'A ammo     ^ you'
  PutAt $mx ($my+1+$script:MH) (CenterLine $l1 $script:MW) 'DarkGray'
  PutAt $mx ($my+2+$script:MH) (CenterLine $l2 $script:MW) 'DarkGray'
}
function Render3D([double]$px,[double]$py,[double]$pa,$enemies,$meds,[int]$hp,[int]$score,[int]$kills,[int]$total,[int]$flash,[int]$hurt){
  $fov=1.05;$maxD=13.5;$sw=$script:SW;$sh=$script:SH;$mw=$script:MW;$mh=$script:MH;$mp=$script:map;$sd=$script:shades
  $totalW=if($script:showMap){$sw+2+$mw}else{$sw}
  $left=[Math]::Max(0,[int](([Console]::WindowWidth-$totalW)/2))
  $top=[Math]::Max(0,[int](([Console]::WindowHeight-($sh+3))/2))
  $buf=[object[]]::new($sh)
  for($y=0;$y -lt $sh;$y++){$buf[$y]=[char[]]::new($sw)}
  $zbuf=[double[]]::new($sw)
  $halfH=$sh/2.0
  for($x=0;$x -lt $sw;$x++){
    $ray=($pa-($fov*0.5))+($x/[double]$sw)*$fov
    $ex=[Math]::Cos($ray);$ey=[Math]::Sin($ray)
    $d=0.0
    while($d -lt $maxD){
      $d+=0.12
      $ix=[int][Math]::Floor($px+$ex*$d);$iy=[int][Math]::Floor($py+$ey*$d)
      if($ix -lt 0 -or $ix -ge $mw -or $iy -lt 0 -or $iy -ge $mh -or $mp[$iy][$ix] -eq '#'){break}
    }
    $perp=[Math]::Max(0.25,$d*[Math]::Cos($ray-$pa))
    $zbuf[$x]=$perp
    $ceil=[int]($halfH-($sh/$perp))
    $floor=$sh-$ceil
    $wc=if($perp -lt 2.2){$sd[0]}
        elseif($perp -lt 4.2){$sd[1]}
        elseif($perp -lt 6.8){$sd[2]}
        elseif($perp -lt 10.2){$sd[3]}
        else{$sd[4]}
    for($y=0;$y -lt $sh;$y++){
      if($y -lt $ceil){$buf[$y][$x]=' '}
      elseif($y -le $floor){$buf[$y][$x]=$wc}
      else{
        $b=1.0-(($y-$halfH)/$halfH)
        if($b -lt 0.25){$buf[$y][$x]='='}
        elseif($b -lt 0.55){$buf[$y][$x]='-'}
        else{$buf[$y][$x]=' '}
      }
    }
  }
  $wCol=if($hurt -gt 0){'Red'}elseif($flash -gt 0){'Yellow'}else{$script:wallCol}
  for($y=0;$y -lt $sh;$y++){
    PutAt $left ($top+1+$y) (-join $buf[$y]) $wCol
  }
  $sprites=[Collections.ArrayList]::new()
  foreach($m in $meds){
    if(-not $m.Active){continue}
    $dx=$m.X-$px;$dy=$m.Y-$py
    $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
    if($dist -ge 0.3 -and $dist -lt $maxD -and (HasLOS $px $py $m.X $m.Y)){
      [void]$sprites.Add(@{Type='M';X=$m.X;Y=$m.Y;Dist=$dist;Kind='M'})
    }
  }
  foreach($a in $script:ammos){
    if(-not $a.Active){continue}
    $dx=$a.X-$px;$dy=$a.Y-$py
    $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
    if($dist -ge 0.3 -and $dist -lt $maxD -and (HasLOS $px $py $a.X $a.Y)){
      [void]$sprites.Add(@{Type='A';X=$a.X;Y=$a.Y;Dist=$dist;Kind='A'})
    }
  }
  foreach($en in $enemies){
    if($en.Hp -le 0){continue}
    $dx=$en.X-$px;$dy=$en.Y-$py
    $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
    if($dist -ge 0.3 -and $dist -lt $maxD -and (HasLOS $px $py $en.X $en.Y)){
      [void]$sprites.Add(@{Type='E';X=$en.X;Y=$en.Y;Dist=$dist;Kind=$en.Kind;Hp=$en.Hp})
    }
  }
  foreach($sp in ($sprites | Sort-Object {$_.Dist} -Descending)){
    $ang=[Math]::Atan2($sp.Y-$py,$sp.X-$px)-$pa
    while($ang -lt -[Math]::PI){$ang+=2*[Math]::PI}
    while($ang -gt [Math]::PI){$ang-=2*[Math]::PI}
    if([Math]::Abs($ang) -gt ($fov*0.58)){continue}
    $sx=[int]((0.5+$ang/$fov)*$sw)
    if($sx -lt 4 -or $sx -ge $sw-4 -or $sp.Dist -ge ($zbuf[$sx]+0.35)){continue}
    if($sp.Type -eq 'M' -or $sp.Type -eq 'A'){
      $isMed=($sp.Type -eq 'M')
      $w=if($sp.Dist -lt 3.0){5}else{3}
      $h=if($sp.Dist -lt 3.0){3}else{2}
      $by=[Math]::Min($sh-2,[int]($halfH+$sh/($sp.Dist*3.2)))
      $lbl=if($isMed){if($w -eq 5){'[+++]'}else{'[+]'}}else{if($w -eq 5){'[AAA]'}else{'[A]'}}
      $scol=if($isMed){'Green'}else{'Cyan'}
      for($ry=($by-$h+1);$ry -le $by;$ry++){
        if($ry -ge 0 -and $ry -lt $sh){
          PutAt ($left+$sx-[int]($w/2)) ($top+1+$ry) $lbl $scol
        }
      }
    }elseif($false){
      $w=if($sp.Dist -lt 3.0){5}else{3}
      $h=if($sp.Dist -lt 3.0){3}else{2}
      $by=[Math]::Min($sh-2,[int]($halfH+$sh/($sp.Dist*3.2)))
      $lbl=if($w -eq 5){'[+++]'}else{'[+]'}
      for($ry=($by-$h+1);$ry -le $by;$ry++){
        if($ry -ge 0 -and $ry -lt $sh){
          PutAt ($left+$sx-[int]($w/2)) ($top+1+$ry) $lbl 'Green'
        }
      }
    }else{
      $scale=if($sp.Kind -eq 'B'){1.0}else{1.25}
      $sz=[Math]::Max(3,[Math]::Min(11,[int]($sh/($sp.Dist*$scale))))
      $half=[int]($sz/2)
      $cy=[int]$halfH
      $col=if($sp.Kind -eq 'B'){'Yellow'}else{'Red'}
      $art=if($sp.Kind -eq 'B'){
        @(' \_V_/ ',' (O_O) ','/|###|\',' |###| ',' /   \ ')
      }else{
        @('  .-.  ',' (o_o) ',' /|@|\ ','  |@|  ','  / \  ')
      }
      $startY=[int]($halfH-2)
      for($i=0;$i -lt $art.Count;$i++){
        $ry=$startY+$i
        if($ry -ge 0 -and $ry -lt $sh){
          PutAt ($left+$sx-3) ($top+1+$ry) $art[$i] $col
        }
      }
    }
  }
  $midX=[int]($sw/2);$midY=[int]$halfH
  PutAt ($left+$midX) ($top+1+$midY) '+' 'White'
  if($flash -gt 0){
    PutAt ($left+$midX-1) ($top+1+$sh-3) '\*/' 'Yellow'
  }
  PutAt ($left+$midX) ($top+1+$sh-2) '|' 'Gray'
  PutAt ($left+$midX-1) ($top+1+$sh-1) '[#]' 'Gray'
  $ft=Tr 'WASD/<-/-> ход | Space огонь | Tab карта | P пауза | Esc меню' 'WASD/<-/-> move | Space fire | Tab map | P pause | Esc menu'
  PutAt $left ($top+1+$sh) ($ft.PadRight($sw).Substring(0,$sw)) 'DarkGray'
  if($script:showMap){
    DrawMinimap ($left+$sw+2) $top $px $py $pa $enemies $meds
  }
}
function NewDoomState([int]$li){
  $lv=$script:levels[$li]
  $script:map=$lv.Map
  $script:MW=$script:map[0].Length
  $script:MH=$script:map.Count
  $script:wallCol=$lv.Wall
  $ehp=if($script:diffIdx -eq 0){1}elseif($script:diffIdx -eq 1){2}else{3}
  $enemies=@()
  foreach($e in $lv.Enemies){
    $hpVal=if($e.Kind -eq 'B'){$ehp+1}else{$ehp}
    $enemies+=@{X=$e.X;Y=$e.Y;Hp=$hpVal;Kind=$e.Kind;Cd=2}
  }
  $meds=@()
  foreach($m in $lv.Meds){$meds+=@{X=$m.X;Y=$m.Y;Active=$true}}
  $ammos=@()
  foreach($a in $lv.Ammo){$ammos+=@{X=$a.X;Y=$a.Y;Active=$true}}
  return @{Enemies=$enemies;Meds=$meds;Ammos=$ammos}
}
function PlayDoom{
  [Console]::BackgroundColor='Black'
  Clear-Host
  $st=NewDoomState $script:lvlIdx
  $enemies=$st.Enemies;$meds=$st.Meds;$script:ammos=$st.Ammos;$ammos=$script:ammos
  $px=1.5;$py=1.5;$pa=0.0;$hp=100;$ammo=14;$score=0;$flash=0;$hurt=0
  $paused=$false;$over=$false;$win=$false;$dirty=$true
  $dmg=if($script:diffIdx -eq 0){6}elseif($script:diffIdx -eq 1){10}else{16}
  $totalW=if($script:showMap){$script:SW+2+$script:MW}else{$script:SW}
  $left=[Math]::Max(0,[int](([Console]::WindowWidth-$totalW)/2))
  $top=[Math]::Max(0,[int](([Console]::WindowHeight-($script:SH+3))/2))
  while($true){
    $kills=@($enemies | Where-Object {$_.Hp -le 0}).Count
    if($dirty){
      Render3D $px $py $pa $enemies $meds $hp $score $kills $enemies.Count $flash $hurt
      $sec=$script:lvlIdx+1
      $hud=" L$sec/3 HP:$hp AM:$ammo K:$kills/$($enemies.Count) $(Tr 'Счёт' 'Score'):$score"
      PutAt $left $top ($hud.PadRight($script:SW).Substring(0,$script:SW)) 'Cyan'
      if($paused){DrawPauseBox $left $top}
      $dirty=$false
    }
    if(-not $over -and -not $win -and $kills -eq $enemies.Count){
      $win=$true;$score+=$hp*2+$ammo*10
      if($score -gt $script:best){$script:best=$score;SaveBest}
      Sfx 'win'
      if($script:lvlIdx -lt ($script:levels.Count-1)){
        $msg=Tr " СЕКТОР ЗАЧИЩЕН! Enter далее | R заново | Esc меню " " SECTOR CLEAR! Enter next | R restart | Esc menu "
      }else{
        $msg=Tr " ВСЕ 3 СЕКТОРА ПРОЙДЕНЫ! Счёт: $score (R / Esc) " " ALL 3 SECTORS CLEAR! Score: $score (R / Esc) "
      }
      PutAt ([Math]::Max(0,[int](([Console]::WindowWidth-$msg.Length)/2))) ([int]([Console]::WindowHeight/2)) $msg 'Green'
    }
    $k=[Console]::ReadKey($true).Key
    while([Console]::KeyAvailable){[void][Console]::ReadKey($true)}
    if($paused){
      if($k -eq 'D1' -or $k -eq 'NumPad1' -or $k -eq 'P' -or $k -eq 'Escape'){
        $paused=$false;Sfx 'ui';$dirty=$true
      }elseif($k -eq 'D2' -or $k -eq 'NumPad2'){
        Sfx 'ui';return $true
      }elseif($k -eq 'D3' -or $k -eq 'NumPad3'){
        Sfx 'ui';SettingsMenu;Clear-Host;$dirty=$true
      }elseif($k -eq 'D4' -or $k -eq 'NumPad4'){
        Sfx 'ui';return $false
      }
      continue
    }
    if($k -eq 'Escape'){$script:lvlIdx=0;Sfx 'ui';return $false}
    if($k -eq 'M'){$script:snd=-not $script:snd;Sfx 'ui';continue}
    if($k -eq 'Tab'){$script:showMap=-not $script:showMap;Clear-Host;$dirty=$true;Sfx 'ui';continue}
    if($k -eq 'P' -and -not $over -and -not $win){
      $paused=$true;Sfx 'ui';$dirty=$true;continue
    }
    if($win -and $k -eq 'Enter' -and $script:lvlIdx -lt ($script:levels.Count-1)){
      $script:lvlIdx++;Sfx 'ui';return $true
    }
    if(($over -or $win) -and $k -eq 'R'){Sfx 'ui';return $true}
    if($over -or $win){continue}
    $acted=$false;$flash=0;$hurt=0;$spd=0.42;$rot=0.22
    if($k -eq 'W' -or $k -eq 'UpArrow'){
      $nx=$px+[Math]::Cos($pa)*$spd;$ny=$py+[Math]::Sin($pa)*$spd
      if(-not (IsWall $nx $py)){$px=$nx}
      if(-not (IsWall $px $ny)){$py=$ny}
      $acted=$true
    }elseif($k -eq 'S' -or $k -eq 'DownArrow'){
      $nx=$px-[Math]::Cos($pa)*$spd;$ny=$py-[Math]::Sin($pa)*$spd
      if(-not (IsWall $nx $py)){$px=$nx}
      if(-not (IsWall $px $ny)){$py=$ny}
      $acted=$true
    }elseif($k -eq 'A' -or $k -eq 'LeftArrow' -or $k -eq 'Q'){
      $pa-=$rot;$acted=$true
    }elseif($k -eq 'D' -or $k -eq 'RightArrow' -or $k -eq 'E'){
      $pa+=$rot;$acted=$true
    }elseif($k -eq 'Spacebar'){
      if($ammo -le 0){
        Sfx 'ui';$acted=$true
      }else{
        $ammo--;$flash=1;$acted=$true;Sfx 'shot'
        $bestE=$null;$bestD=10.5
        foreach($en in $enemies){
          if($en.Hp -le 0){continue}
          $dx=$en.X-$px;$dy=$en.Y-$py
          $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
          $ang=[Math]::Atan2($dy,$dx)-$pa
          while($ang -lt -[Math]::PI){$ang+=2*[Math]::PI}
          while($ang -gt [Math]::PI){$ang-=2*[Math]::PI}
          if([Math]::Abs($ang) -lt 0.22 -and $dist -lt $bestD -and (HasLOS $px $py $en.X $en.Y)){
            $bestD=$dist;$bestE=$en
          }
        }
        if($null -ne $bestE){
          $bestE.Hp--
          if($bestE.Hp -le 0){
            $score+=if($bestE.Kind -eq 'B'){250}else{100}
            if($score -gt $script:best){$script:best=$score;SaveBest}
            Sfx 'kill'
          }
        }
      }
    }
    if($acted){
      $dirty=$true
      foreach($m in $meds){
        if($m.Active){
          $md=[Math]::Sqrt(($m.X-$px)*($m.X-$px)+($m.Y-$py)*($m.Y-$py))
          if($md -lt 0.85 -and $hp -lt 100){
            $m.Active=$false;$hp=[Math]::Min(100,$hp+35);Sfx 'heal'
          }
        }
      }
      foreach($a in $ammos){
        if($a.Active){
          $ad=[Math]::Sqrt(($a.X-$px)*($a.X-$px)+($a.Y-$py)*($a.Y-$py))
          if($ad -lt 0.9){
            $a.Active=$false;$ammo+=8;Sfx 'heal'
          }
        }
      }
      foreach($en in $enemies){
        if($en.Hp -le 0){continue}
        $dx=$px-$en.X;$dy=$py-$en.Y
        $dist=[Math]::Sqrt($dx*$dx+$dy*$dy)
        if($dist -lt 8.5 -and (HasLOS $en.X $en.Y $px $py)){
          if($dist -gt 1.3){
            $step=if($en.Kind -eq 'B'){0.12}else{0.16}
            $ex=$en.X+($dx/$dist)*$step;$ey=$en.Y+($dy/$dist)*$step
            if(-not (IsWall $ex $en.Y)){$en.X=$ex}
            if(-not (IsWall $en.X $ey)){$en.Y=$ey}
          }
          if($dist -lt 5.5){
            $en.Cd--
            if($en.Cd -le 0){
              $en.Cd=3
              $hp=[Math]::Max(0,$hp-$dmg)
              $hurt=1;Sfx 'hurt'
            }
          }
        }else{
          $en.Cd=2
        }
      }
      if($hp -le 0){
        $over=$true
        Render3D $px $py $pa $enemies $meds $hp $score $kills $enemies.Count $flash $hurt
        $msg=Tr ' ВЫ ПОГИБЛИ  (R заново / Esc меню) ' ' YOU DIED  (R restart / Esc menu) '
        PutAt ([Math]::Max(0,[int](([Console]::WindowWidth-$msg.Length)/2))) ([int]([Console]::WindowHeight/2)) $msg 'Red'
        $dirty=$false
      }
    }
  }
}
Clear-Host
$script:lastBoxKey=''
$mt=0
while($true){
  $menu=@(
    '',
    'N E O N   D O O M',
    '',
    "(1) $(Tr 'Играть' 'Play')",
    "(2) $(Tr 'Настройки' 'Settings')",
    "(Esc) $(Tr 'Выход' 'Exit')",
    '',
    "$(Tr 'Рекорд' 'Best'): $best",
    ''
  )
  ShowBox "NEON DOOM  [$lang]" $menu $mt
  Start-Sleep -Milliseconds 90
  $mt++
  if([Console]::KeyAvailable){
    $k=[Console]::ReadKey($true).Key
    if($k -eq 'Escape'){Sfx 'ui';[Console]::CursorVisible=$true;[Console]::ResetColor();exit}
    if($k -eq 'D1' -or $k -eq 'NumPad1'){
      Sfx 'ui'
      while(PlayDoom){}
      $script:lastBoxKey='';Clear-Host
    }elseif($k -eq 'D2' -or $k -eq 'NumPad2'){
      Sfx 'ui';SettingsMenu;$script:lastBoxKey='';Clear-Host
    }
  }
}