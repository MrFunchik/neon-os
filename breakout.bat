@echo off
chcp 65001 >nul
title NEON BREAKOUT
powershell -NoProfile -ExecutionPolicy Bypass -Command "$l=[IO.File]::ReadAllLines('%~f0',[Text.Encoding]::UTF8);$i=[array]::IndexOf($l,'###PS###');iex(($l[($i+1)..($l.Length-1)])-join[Environment]::NewLine)"
if %errorlevel% neq 0 pause
exit /b
###PS###
[Console]::CursorVisible=$false;[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type -Namespace W -Name C -MemberDefinition '[DllImport("kernel32.dll")]public static extern IntPtr GetConsoleWindow();[DllImport("kernel32.dll")]public static extern IntPtr GetStdHandle(int n);[DllImport("kernel32.dll")]public static extern bool GetConsoleMode(IntPtr h,out uint m);[DllImport("kernel32.dll")]public static extern bool SetConsoleMode(IntPtr h,uint m);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int n);'
$hi=[W.C]::GetStdHandle(-10);$cm=0;[void][W.C]::GetConsoleMode($hi,[ref]$cm);[void][W.C]::SetConsoleMode($hi,($cm -band (-bnot 0x40)) -bor 0x80)
$hw=[W.C]::GetConsoleWindow()
if($hw -ne [IntPtr]::Zero){
  [void][W.C]::ShowWindow($hw,3)
  Start-Sleep -Milliseconds 150
  try{$rw=$Host.UI.RawUI;$rw.BufferSize=New-Object Management.Automation.Host.Size($rw.WindowSize.Width,$rw.WindowSize.Height)}catch{}
}
$notesDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes'
if(-not (Test-Path -LiteralPath $notesDir)){[void](New-Item -ItemType Directory -Path $notesDir)}
$langFile=Join-Path $notesDir 'lang.txt'
$bestFile=Join-Path $notesDir 'breakout_best.txt'
$bgFile=Join-Path $notesDir 'breakout_bg.txt'
$lang='RU';$best=0;$bgIdx=1;$snd=$true;$diff=1
if(Test-Path -LiteralPath $langFile){$v=([IO.File]::ReadAllText($langFile)).Trim();if($v -in 'RU','EN'){$lang=$v}}
if(Test-Path -LiteralPath $bestFile){$v=([IO.File]::ReadAllText($bestFile)).Trim();if($v -match '^\d+$'){$best=[int]$v}}
if(Test-Path -LiteralPath $bgFile){$v=([IO.File]::ReadAllText($bgFile)).Trim();if($v -match '^[0-3]$'){$bgIdx=[int]$v}}
function Tr([string]$ru,[string]$en){if($script:lang -eq 'RU'){$ru}else{$en}}
function Pad([string]$s,[int]$n){if($s.Length -gt $n){$s.Substring(0,$n)}else{$s.PadRight($n)}}
function DiffName{(@('Легко','Норма','Сложно'),@('Easy','Normal','Hard'))[($script:lang -ne 'RU')][$script:diff]}
function BgName{(@('Нет','Кирпичи','Звёзды','Сетка'),@('None','Bricks','Stars','Grid'))[($script:lang -ne 'RU')][$script:bgIdx]}
function Wv([int]$f,[int]$ms,[double]$v=0.26){$sr=22050;$n=[int]($sr*$ms/1000);$st=[IO.MemoryStream]::new();$bw=[IO.BinaryWriter]::new($st);$bw.Write([Text.Encoding]::ASCII.GetBytes('RIFF'));$bw.Write([int](36+$n*2));$bw.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt'));$bw.Write([byte]32);$bw.Write([int]16);$bw.Write([int16]1);$bw.Write([int16]1);$bw.Write([int]$sr);$bw.Write([int]($sr*2));$bw.Write([int16]2);$bw.Write([int16]16);$bw.Write([Text.Encoding]::ASCII.GetBytes('data'));$bw.Write([int]($n*2));for($i=0;$i -lt $n;$i++){$s=if([Math]::Sin(2*[Math]::PI*$f*$i/$sr)-ge 0){1}else{-1};$bw.Write([int16]($s*$v*(1-$i/$n)*32767))};$bw.Flush();$b=$st.ToArray();$bw.Dispose();$st.Dispose();$b}
$sx=@{hit=(Wv 620 25);brk=(Wv 780 32);bonus=(Wv 920 60);lose=(Wv 210 130);ok=(Wv 700 40)}
$sp=[Media.SoundPlayer]::new()
function Sfx([string]$k){if($script:snd){try{$sp.Stream=[IO.MemoryStream]::new($sx[$k]);$sp.Play()}catch{}}}
$esc=[char]27;$lw=-1;$lh=-1;$bgTick=0;$bgLastMs=0
function DrawGameBg([int]$cw,[int]$ch,[int]$ox,[int]$oy,[int]$bw,[int]$bh){
  if($script:bgIdx -eq 0){return}
  $now=[Environment]::TickCount
  if(($now-$script:bgLastMs) -lt 700){return}
  $script:bgLastMs=$now;$script:bgTick++;$t=$script:bgTick
  $pal=@("$esc[36m","$esc[32m","$esc[33m","$esc[92m","$esc[96m","$esc[93m")
  $col=$pal[$t % $pal.Count]
  $sb=[Text.StringBuilder]::new($cw*$ch);$rx=$ox+$bw
  for($y=0;$y -lt $ch;$y++){
    $maxX=if($y -eq ($ch-1)){$cw-1}else{$cw}
    if($script:bgIdx -eq 1){
      $sy=$y+$t
      if(($sy % 2) -eq 0){$full='-'*$maxX}
      else{$off=((([int]($sy/2) % 2)*3)+$t) % 6;$full=(((' '*$off)+'|'+(' '*(5-$off)))*([int]($maxX/6)+2)).Substring(0,$maxX)}
    }elseif($script:bgIdx -eq 2){
      $row=(' '*$maxX).ToCharArray()
      for($x=(($y*7)+($t % 19)) % 19;$x -lt $maxX;$x+=19){$row[$x]=if((($x+$y) % 2) -eq 0){'*'}else{'.'}}
      $full=-join $row
    }else{
      $sy=$y+$t
      if(($sy % 4) -eq 0){$full='-'*$maxX}
      else{$off=$t % 8;$full=(((' '*$off)+'|'+(' '*(7-$off)))*([int]($maxX/8)+2)).Substring(0,$maxX)}
    }
    if($y -ge $oy -and $y -lt ($oy+$bh)){
      if($ox -gt 0){[void]$sb.Append("$esc[$($y+1);1H$col$($full.Substring(0,[Math]::Min($ox,$maxX)))")}
      if($rx -lt $maxX){[void]$sb.Append("$esc[$($y+1);$($rx+1)H$col$($full.Substring($rx,$maxX-$rx))")}
    }else{[void]$sb.Append("$esc[$($y+1);1H$col$full")}
  }
  [void]$sb.Append("$esc[0m");[Console]::Write($sb.ToString())
}
function DrawBox([string]$title,[string[]]$body){
  $cw=[Console]::WindowWidth;$ch=[Console]::WindowHeight
  if($cw -ne $script:lw -or $ch -ne $script:lh){
    $script:lw=$cw;$script:lh=$ch;$script:bgLastMs=0
    try{$rw=$Host.UI.RawUI;$rw.BufferSize=New-Object Management.Automation.Host.Size($rw.WindowSize.Width,$rw.WindowSize.Height)}catch{}
    Clear-Host
  }
  $w=44;$inner=$w-2;$h=$body.Count+4
  $ox=[Math]::Max(0,[int](($cw-$w)/2));$oy=[Math]::Max(0,[int](($ch-$h)/2))
  DrawGameBg $cw $ch $ox $oy $w $h
  $hdr="$title [$($script:lang)]"
  $lines=@("$esc[35m+$('-'*$inner)+$esc[0m","$esc[35m|$esc[97m$(Pad ((' '*[Math]::Max(0,[int](($inner-$hdr.Length)/2)))+$hdr) $inner)$esc[35m|$esc[0m","$esc[35m+$('-'*$inner)+$esc[0m")
  foreach($ln in $body){
    $tr=$ln.Trim()
    $lines+="$esc[35m|$esc[97m$(Pad ((' '*[Math]::Max(0,[int](($inner-$tr.Length)/2)))+$tr) $inner)$esc[35m|$esc[0m"
  }
  $lines+="$esc[35m+$('-'*$inner)+$esc[0m"
  $sb=[Text.StringBuilder]::new()
  for($i=0;$i -lt $lines.Count;$i++){[void]$sb.Append("$esc[$($oy+1+$i);$($ox+1)H$($lines[$i])")}
  [Console]::CursorVisible=$false;[Console]::Write($sb.ToString())
}
function ReadKeyBg([string]$title,[string[]]$body){
  while($true){
    Start-Sleep -Milliseconds 120
    if([Console]::KeyAvailable){return [Console]::ReadKey($true).Key}
    if($script:bgIdx -gt 0){DrawBox $title $body}
  }
}
function SettingsMenu{
  $script:bgLastMs=0;Clear-Host
  while($true){
    $sn=if($script:snd){Tr 'Вкл' 'On'}else{Tr 'Выкл' 'Off'}
    $st=Tr 'НАСТРОЙКИ' 'SETTINGS'
    $b=@('',("[1] "+(Tr 'Сложность: ' 'Difficulty: ')+(DiffName)),("[2] "+(Tr 'Звук: ' 'Sound: ')+$sn),("[3] "+(Tr 'Язык: ' 'Language: ')+$script:lang),("[4] "+(Tr 'Фон: ' 'Background: ')+(BgName)),'',("[Esc] "+(Tr 'Назад' 'Back')),'')
    DrawBox $st $b
    $k=ReadKeyBg $st $b
    if($k -eq 'Escape'){Sfx 'ok';$script:bgLastMs=0;Clear-Host;return}
    elseif($k -in 'D1','NumPad1'){$script:diff=($script:diff+1) % 3;Sfx 'ok'}
    elseif($k -in 'D2','NumPad2'){$script:snd=-not $script:snd;Sfx 'ok'}
    elseif($k -in 'D3','NumPad3'){$script:lang=if($script:lang -eq 'RU'){'EN'}else{'RU'};[IO.File]::WriteAllText($script:langFile,$script:lang);Sfx 'ok'}
    elseif($k -in 'D4','NumPad4'){$script:bgIdx=($script:bgIdx+1) % 4;[IO.File]::WriteAllText($script:bgFile,[string]$script:bgIdx);$script:bgLastMs=0;Clear-Host;Sfx 'ok'}
  }
}
$bw=56;$bh=20;$colors=@("$esc[91m","$esc[93m","$esc[92m","$esc[96m")
function InitLevel([int]$lv){
  $g=@{};$rows=[Math]::Min(4,2+$lv)
  for($r=0;$r -lt $rows;$r++){for($c=0;$c -lt 10;$c++){$g["$r,$c"]=if($lv -ge 3 -and $r -eq 0){2}elseif($lv -eq 2 -and $r -eq 0 -and ($c % 2) -eq 0){2}else{1}}}
  $g
}
function SaveBest{$v=(Get-Variable -Name score -ValueOnly -ErrorAction SilentlyContinue);if($null -ne $v -and [int]$v -gt $script:best){$script:best=[int]$v;[IO.File]::WriteAllText($script:bestFile,[string]$script:best)}}
function PlayGame{
  $speed=@(0.72,0.88,1.08)[$script:diff];$basePw=@(12,10,8)[$script:diff]
  $pw=$basePw;$wideTicks=0;$gotFirst=$false;$score=0;$lives=3;$lvl=1;$state='play';$served=$false
  $px=[int](($bw-$pw)/2)
  $balls=@(@{x=[double]($px+[int]($pw/2));y=[double]($bh-3);vx=$speed*0.85;vy=-$speed})
  $drops=@();$bricks=InitLevel $lvl;$script:bgLastMs=0;Clear-Host
  while($true){
    while([Console]::KeyAvailable){
      $k=[Console]::ReadKey($true).Key
      if($k -eq 'M'){$script:snd=-not $script:snd;Sfx 'ok'}
      elseif($k -in 'P','Escape'){
        Sfx 'ok'
        while($true){
          $pt=Tr 'ПАУЗА' 'PAUSED'
          $pb=@('',("[1] "+(Tr 'Продолжить' 'Resume')),("[2] "+(Tr 'Перезапустить уровень' 'Restart level')),("[3] "+(Tr 'Начать заново (ур. 1)' 'Restart game (Lv. 1)')),("[4] "+(Tr 'Настройки' 'Settings')),("[5] "+(Tr 'Главное меню' 'Main menu')),'')
          DrawBox $pt $pb
          $pk=ReadKeyBg $pt $pb
          if($pk -in 'D1','NumPad1','P','Escape'){Sfx 'ok';$script:bgLastMs=0;Clear-Host;break}
          elseif($pk -in 'D2','NumPad2'){$pw=$basePw;$wideTicks=0;$state='play';$served=$false;$drops=@();$lives=[Math]::Max(1,$lives);$px=[int](($bw-$pw)/2);$balls=@(@{x=[double]($px+[int]($pw/2));y=[double]($bh-3);vx=$speed*0.85;vy=-$speed});$bricks=InitLevel $lvl;$script:bgLastMs=0;Sfx 'ok';Clear-Host;break}
          elseif($pk -in 'D3','NumPad3'){SaveBest;Sfx 'ok';return 'restart'}
          elseif($pk -in 'D4','NumPad4'){Sfx 'ok';SettingsMenu}
          elseif($pk -in 'D5','NumPad5'){SaveBest;Sfx 'ok';$script:bgLastMs=0;Clear-Host;return 'menu'}
        }
      }elseif($k -eq 'Spacebar' -and $state -eq 'play' -and -not $served){$served=$true;Sfx 'hit'}
      elseif($k -eq 'R'){$pw=$basePw;$wideTicks=0;$state='play';$served=$false;$drops=@();$lives=[Math]::Max(1,$lives);$px=[int](($bw-$pw)/2);$balls=@(@{x=[double]($px+[int]($pw/2));y=[double]($bh-3);vx=$speed*0.85;vy=-$speed});$bricks=InitLevel $lvl;$script:bgLastMs=0;Sfx 'ok';Clear-Host}
      elseif($k -in 'LeftArrow','A' -and $state -eq 'play'){$px=[Math]::Max(1,$px-3);if(-not $served){$balls[0].x=[double]($px+[int]($pw/2))}}
      elseif($k -in 'RightArrow','D' -and $state -eq 'play'){$px=[Math]::Min($bw-1-$pw,$px+3);if(-not $served){$balls[0].x=[double]($px+[int]($pw/2))}}
    }
    if($state -eq 'play'){
      if($wideTicks -gt 0){$wideTicks--;if($wideTicks -eq 0){$pw=$basePw;$px=[Math]::Min($bw-1-$pw,$px)}}
      $nd=@()
      foreach($d in $drops){
        $ny=$d.y+0.42;$iyD=[int][Math]::Round($ny)
        if($iyD -eq ($bh-2) -and $d.x -ge $px -and $d.x -lt ($px+$pw)){
          $score+=15;SaveBest;Sfx 'bonus'
          if(-not $gotFirst){$gotFirst=$true;$pw=[Math]::Min(16,$basePw+4);$wideTicks=220;$px=[Math]::Min($bw-1-$pw,$px)}
          else{$src=$balls[0];for($m=0;$m -lt 2 -and $balls.Count -lt 5;$m++){$dir=if((($balls.Count+$m) % 2) -eq 0){1}else{-1};$balls+=@{x=[double]$src.x;y=[double][Math]::Min($bh-3,$src.y);vx=($speed*(0.65+0.25*$m))*$dir;vy=-$speed}}}
        }elseif($iyD -lt ($bh-1)){$nd+=@{x=$d.x;y=$ny}}
      }
      $drops=$nd
      if($served){
        $alive=@()
        foreach($b in $balls){
          $b.x+=$b.vx;$b.y+=$b.vy
          if($b.x -le 1){$b.x=1;$b.vx=[Math]::Abs($b.vx);Sfx 'hit'}
          if($b.x -ge ($bw-2)){$b.x=$bw-2;$b.vx=-[Math]::Abs($b.vx);Sfx 'hit'}
          if($b.y -le 1){$b.y=1;$b.vy=[Math]::Abs($b.vy);Sfx 'hit'}
          $ix=[int][Math]::Round($b.x);$iy=[int][Math]::Round($b.y)
          if($iy -ge 2 -and $iy -le 5 -and $ix -ge 3 -and $ix -le 52){
            $br=$iy-2;$rx=$ix-3;$bc=[int][Math]::Floor($rx/5);$key="$br,$bc"
            if($bc -ge 0 -and $bc -lt 10 -and ($rx % 5) -lt 4 -and $bricks.ContainsKey($key)){
              $bricks[$key]--
              if($bricks[$key] -le 0){$bricks.Remove($key);$score+=10;SaveBest;Sfx 'brk';if((Get-Random -Maximum 5) -eq 0){$drops+=@{x=(3+$bc*5+1);y=[double]$iy}}}
              else{$score+=5;SaveBest;Sfx 'hit'}
              $b.vy=-$b.vy
            }
          }
          if($iy -ge ($bh-2) -and $b.vy -gt 0 -and $ix -ge $px -and $ix -lt ($px+$pw)){
            $rel=(($ix-$px)/[double]($pw-1))-0.5
            $b.vx=[Math]::Max(-$speed*1.3,[Math]::Min($speed*1.3,$rel*2.3*$speed))
            if([Math]::Abs($b.vx) -lt 0.3){$b.vx=if($b.vx -lt 0){-0.4}else{0.4}}
            $b.vy=-$speed;$b.y=[double]($bh-3);Sfx 'hit'
          }
          if($b.y -lt ($bh-1)){$alive+=$b}
        }
        $balls=$alive
        if($bricks.Count -eq 0 -and $balls.Count -gt 0){
          if($lvl -lt 3){$lvl++;$drops=@();$bricks=InitLevel $lvl;$served=$false;$balls=@(@{x=[double]($px+[int]($pw/2));y=[double]($bh-3);vx=$speed*0.85;vy=-$speed});Sfx 'bonus'}
          else{$state='win';Sfx 'bonus'}
        }elseif($balls.Count -eq 0){
          $lives--;$drops=@();Sfx 'lose'
          if($lives -le 0){$state='lose';SaveBest}
          else{$served=$false;$balls=@(@{x=[double]($px+[int]($pw/2));y=[double]($bh-3);vx=$speed*0.85;vy=-$speed})}
        }
      }
    }
    $cw=[Console]::WindowWidth;$ch=[Console]::WindowHeight
    if($cw -ne $script:lw -or $ch -ne $script:lh){$script:lw=$cw;$script:lh=$ch;$script:bgLastMs=0;Clear-Host}
    $ox=[Math]::Max(0,[int](($cw-$bw)/2));$oy=[Math]::Max(0,[int](($ch-($bh+3))/2))
    DrawGameBg $cw $ch $ox $oy $bw ($bh+2)
    $sb=[Text.StringBuilder]::new()
    $sn=if($script:snd){Tr 'ВКЛ' 'ON'}else{Tr 'ВЫКЛ' 'OFF'}
    $hud=Tr "BREAKOUT Ур:$lvl Оч:$score Рек:$best Ж:$lives Зв:$sn" "BREAKOUT Lv:$lvl Sc:$score Best:$best HP:$lives Snd:$sn"
    [void]$sb.Append("$esc[$($oy+1);$($ox+1)H$esc[93m$(Pad $hud $bw)$esc[0m")
    $bm=@{};foreach($b in $balls){$bm["$([int][Math]::Round($b.x)),$([int][Math]::Round($b.y))"]=$true}
    $dm=@{};foreach($d in $drops){$dm["$([int]$d.x),$([int][Math]::Round($d.y))"]=$true}
    for($y=0;$y -lt $bh;$y++){
      [void]$sb.Append("$esc[$($oy+2+$y);$($ox+1)H")
      if($y -eq 0 -or $y -eq ($bh-1)){[void]$sb.Append("$esc[96m+$('-'*($bw-2))+$esc[0m");continue}
      $ln=[Text.StringBuilder]::new($bw+64);[void]$ln.Append("$esc[96m|");$cc=''
      for($x=1;$x -lt ($bw-1);$x++){
        $xy="$x,$y";$co=' ';$wc=''
        if($state -eq 'play' -and $bm.ContainsKey($xy)){$co='O';$wc="$esc[97m"}
        elseif($dm.ContainsKey($xy)){$co='+';$wc="$esc[93m"}
        elseif($y -eq ($bh-2) -and $x -ge $px -and $x -lt ($px+$pw)){$co='=';$wc="$esc[92m"}
        elseif($y -ge 2 -and $y -le 5 -and $x -ge 3 -and $x -le 52){
          $br=$y-2;$rx=$x-3;$bc=[int][Math]::Floor($rx/5);$key="$br,$bc"
          if($bc -lt 10 -and ($rx % 5) -lt 4 -and $bricks.ContainsKey($key)){$co=if($bricks[$key] -gt 1){'#'}else{'='};$wc=$colors[$br]}
        }
        if($wc -ne '' -and $wc -ne $cc){[void]$ln.Append($wc);$cc=$wc}
        [void]$ln.Append($co)
      }
      [void]$ln.Append("$esc[96m|$esc[0m");[void]$sb.Append($ln.ToString())
    }
    $foot=if($state -eq 'win'){Tr 'ПОБЕДА! R — уровень | P/Esc — пауза' 'YOU WIN! R — level | P/Esc — pause'}
    elseif($state -eq 'lose'){Tr 'ПРОИГРЫШ! R — уровень | P/Esc — пауза' 'GAME OVER! R — level | P/Esc — pause'}
    elseif(-not $served){Tr 'Space — подача | A/D или Стрелки | P пауза | M звук' 'Space — serve | A/D or Arrows | P pause | M sound'}
    else{Tr 'A/D или Стрелки | P пауза | M звук | R уровень' 'A/D or Arrows | P pause | M sound | R level'}
    [void]$sb.Append("$esc[$($oy+2+$bh);$($ox+1)H$esc[97m$(Pad $foot $bw)$esc[0m")
    [Console]::CursorVisible=$false;[Console]::Write($sb.ToString())
    Start-Sleep -Milliseconds 48
  }
}
Clear-Host
while($true){
  $sn=if($script:snd){Tr 'Вкл' 'On'}else{Tr 'Выкл' 'Off'}
  $mb=@('',((Tr 'Рекорд: ' 'Best: ')+$script:best+' | '+(DiffName)+' | '+(Tr 'Звук: ' 'Sound: ')+$sn),'',("[1] "+(Tr 'Играть' 'Play')),("[2] "+(Tr 'Настройки' 'Settings')),("[Esc] "+(Tr 'Выход' 'Exit')),'')
  DrawBox 'NEON BREAKOUT' $mb
  $mk=ReadKeyBg 'NEON BREAKOUT' $mb
  if($mk -in 'D1','NumPad1'){Sfx 'ok';while((PlayGame) -eq 'restart'){}}
  elseif($mk -in 'D2','NumPad2'){Sfx 'ok';SettingsMenu}
  elseif($mk -eq 'Escape'){SaveBest;Sfx 'ok';Clear-Host;[Console]::CursorVisible=$true;exit}
}