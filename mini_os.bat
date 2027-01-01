@echo off
chcp 65001 >nul
title NEON OS
powershell -NoProfile -ExecutionPolicy Bypass -Command "$l=[IO.File]::ReadAllLines('%~f0',[Text.Encoding]::UTF8);$i=[array]::IndexOf($l,'###PS###');iex(($l[($i+1)..($l.Length-1)])-join[Environment]::NewLine)"
if %errorlevel% neq 0 pause
exit /b
###PS###
[Console]::CursorVisible=$false;[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type -Namespace W -Name C -MemberDefinition '[DllImport("kernel32.dll")]public static extern IntPtr GetConsoleWindow();[DllImport("kernel32.dll")]public static extern IntPtr GetStdHandle(int n);[DllImport("kernel32.dll")]public static extern bool GetConsoleMode(IntPtr h,out uint m);[DllImport("kernel32.dll")]public static extern bool SetConsoleMode(IntPtr h,uint m);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int n);[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern void keybd_event(byte v,byte s,uint f,UIntPtr e);'
$hi=[W.C]::GetStdHandle(-10);$cm=0;[void][W.C]::GetConsoleMode($hi,[ref]$cm);[void][W.C]::SetConsoleMode($hi,($cm -band (-bnot 0x40)) -bor 0x80)
$hw=[W.C]::GetConsoleWindow()
if($hw -ne [IntPtr]::Zero){
  Add-Type -Name Full -Namespace W -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int n); [DllImport("kernel32.dll")] public static extern bool SetConsoleDisplayMode(IntPtr h, uint m, out uint d);'
  [uint32]$dm=0
  [void][W.Full]::SetConsoleDisplayMode([W.Full]::GetStdHandle(-11),1,[ref]$dm)
  Start-Sleep -Milliseconds 180
  try{
    $rw=$Host.UI.RawUI
    $rw.BufferSize=New-Object Management.Automation.Host.Size($rw.WindowSize.Width,$rw.WindowSize.Height)
  }catch{}
}
$root=[Environment]::GetFolderPath('Desktop')
$notesDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes'
function Wv([int]$f,[int]$ms,[double]$v=0.30){$sr=22050;$n=[int]($sr*$ms/1000);$st=[IO.MemoryStream]::new();$bw=[IO.BinaryWriter]::new($st);$bw.Write([Text.Encoding]::ASCII.GetBytes('RIFF'));$bw.Write([int](36+$n*2));$bw.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt'));$bw.Write([byte]32);$bw.Write([int]16);$bw.Write([int16]1);$bw.Write([int16]1);$bw.Write([int]$sr);$bw.Write([int]($sr*2));$bw.Write([int16]2);$bw.Write([int16]16);$bw.Write([Text.Encoding]::ASCII.GetBytes('data'));$bw.Write([int]($n*2));for($i=0;$i -lt $n;$i++){$s=if([Math]::Sin(2*[Math]::PI*$f*$i/$sr)-ge 0){1}else{-1};$bw.Write([int16]($s*$v*(1-$i/$n)*32767))};$bw.Flush();$b=$st.ToArray();$bw.Dispose();$st.Dispose();$b}
$sx=@{boot=(Wv 520 140 0.28);ok=(Wv 740 55 0.25);err=(Wv 210 140 0.28)}
$sp=[Media.SoundPlayer]::new();$snd=$true;$lang='RU';$ti=0;$w=76;$h=22;$lw=-1;$lh=-1
$disco=$false;$dTheme=0;$globalTick=0
$langFile=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes\lang.txt'
if(Test-Path -LiteralPath $langFile){
  $lv=([IO.File]::ReadAllText($langFile)).Trim()
  if($lv -eq 'RU' -or $lv -eq 'EN'){$lang=$lv}
}
$e=[char]27;$c0="$e[0m";$cW="$e[97m";$cD="$e[90m"
$themes=@(@{n='Neon';a="$e[96m";b="$e[95m";h="$e[93m"},@{n='Matrix';a="$e[92m";b="$e[32m";h="$e[97m"},@{n='Amber';a="$e[93m";b="$e[33m";h="$e[97m"})
function Sfx([string]$k){if($script:snd){try{$sp.Stream=[IO.MemoryStream]::new($sx.Item($k));$sp.Play()}catch{}}}
function Tr([string]$ru,[string]$en){if($script:lang -eq 'RU'){$ru}else{$en}}
function Pad([string]$s,[int]$n){if($s.Length -gt $n){$s.Substring(0,$n)}else{$s.PadRight($n)}}
function ReadKeyLive([string]$title,[string[]]$body,[string]$bar){
  while($true){
    Start-Sleep -Milliseconds 120
    if([Console]::KeyAvailable){return [Console]::ReadKey($true)}
    Frame $title $body $bar
  }
}
$wallDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Walls'
$wallFile=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Notes\wall.txt'
$wallIdx=0;$wallTick=0;$wallCacheKey='';$wallCacheLines=@();$wallDrawnKey=''
function SaveWall{
  $ldir=Split-Path -Parent $script:wallFile
  if(-not (Test-Path -LiteralPath $ldir)){[void](New-Item -ItemType Directory -Path $ldir)}
  [IO.File]::WriteAllText($script:wallFile,[string]$script:wallIdx)
}
if(Test-Path -LiteralPath $wallFile){
  $wv=([IO.File]::ReadAllText($wallFile)).Trim()
  if($wv -match '^\d+$'){$wallIdx=[int]$wv}
}
function GetWallFiles{
  if(-not (Test-Path -LiteralPath $script:wallDir)){[void](New-Item -ItemType Directory -Path $script:wallDir)}
  @(Get-ChildItem -LiteralPath $script:wallDir -File -ErrorAction SilentlyContinue | Where-Object {$_.Extension -match '^\.(png|jpg|jpeg|bmp)$'} | Select-Object -First 8)
}
function GetWallLabel{
  $built=if($script:lang -eq 'RU'){@('Нет','Звёзды','Матрица','Сетка')}else{@('None','Stars','Matrix','Grid')}
  if($script:wallIdx -lt 4){return $built[$script:wallIdx]}
  $wf=GetWallFiles
  $fi=$script:wallIdx-4
  if($fi -lt $wf.Count){return $wf[$fi].Name}
  $script:wallIdx=0
  return $built[0]
}
function BuildImageWall([string]$path,[int]$cw,[int]$ch){
  Add-Type -AssemblyName System.Drawing
  $bmp=[Drawing.Bitmap]::new($path)
  $ph=$ch*2
  $scaled=[Drawing.Bitmap]::new($bmp,$cw,$ph)
  $bmp.Dispose()
  $esc=[char]27
  $out=[string[]]::new($ch)
  for($y=0;$y -lt $ch;$y++){
    $sb=[Text.StringBuilder]::new()
    for($x=0;$x -lt $cw;$x++){
      $c1=$scaled.GetPixel($x,$y*2)
      $c2=$scaled.GetPixel($x,$y*2+1)
      [void]$sb.Append("$esc[38;2;$($c1.R);$($c1.G);$($c1.B)m$esc[48;2;$($c2.R);$($c2.G);$($c2.B)m$([char]0x2580)")
    }
    [void]$sb.Append("$esc[0m")
    $out[$y]=$sb.ToString()
  }
  $scaled.Dispose()
  return $out
}
function DrawWallpaper([int]$cw,[int]$ch,[int]$bx,[int]$by,[int]$bw,[int]$bh){
  [Console]::BackgroundColor='Black'
  if($script:wallIdx -ge 4){
    $wf=GetWallFiles
    $fi=$script:wallIdx-4
    if($fi -lt $wf.Count){
      $key="$($wf[$fi].FullName)|$cw|$ch"
      if($script:wallCacheKey -ne $key){
        $script:wallCacheLines=BuildImageWall $wf[$fi].FullName $cw $ch
        $script:wallCacheKey=$key
        $script:wallDrawnKey=''
      }
      if($script:wallDrawnKey -eq $key){return}
      for($y=0;$y -lt $ch;$y++){
        $ln=$script:wallCacheLines[$y]
        [Console]::SetCursorPosition(0,$y)
        [Console]::Write($ln)
      }
      $script:wallDrawnKey=$key
      return
    }
  }
  $script:wallTick++
  $t=$script:wallTick
  $esc=[char]27
  $sb=[Text.StringBuilder]::new($cw*$ch*2)
  $rx=$bx+$bw
  for($y=0;$y -lt $ch;$y++){
    $ph=($t*0.08)+($y*0.16)
    $r=[int](127+115*[Math]::Sin($ph))
    $g=[int](185+65*[Math]::Sin($ph+1.7))
    $b=[int](45+35*[Math]::Sin($ph+3.5))
    $col="$esc[38;2;$r;$g;$($b)m"
    $maxX=if($y -eq ($ch-1)){$cw-1}else{$cw}
    if($script:wallIdx -eq 1){
      $row=(' '*$maxX).ToCharArray()
      $shift=$t % 17
      for($x=(($y*5)+$shift) % 17;$x -lt $maxX;$x+=17){
        $row[$x]=if((($x+$y) % 2) -eq 0){'*'}else{'.'}
      }
      $full=-join $row
    }elseif($script:wallIdx -eq 2){
      $sy=($y-$t+10000) % $ch
      $pat="$([char](48+(($sy+$y) % 2))) "
      $full=($pat*([int]($maxX/2)+2)).Substring(0,$maxX)
    }else{
      $sy=($y+$t) % $ch
      if(($sy % 4) -eq 0){
        $full='-'*$maxX
      }else{
        $off=$t % 8
        $pat=(' '*$off)+'|'+(' '*(7-$off))
        $full=($pat*([int]($maxX/8)+2)).Substring(0,$maxX)
      }
    }
    if($y -ge $by -and $y -lt ($by+$bh)){
      if($bx -gt 0){[void]$sb.Append("$esc[$($y+1);1H$col$($full.Substring(0,[Math]::Min($bx,$maxX)))")}
      if($rx -lt $maxX){[void]$sb.Append("$esc[$($y+1);$($rx+1)H$col$($full.Substring($rx,$maxX-$rx))")}
    }else{
      [void]$sb.Append("$esc[$($y+1);1H$col$full")
    }
  }
  [void]$sb.Append("$esc[0m")
  [Console]::Write($sb.ToString())
}
function AppWalls{
  while($true){
    $wf=GetWallFiles
    $built=if($script:lang -eq 'RU'){@('Нет (чёрный фон)','Звёзды','Матрица','Сетка')}else{@('None (black)','Stars','Matrix','Grid')}
    $b=@((Tr 'Папка: Документы\NEON_OS_Walls (.png / .jpg / .bmp)' 'Folder: Documents\NEON_OS_Walls (.png / .jpg / .bmp)'),'')
    for($i=0;$i -lt 4;$i++){
      $mk=if($script:wallIdx -eq $i){' <--'}else{''}
      $b+="  [$($i+1)] $($built[$i])$mk"
    }
    for($i=0;$i -lt [Math]::Min(5,$wf.Count);$i++){
      $idx=4+$i
      $mk=if($script:wallIdx -eq $idx){' <--'}else{''}
      $b+="  [$($idx+1)] $($wf[$i].Name)$mk"
    }
    $b+=''
    $b+=(Tr '[O] Открыть папку   [Esc] Назад' '[O] Open folder   [Esc] Back')
    $wt=Tr 'ОБОИ' 'WALLPAPERS'
    $wb=Tr '1-9 выбрать | O папка | Esc назад' '1-9 pick | O folder | Esc back'
    Frame $wt $b $wb
    $k=(ReadKeyLive $wt $b $wb).Key
    if($k -eq 'Escape' -or $k -eq 'M'){Sfx 'ok';break}
    if($k -eq 'O'){Start-Process explorer.exe $script:wallDir;Sfx 'ok'}
    elseif($k.ToString() -match '^(D|NumPad)([1-9])$'){
      $pick=[int]$Matches[2]-1
      if($pick -lt (4+[Math]::Min(5,$wf.Count))){
        $script:wallIdx=$pick;$script:wallCacheKey='';$script:wallDrawnKey='';$script:lw=-1
        SaveWall
        [Console]::BackgroundColor='Black';Sfx 'ok'
      }
    }
  }
}
$mediaDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Media'
function AppMedia{
  if(-not (Test-Path -LiteralPath $script:mediaDir)){[void](New-Item -ItemType Directory -Path $script:mediaDir)}
  while($true){
    $files=@(Get-ChildItem -LiteralPath $script:mediaDir -File -ErrorAction SilentlyContinue | Where-Object {$_.Extension -match '^\.(png|jpg|jpeg|bmp|mp4|avi|mkv|wmv|mov)$'} | Select-Object -First 8)
    $b=@((Tr 'Папка: Документы\NEON_OS_Media' 'Folder: Documents\NEON_OS_Media'),'')
    if($files.Count -eq 0){
      $b+=(Tr 'Файлов пока нет — нажми O и закинь фото/видео' 'No files yet — press O and drop photos/videos')
    }else{
      for($i=0;$i -lt $files.Count;$i++){
        $f=$files[$i]
        $tag=if($f.Extension -match '^\.(png|jpg|jpeg|bmp)$'){'[IMG] '}else{'[VID] '}
        $b+="  [$($i+1)] $tag$($f.Name)"
      }
    }
    $b+=''
    $b+=(Tr '[O] Открыть папку   [Esc] Назад' '[O] Open folder   [Esc] Back')
    $mt=Tr 'ФОТО И ВИДЕО' 'PHOTOS & VIDEOS'
    $mb=Tr '1-8 открыть | O папка | Esc назад' '1-8 open | O folder | Esc back'
    Frame $mt $b $mb
    $k=(ReadKeyLive $mt $b $mb).Key
    if($k -eq 'Escape' -or $k -eq 'M'){Sfx 'ok';break}
    if($k -eq 'O'){Start-Process explorer.exe $script:mediaDir;Sfx 'ok'}
    elseif($k.ToString() -match '^(D|NumPad)([1-8])$'){
      $idx=[int]$Matches[2]-1
      if($idx -lt $files.Count){
        $f=$files[$idx]
        if($f.Extension -match '^\.(png|jpg|jpeg|bmp)$'){
          $cw=[Math]::Min([Console]::WindowWidth,[Console]::BufferWidth)
          $ch=[Console]::WindowHeight
          $lines=BuildImageWall $f.FullName $cw $ch
          $esc=[char]27
          $sb=[Text.StringBuilder]::new($cw*$ch*16)
          for($y=0;$y -lt $ch;$y++){
            $ln=$lines[$y]
            if($y -eq ($ch-1) -and $cw -gt 1){
              $cut=$ln.LastIndexOf("$esc[38;")
              if($cut -gt 0){$ln=$ln.Substring(0,$cut)+"$esc[0m"}
            }
            [void]$sb.Append("$esc[$($y+1);1H$ln")
          }
          [Console]::Write($sb.ToString())
          $vk=[Console]::ReadKey($true).Key
          if($vk -eq 'O'){Start-Process $f.FullName}
          $script:wallDrawnKey='';$script:lw=-1
          if($script:wallIdx -eq 0 -and -not $script:disco){[Console]::BackgroundColor='Black';Clear-Host}
          Sfx 'ok'
        }else{
          Start-Process $f.FullName
          Sfx 'ok'
        }
      }
    }
  }
}
function DiscoFrame([int]$tick,[string]$title,[string[]]$body,[string]$foot){
  $palettes=@(
    @([ConsoleColor]'Cyan',[ConsoleColor]'Yellow',[ConsoleColor]'Green',[ConsoleColor]'White'),
    @([ConsoleColor]'Red',[ConsoleColor]'Green',[ConsoleColor]'Yellow',[ConsoleColor]'Cyan'),
    @([ConsoleColor]'Yellow',[ConsoleColor]'DarkYellow',[ConsoleColor]'Red',[ConsoleColor]'White')
  )
  $bgs=@([ConsoleColor]'Black')
  $mode=$script:dTheme % 3
  $pal=$palettes[$mode]
  $cw=[Math]::Min([Console]::WindowWidth,[Console]::BufferWidth)
  $ch=[Console]::WindowHeight
  $bw=76
  $rows=18
  $bh=24
  $bx=[Math]::Max(0,[int](($cw-$bw)/2))
  $by=[Math]::Max(0,[int](($ch-24)/2))
  $midX=[int]($cw/2)
  [Console]::BackgroundColor=$bgs[[int]($tick/6) % $bgs.Count]
  for($y=0;$y -lt $ch;$y++){
    $inB=($y -ge $by -and $y -lt ($by+$bh))
    $row=[char[]]::new($cw)
    for($x=0;$x -lt $cw;$x++){
      if($inB -and $x -ge $bx -and $x -lt ($bx+$bw)){$row[$x]=' ';continue}
      if($mode -eq 0){
        if(($x % 3) -ne 2){
          $barH=3+(([Math]::Abs(($x*5)+($tick*3)) + [Math]::Abs($x-$midX)) % [Math]::Max(4,($ch-3)))
          if($y -ge ($ch-$barH)){
            $row[$x]=if($y -eq ($ch-$barH)){[char]0x2593}else{[char]0x2588}
          }else{$row[$x]=' '}
        }else{$row[$x]=' '}
      }elseif($mode -eq 1){
        $beamL=[Math]::Abs(($x-4)-($ch-$y)*(1+(($tick % 3)*0.4)))
        $beamR=[Math]::Abs(($cw-5-$x)-($ch-$y)*(1+((($tick+1) % 3)*0.4)))
        if($y -lt 3 -and [Math]::Abs($x-$midX) -le (3-$y)){
          $row[$x]=if((($x+$y+$tick) % 2) -eq 0){'O'}else{'*'}
        }elseif($beamL -lt 2.0){
          $row[$x]='/'
        }elseif($beamR -lt 2.0){
          $row[$x]='\'
        }elseif((($x+$y+$tick) % 19) -eq 0){
          $row[$x]='+'
        }else{$row[$x]=' '}
      }else{
        $dx=($x-$midX)/2.0
        $dy=$y-($by-1)
        if($y -lt $by -and ($dx*$dx+$dy*$dy) -le 26){
          $row[$x]=if(($y % 2) -eq 0){'='}else{'#'}
        }elseif($y -ge ($by+$bh-2)){
          $gridY=($y+$tick) % 3
          if($gridY -eq 0){$row[$x]='='}
          elseif(([Math]::Abs($x-$midX) % [Math]::Max(3,($y-$by+3))) -eq 0){$row[$x]=if($x -lt $midX){'/'}else{'\'}}
          else{$row[$x]=' '}
        }else{
          $row[$x]=if((($x*3+$y*7) % 37) -eq 0){'.'}else{' '}
        }
      }
    }
    [Console]::SetCursorPosition(0,$y)
    [Console]::ForegroundColor=$pal[($y+$tick) % $pal.Count]
    $outLine=-join $row
    if($y -eq ($ch-1) -and $outLine.Length -gt 1){$outLine=$outLine.Substring(0,$outLine.Length-1)}
    [Console]::Write($outLine)
  }
  $fc=$pal[$tick % $pal.Count]
  $tc=$pal[($tick+1) % $pal.Count]
  $hr='-'*($bw-2)
  [Console]::SetCursorPosition($bx,$by)
  [Console]::ForegroundColor=$fc
  [Console]::Write('+'+$hr+'+')
  $clk=(Get-Date).ToString('HH:mm:ss')
  $tStr=(' '+$title+' ').PadRight($bw-12)+$clk+'  '
  [Console]::SetCursorPosition($bx,$by+1)
  [Console]::ForegroundColor=$fc;[Console]::Write('|')
  [Console]::ForegroundColor=$tc;[Console]::Write($tStr.Substring(0,$bw-2))
  [Console]::ForegroundColor=$fc;[Console]::Write('|')
  [Console]::SetCursorPosition($bx,$by+2)
  [Console]::ForegroundColor=$fc;[Console]::Write('+'+('-'*($bw-2))+'+')
  for($i=0;$i -lt $rows;$i++){
    $raw=if($i -lt $body.Count){$body[$i]}else{''}
    $ln=Pad (' '+$raw) ($bw-2)
    [Console]::SetCursorPosition($bx,$by+3+$i)
    [Console]::ForegroundColor=$fc;[Console]::Write('|')
    [Console]::ForegroundColor=$pal[($i+$tick+2) % $pal.Count];[Console]::Write($ln)
    [Console]::ForegroundColor=$fc;[Console]::Write('|')
  }
  $fl=Pad (' '+$foot) ($bw-2)
  [Console]::SetCursorPosition($bx,$by+3+$rows)
  [Console]::ForegroundColor=$fc;[Console]::Write('+'+('-'*($bw-2))+'+')
  [Console]::SetCursorPosition($bx,$by+4+$rows)
  [Console]::ForegroundColor=$fc;[Console]::Write('|')
  [Console]::ForegroundColor=$tc;[Console]::Write($fl)
  [Console]::ForegroundColor=$fc;[Console]::Write('|')
  [Console]::SetCursorPosition($bx,$by+5+$rows)
  [Console]::ForegroundColor=$fc;[Console]::Write('+'+$hr+'+')
}
function Frame([string]$title,[string[]]$body,[string]$bar){
  if($script:disco){
    $script:globalTick++
    DiscoFrame $script:globalTick $title $body $bar
    return
  }
  $cw=[Console]::WindowWidth;$ch=[Console]::WindowHeight
  if($cw -ne $script:lw -or $ch -ne $script:lh){$script:lw=$cw;$script:lh=$ch;$script:wallDrawnKey='';Clear-Host}
  if($script:wallIdx -gt 0){DrawWallpaper $cw $ch ([Math]::Max(0,[int](($cw-$w)/2))) ([Math]::Max(0,[int](($ch-($h+2))/2))) $w ($h+2)}
  $th=$themes.Get($script:ti);$px=' '*[Math]::Max(0,[int](($cw-$w)/2));$py=[Math]::Max(0,[int](($ch-($h+2))/2))
  $clk=(Get-Date).ToString('HH:mm:ss')
  $hdr=(' '+$title+' ').PadRight($w-12)+$clk+'  '
  $left=[Math]::Max(0,[int](($cw-$w)/2))
  $lines=@(
    ($th.a+'+'+('-'*($w-2))+'+'+$c0),
    ($th.a+'|'+$th.h+(Pad $hdr ($w-2))+$th.a+'|'+$c0),
    ($th.a+'+'+('-'*($w-2))+'+'+$c0)
  )
  for($r=0;$r -lt ($h-4);$r++){
    $ln=if($r -lt $body.Count){$body.Get($r)}else{''}
    $lines+=($th.a+'|'+[char]27+'[97m'+(Pad (' '+$ln) ($w-2))+$th.a+'|'+$c0)
  }
  $lines+=($th.a+'+'+('-'*($w-2))+'+'+$c0)
  $lines+=($th.b+'|'+[char]27+'[97m'+(Pad (' '+$bar) ($w-2))+$th.b+'|'+$c0)
  $lines+=($th.b+'+'+('-'*($w-2))+'+'+$c0)
  for($i=0;$i -lt $lines.Count;$i++){
    [Console]::SetCursorPosition($left,$py+$i)
    [Console]::Write($lines[$i])
  }
}
function Boot{
  $e=[char]27;$wT="$e[97m";$gT="$e[92m";$dT="$e[90m";$r0="$e[0m"
  $os=Get-CimInstance Win32_OperatingSystem
  $cpu=(Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
  $gpu=(Get-CimInstance Win32_VideoController | Select-Object -First 1).Name.Trim()
  $mb=[Math]::Round($os.TotalVisibleMemorySize/1024)
  Clear-Host
  Sfx 'ok'
  Write-Host "${wT}NEON BIOS v1.7  (C) 2026 MrFun Systems${r0}"
  Write-Host "${dT}------------------------------------------------------------${r0}"
  Write-Host "${wT}CPU : $cpu${r0}"
  Write-Host "${wT}GPU : $gpu${r0}"
  foreach($step in @(0.25,0.5,0.75,1)){
    $cur=[int]($mb*$step)
    [Console]::SetCursorPosition(0,4)
    Write-Host "${wT}Memory Test : ${cur} MB / ${mb} MB   ${r0}"
    Start-Sleep -Milliseconds 65
  }
  $mods=@('kernel.ps1','console.ansi','sound.pcm','notes.fs','theme.cfg')
  foreach($m in $mods){
    Write-Host ("${wT}Init module " + $m.PadRight(16) + "${gT}[ OK ]${r0}")
    Start-Sleep -Milliseconds 70
  }
  Start-Sleep -Milliseconds 180
  Clear-Host;$script:lw=-1
  Sfx 'boot'
  for($p=1;$p -le 10;$p++){
    $fill=('#'*($p*3))+('.'*(30-$p*3))
    $b=@('','','   N E O N   O S   v1.7','',('   '+(Tr 'Загрузка ядра...' 'Loading kernel...')),('   ['+$fill+'] '+($p*10)+'%'))
    Frame 'BOOT' $b ('RU / EN  |  '+$themes.Get($script:ti).n)
    Start-Sleep -Milliseconds 65
  }
}
function AppNotes{
  if(-not (Test-Path -LiteralPath $notesDir)){[void](New-Item -ItemType Directory -Path $notesDir)}
  while($true){
    $files=@(Get-ChildItem -LiteralPath $notesDir -Filter '*.txt' -ErrorAction SilentlyContinue)
    $b=@((Tr 'Папка: Документы\NEON_OS_Notes\' 'Folder: Documents\NEON_OS_Notes\'),'')
    for($i=0;$i -lt [Math]::Min(8,$files.Count);$i++){$b+=('['+($i+1)+'] '+$files.Get($i).Name)}
    if($files.Count -eq 0){$b+=(Tr '(пока нет заметок)' '(no notes yet)')}
    $b+='';$b+=(Tr '[N] Новая   [D] Удалить   [Esc/M] Назад' '[N] New   [D] Delete   [Esc/M] Back')
    $nt=Tr 'БЛОКНОТ' 'NOTEPAD'
    $nb=Tr '1-8 открыть | N новая | D удалить | Esc назад' '1-8 open | N new | D delete | Esc back'
    Frame $nt $b $nb
    $k=(ReadKeyLive $nt $b $nb).Key
    if($k -eq 'Escape' -or $k -eq 'M'){Sfx 'ok';break}
    if($k -eq 'N'){
      [Console]::BackgroundColor='Black';Clear-Host;[Console]::CursorVisible=$true
      $nm=Read-Host (Tr 'Имя файла (без .txt)' 'File name (no .txt)')
      if($nm.Trim() -ne ''){
        $tx=Read-Host (Tr 'Текст заметки' 'Note text')
        [IO.File]::WriteAllText((Join-Path $notesDir ($nm.Trim()+'.txt')),$tx,[Text.Encoding]::UTF8)
        Sfx 'ok'
      }
      [Console]::CursorVisible=$false;$script:lw=-1
    }elseif($k -eq 'D' -and $files.Count -gt 0){
      [Console]::BackgroundColor='Black';Clear-Host;[Console]::CursorVisible=$true
      $dn=Read-Host (Tr 'Номер заметки для удаления (1-8)' 'Note number to delete (1-8)')
      if($dn -match '^[1-8]$' -and [int]$dn -le $files.Count){
        Remove-Item -LiteralPath $files.Get([int]$dn-1).FullName -Force
        Sfx 'ok'
      }
      [Console]::CursorVisible=$false;$script:lw=-1
    }elseif($k.ToString() -match '^(D|NumPad)([1-8])$'){
      $idx=[int]$Matches[2]-1
      if($idx -lt $files.Count){
        $f=$files.Get($idx);$txt=[IO.File]::ReadAllText($f.FullName,[Text.Encoding]::UTF8)
        $vb=@($f.Name,'')
        foreach($ln in ($txt -split "`r?`n")){
          if($ln.Length -eq 0){$vb+='';continue}
          for($p=0;$p -lt $ln.Length;$p+=68){
            $vb+=$ln.Substring($p,[Math]::Min(68,$ln.Length-$p))
          }
        }
        $vb+='';$vb+=(Tr '(Любая клавиша) Назад' '(Any key) Back')
        $vt=Tr 'ПРОСМОТР' 'VIEW NOTE'
        Frame $vt $vb $f.Name
        [void](ReadKeyLive $vt $vb $f.Name);Sfx 'ok'
      }
    }
  }
}
function AppCalc{
  $hist=@()
  while($true){
    $b=@((Tr 'Введите выражение и нажмите Enter (пустой ввод — выход):' 'Enter expression and press Enter (empty — exit):'),'')
    foreach($hl in ($hist | Select-Object -Last 10)){$b+=$hl}
    Frame (Tr 'КАЛЬКУЛЯТОР' 'CALCULATOR') $b '+ - * / ( )  |  Enter'
    [Console]::CursorVisible=$true
    $cw=[Console]::WindowWidth;$ch=[Console]::WindowHeight
    $bx=[Math]::Max(2,[int](($cw-74)/2));$by=[Math]::Max(1,[int](($ch-20)/2))
    [Console]::SetCursorPosition($bx+2,$by+16)
    $ex=Read-Host '>'
    [Console]::CursorVisible=$false
    if($ex.Trim() -eq ''){break}
    if($ex -match '^[0-9\+\-\*\/\(\)\.\s]+$'){
      try{$res=[Data.DataTable]::new().Compute($ex,$null);$hist+=("  $ex = $res");Sfx 'ok'}catch{$hist+=("  $ex = "+(Tr 'Ошибка' 'Error'));Sfx 'err'}
    }else{$hist+=('  '+(Tr 'Только числа и + - * / ( )' 'Numbers and + - * / ( ) only'));Sfx 'err'}
  }
}
function AppFiles{
  $items=@(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue | Select-Object -First 12)
  $b=@((Tr 'Каталог: ' 'Folder: ')+$root,'')
  foreach($it in $items){
    $tag=if($it.PSIsContainer){'[DIR] '}else{'      '}
    $b+=($tag+$it.Name)
  }
  $b+='';$b+=(Tr '(Любая клавиша) На рабочий стол' '(Any key) Back to desktop')
  $ft=Tr 'ПРОВОДНИК' 'EXPLORER'
  $fb=(Tr 'Объектов: ' 'Items: ')+$items.Count
  Frame $ft $b $fb
  [void](ReadKeyLive $ft $b $fb);Sfx 'ok'
}
function AppGames{
  $list=@(
    @{k='1';n='NEON PONG (RU)';f='pong.bat'},
    @{k='2';n='NEON PONG (EN)';f='pong_en.bat'},
    @{k='3';n=(Tr 'НОЧНОЙ ЛЕС (RU)' 'NIGHT FOREST (RU)');f='night_forest.bat'},
    @{k='4';n=(Tr 'НОЧНОЙ ЛЕС (EN)' 'NIGHT FOREST (EN)');f='night_forest_en.bat'},
    @{k='5';n='NEON SNAKE (RU/EN)';f='snake.bat'},
    @{k='6';n='NEON DOOM (RU/EN)';f='doom.bat'},
    @{k='7';n='NEON BREAKOUT (RU/EN)';f='breakout.bat'}
  )
  while($true){
    $b=@((Tr 'Игры на рабочем столе:' 'Games on desktop:'),'')
    foreach($g in $list){
      $fp=Join-Path $root $g.f
      $st=if(Test-Path -LiteralPath $fp){Tr '[ГОТОВО]' '[READY]'}else{Tr '[НЕТ ФАЙЛА]' '[MISSING]'}
      $b+=('['+$g.k+'] '+(Pad $g.n 22)+' '+$g.f+'  '+$st)
    }
    $b+='';$b+=(Tr '[Esc/M] Назад' '[Esc/M] Back')
    $gt=Tr 'ИГРЫ И ПРОГРАММЫ' 'GAMES & APPS'
    $gb=Tr '1-7 запуск  |  Esc назад' '1-7 launch  |  Esc back'
    Frame $gt $b $gb
    $k=(ReadKeyLive $gt $b $gb).Key
    if($k -eq 'Escape' -or $k -eq 'M'){Sfx 'ok';break}
    if($k.ToString() -match '^(D|NumPad)([1-7])$'){
      $g=$list.Get([int]$Matches[2]-1);$fp=Join-Path $root $g.f
      if(Test-Path -LiteralPath $fp){Sfx 'ok';Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c "'+$fp+'"') -WorkingDirectory $root}else{Sfx 'err'}
    }
  }
}
function AppTerm{
  [Console]::BackgroundColor='Black';[Console]::ForegroundColor='White'
  Clear-Host;[Console]::CursorVisible=$true
  Write-Host ('  '+(Tr '=== NEON TERMINAL (help - команды, exit - выход) ===' '=== NEON TERMINAL (help - commands, exit - exit) ==='))
  while($true){
    $cmd=(Read-Host '  neon>').Trim()
    if($cmd -eq ''){continue}
    $parts=$cmd -split '\s+',2
    $op=$parts.Get(0).ToLower()
    $arg=if($parts.Count -gt 1){$parts.Get(1)}else{''}
    if($op -eq 'exit' -or $op -eq 'quit'){Sfx 'ok';break}
    elseif($op -eq 'help'){Write-Host '  help, date, whoami, ping <host>, neofetch, clear, exit';Sfx 'ok'}
    elseif($op -eq 'date'){Write-Host ('  '+(Get-Date).ToString('dd.MM.yyyy HH:mm:ss'));Sfx 'ok'}
    elseif($op -eq 'whoami'){Write-Host ('  '+$env:USERNAME+' @ '+$env:COMPUTERNAME);Sfx 'ok'}
    elseif($op -eq 'clear' -or $op -eq 'cls'){Clear-Host;Sfx 'ok'}
    elseif($op -eq 'neofetch'){
      $os=Get-CimInstance Win32_OperatingSystem
      $cpu=(Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
      $gpu=(Get-CimInstance Win32_VideoController | Select-Object -First 1).Name.Trim()
      $ram=[Math]::Round($os.TotalVisibleMemorySize/1MB,1)
      Write-Host '  NEON OS v1.7 (by MrFun)'
      Write-Host ('  OS  : '+$os.Caption)
      Write-Host ('  CPU : '+$cpu)
      Write-Host ('  GPU : '+$gpu)
      Write-Host ('  RAM : '+$ram+' GB')
      Sfx 'ok'
    }
    elseif($op -eq 'ping'){
      $hostName=if($arg -ne ''){$arg}else{'8.8.8.8'}
      try{
        $r=Test-Connection -ComputerName $hostName -Count 1 -ErrorAction Stop
        Write-Host ('  OK '+$hostName+' : '+$r.ResponseTime+' ms');Sfx 'ok'
      }catch{Write-Host ('  '+(Tr 'Нет ответа от ' 'No reply from ')+$hostName);Sfx 'err'}
    }else{Write-Host ('  '+(Tr 'Неизвестная команда. Введи help' 'Unknown command. Type help'));Sfx 'err'}
  }
  [Console]::CursorVisible=$false;$script:lw=-1
}
function AppAbout{
  $os=Get-CimInstance Win32_OperatingSystem
  $cpu=(Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
  $gpu=(Get-CimInstance Win32_VideoController | Select-Object -First 1).Name.Trim()
  $ram=[Math]::Round($os.TotalVisibleMemorySize/1MB,1)
  $b=@(
    '  NEON OS  v1.7',
    ('  '+(Tr 'Автор: MrFun' 'Author: MrFun')),
    '',
    ('  OS  : '+$os.Caption),
    ('  CPU : '+$cpu),
    ('  GPU : '+$gpu),
    ('  RAM : '+$ram+' GB'),
    '',
    (Tr '  Проекты: PONG, НОЧНОЙ ЛЕС, SNAKE, DOOM, BREAKOUT' '  Projects: PONG, NIGHT FOREST, SNAKE, DOOM, BREAKOUT'),
    ('  '+(Tr 'Языки: RU / EN  |  Темы: Neon, Matrix, Amber' 'Languages: RU / EN  |  Themes: Neon, Matrix, Amber')),
    '',
    (Tr '  (Любая клавиша) На рабочий стол' '  (Any key) Back to desktop')
  )
  $at=Tr 'О СИСТЕМЕ' 'ABOUT'
  Frame $at $b 'NEON OS v1.7'
  [void](ReadKeyLive $at $b 'NEON OS v1.7');Sfx 'ok'
}
$musicDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'NEON_OS_Music'
Add-Type -Name Mci -Namespace W -MemberDefinition '[DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern int mciSendString(string cmd, System.Text.StringBuilder ret, int len, IntPtr cb);'
$curTrack='';$isPaused=$false;$vol=700
function AppMusic{
  if(-not (Test-Path -LiteralPath $script:musicDir)){[void](New-Item -ItemType Directory -Path $script:musicDir)}
  $dirty=$true
  while($true){
    $tracks=@(Get-ChildItem -LiteralPath $script:musicDir -File | Where-Object {$_.Extension -match '^\.(mp3|wav|wma|m4a)$'} | Select-Object -First 8)
    $st=if($script:curTrack){$script:curTrack}else{Tr 'Ничего не играет' 'Nothing playing'}
    $vp=[int]($script:vol/10)
    $tNames=if($script:lang -eq 'RU'){@('Неон','Рейв','Закат')}else{@('Neon','Rave','Sunset')}
    $dState=if($script:disco){"$(Tr 'ВКЛ' 'ON') ($($tNames[$script:dTheme]))"}else{Tr 'ВЫКЛ' 'OFF'}
    $mb=@(
      (Tr 'Папка: Документы\NEON_OS_Music' 'Folder: Documents\NEON_OS_Music'),
      ((Tr 'Сейчас: ' 'Now: ')+$st+"   [$vp%]"),
      ((Tr 'Дискотека [D]: ' 'Disco [D]: ')+$dState),
      ''
    )
    if($tracks.Count -eq 0){
      $mb+=(Tr 'Треков пока нет — нажми O и закинь .mp3 / .wav' 'No tracks yet — press O and drop .mp3 / .wav')
    }else{
      for($i=0;$i -lt $tracks.Count;$i++){
        $mb+="  [$($i+1)] $($tracks[$i].Name)"
      }
    }
    $mb+=''
    $mb+=(Tr '1-8 трек | Space пауза | +/- звук | D диско | T тема | Esc' '1-8 play | Space pause | +/- vol | D disco | T theme | Esc')
    if($script:disco){
      Frame (Tr 'МУЗЫКА :: ДИСКОТЕКА' 'MUSIC :: DISCO MODE') $mb 'NEON PARTY PLAYER'
      Start-Sleep -Milliseconds 120
      if(-not [Console]::KeyAvailable){continue}
    }elseif($dirty){
      Frame (Tr 'МУЗЫКА' 'MUSIC') $mb 'NEON PLAYER'
      $dirty=$false
    }
    if(-not [Console]::KeyAvailable){Start-Sleep -Milliseconds 120;$dirty=$true;continue}
    $ki=[Console]::ReadKey($true)
    $k=$ki.Key
    $ch=$ki.KeyChar
    $dirty=$true
    if($k -eq 'Escape'){
      Sfx 'ok';return
    }elseif($k -eq 'D'){
      $script:disco=-not $script:disco
      if(-not $script:disco){[Console]::BackgroundColor='Black';Clear-Host;$script:lw=-1}
      Sfx 'ok'
    }elseif($k -eq 'T'){
      $script:dTheme=($script:dTheme+1) % 3
      Sfx 'ok'
    }elseif($k -eq 'O'){
      Start-Process explorer.exe $script:musicDir;Sfx 'ok'
    }elseif($ch -eq '+' -or $ch -eq '=' -or $k -eq 'Add'){
      $script:vol=[Math]::Min(1000,$script:vol+100)
      if($script:curTrack){[void][W.Mci]::mciSendString("setaudio neonbgm volume to $script:vol",$null,0,[IntPtr]::Zero)}
      Sfx 'ok'
    }elseif($ch -eq '-' -or $k -eq 'Subtract'){
      $script:vol=[Math]::Max(0,$script:vol-100)
      if($script:curTrack){[void][W.Mci]::mciSendString("setaudio neonbgm volume to $script:vol",$null,0,[IntPtr]::Zero)}
      Sfx 'ok'
    }elseif($k -eq 'S'){
      [void][W.Mci]::mciSendString('close neonbgm',$null,0,[IntPtr]::Zero)
      $script:curTrack='';$script:isPaused=$false;Sfx 'ok'
    }elseif($k -eq 'Spacebar'){
      if($script:curTrack){
        if($script:isPaused){[void][W.Mci]::mciSendString('resume neonbgm',$null,0,[IntPtr]::Zero);$script:isPaused=$false}
        else{[void][W.Mci]::mciSendString('pause neonbgm',$null,0,[IntPtr]::Zero);$script:isPaused=$true}
      }
      Sfx 'ok'
    }elseif($k.ToString() -match '^(D|NumPad)([1-8])$'){
      $idx=[int]$matches[2]-1
      if($idx -lt $tracks.Count){
        $p=$tracks[$idx].FullName
        [void][W.Mci]::mciSendString('close neonbgm',$null,0,[IntPtr]::Zero)
        [void][W.Mci]::mciSendString("open `"$p`" alias neonbgm",$null,0,[IntPtr]::Zero)
        [void][W.Mci]::mciSendString("setaudio neonbgm volume to $script:vol",$null,0,[IntPtr]::Zero)
        [void][W.Mci]::mciSendString('play neonbgm repeat',$null,0,[IntPtr]::Zero)
        $script:curTrack=$tracks[$idx].Name
        $script:isPaused=$false
        Sfx 'ok'
      }
    }
  }
}
Boot
while($true){
  $sn=if($snd){Tr 'Вкл' 'On'}else{Tr 'Выкл' 'Off'}
  $desk=@(
    '',
    (Tr '  [1] Блокнот        (заметки в папке notes\)' '  [1] Notepad        (notes in notes\ folder)'),
    (Tr '  [2] Калькулятор    (выражения + - * /)' '  [2] Calculator     (expressions + - * /)'),
    (Tr '  [3] Проводник      (файлы в текущей папке)' '  [3] Explorer       (files in current folder)'),
    (Tr '  [4] Игры           (Pong, Ночной лес, Snake, Doom)' '  [4] Games          (Pong, Night Forest, Snake, Doom)'),
    ('  [5] '+(Tr 'Язык:          ' 'Language:      ')+$lang),
    ('  [6] '+(Tr 'Тема:          ' 'Theme:         ')+$themes.Get($ti).n),
    ('  [W] '+(Tr 'Обои:          ' 'Wallpaper:     ')+(GetWallLabel)),
    (Tr '  [V] Медиа          (фото и видео из media\)' '  [V] Media          (photos & videos in media\)'),
    ('  [7] '+(Tr 'Звук:          ' 'Sound:         ')+$sn),
    (Tr '  [8] Терминал       (help, date, whoami, ping)' '  [8] Terminal       (help, date, whoami, ping)'),
    (Tr '  [9] О системе      (версия и проекты)' '  [9] About          (version and projects)'),
    (Tr '  [0] Музыка         (mp3 / wav из music\)' '  [0] Music          (mp3 / wav from music\)'),
    '',
    (Tr '  [Esc / Q] Завершение работы' '  [Esc / Q] Shut down')
  )
  Frame ('NEON OS  ['+$lang+']') $desk (Tr 'ПУСК  |  0-9 выбор  |  Esc выход' 'START  |  0-9 open  |  Esc exit')
  Start-Sleep -Milliseconds 120
  if([Console]::KeyAvailable){
    $k=[Console]::ReadKey($true).Key
    if($k -eq 'D1' -or $k -eq 'NumPad1'){Sfx 'ok';AppNotes}
    elseif($k -eq 'D2' -or $k -eq 'NumPad2'){Sfx 'ok';AppCalc}
    elseif($k -eq 'D3' -or $k -eq 'NumPad3'){Sfx 'ok';AppFiles}
    elseif($k -eq 'D4' -or $k -eq 'NumPad4'){Sfx 'ok';AppGames}
    elseif($k -eq 'D5' -or $k -eq 'NumPad5'){$lang=if($lang -eq 'RU'){'EN'}else{'RU'};$ldir=Split-Path -Parent $langFile;if(-not (Test-Path -LiteralPath $ldir)){[void](New-Item -ItemType Directory -Path $ldir)};[IO.File]::WriteAllText($langFile,$lang);Sfx 'ok'}
    elseif($k -eq 'D6' -or $k -eq 'NumPad6'){$ti=($ti+1)%$themes.Count;Sfx 'ok'}
    elseif($k -eq 'W'){Sfx 'ok';AppWalls}
    elseif($k -eq 'V'){Sfx 'ok';AppMedia}
    elseif($k -eq 'D7' -or $k -eq 'NumPad7'){$snd=-not $snd;Sfx 'ok'}
    elseif($k -eq 'D8' -or $k -eq 'NumPad8'){Sfx 'ok';AppTerm}
    elseif($k -eq 'D9' -or $k -eq 'NumPad9'){Sfx 'ok';AppAbout}
    elseif($k -eq 'D0' -or $k -eq 'NumPad0'){Sfx 'ok';AppMusic}
    elseif($k -eq 'Escape' -or $k -eq 'Q'){
      [Console]::BackgroundColor='Black'
      $e=[char]27;$wT="$e[97m";$yT="$e[93m";$gT="$e[92m";$dT="$e[90m";$r0="$e[0m"
      Clear-Host
      Write-Host "${wT}NEON OS v1.7  —  $(Tr 'Завершение работы...' 'Shutting down...')${r0}"
      Write-Host "${dT}------------------------------------------------------------${r0}"
      $stops=@('theme.cfg','notes.fs','sound.pcm','console.ansi','kernel.ps1')
      foreach($m in $stops){
        Write-Host ("${wT}$(Tr 'Остановка ' 'Stopping  ')" + $m.PadRight(16) + "${gT}[ OK ]${r0}")
        Start-Sleep -Milliseconds 75
      }
      Write-Host ''
      Write-Host "${yT}It is now safe to turn off NEON OS.${r0}"
      Sfx 'boot';Start-Sleep -Milliseconds 120;Sfx 'err';Start-Sleep -Milliseconds 1000
      [Console]::CursorVisible=$true;exit
    }
  }
}