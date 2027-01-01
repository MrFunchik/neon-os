@echo off
chcp 65001 >nul
title NIGHT FOREST
color 0A
setlocal enabledelayedexpansion

set /a dist=0
set /a goal=10
set /a hp=100
set /a hunger=70
set /a ammo=4
set /a med=1
set /a scrap=1
set /a food=1
set "msg=The road ahead is dark and quiet."

:loop
if !hp! leq 0 goto lose
if !dist! geq !goal! goto win
cls
echo ============================================================
echo   NIGHT FOREST   ^|   !dist! / !goal! km   ^|   Deep Night
echo ============================================================
echo   HP: !hp!/100   Hunger: !hunger!/100
echo   Ammo: !ammo!   Medkits: !med!   Scrap: !scrap!   Food: !food!
echo ------------------------------------------------------------
echo   !msg!
echo ------------------------------------------------------------
echo   [1] Move forward (+1 km)
echo   [2] Search the roadside
echo   [3] Eat food (+30 Hunger, +5 HP)
echo   [4] Use medkit (+40 HP)
echo   [5] Rest by a campfire (-1 Scrap, +20 HP, +10 Hunger)
echo   [6] Quit
echo ============================================================
choice /c 123456 /n /m "Action: "
set "act=%errorlevel%"

if "%act%"=="6" exit /b
if "%act%"=="1" goto move
if "%act%"=="2" goto loot
if "%act%"=="3" goto eat
if "%act%"=="4" goto heal
if "%act%"=="5" goto camp
goto loop

:move
set /a dist+=1
set /a hunger-=12
if !hunger! lss 0 (
  set /a hunger=0
  set /a hp-=10
)
set /a r=%random% %% 3
if !r! equ 0 goto ambush
set "msg=You walk 1 km along the empty forest road."
goto loop

:ambush
cls
echo ============================================================
echo   AMBUSH! A feral dog jumps out from the bushes.
echo ============================================================
echo   HP: !hp!/100   Ammo: !ammo!
echo ------------------------------------------------------------
echo   [1] Shoot (-1 Ammo, clean escape)
echo   [2] Fight with bare hands (-20 HP, +1 Scrap)
echo   [3] Run away (-12 HP, -10 Hunger)
echo ============================================================
choice /c 123 /n /m "Choice: "
set "f=%errorlevel%"
if "%f%"=="1" (
  if !ammo! gtr 0 (
    set /a ammo-=1
    set "msg=One shot echoes through the trees. The dog runs off."
  ) else (
    set /a hp-=22
    set "msg=Click! Out of ammo. You fight it off (-22 HP)."
  )
)
if "%f%"=="2" (
  set /a hp-=20
  set /a scrap+=1
  set "msg=Rough fight, but you drive it back (-20 HP, +1 Scrap)."
)
if "%f%"=="3" (
  set /a hp-=12
  set /a hunger-=10
  if !hunger! lss 0 set /a hunger=0
  set "msg=You sprint into the dark (-12 HP, -10 Hunger)."
)
goto loop

:loot
set /a hunger-=6
if !hunger! lss 0 set /a hunger=0
set /a r=%random% %% 4
if !r! equ 0 (
  set /a scrap+=1
  set "msg=You check a rusted car wreck (+1 Scrap)."
)
if !r! equ 1 (
  set /a food+=1
  set "msg=You find a sealed tin can (+1 Food)."
)
if !r! equ 2 (
  set /a ammo+=2
  set "msg=You find a damp box of shells (+2 Ammo)."
)
if !r! equ 3 (
  set /a med+=1
  set "msg=You find an old first-aid pouch (+1 Medkit)."
)
goto loop

:eat
if !food! gtr 0 (
  set /a food-=1
  set /a hunger+=30
  if !hunger! gtr 100 set /a hunger=100
  set /a hp+=5
  if !hp! gtr 100 set /a hp=100
  set "msg=You eat a quick ration (+30 Hunger, +5 HP)."
) else (
  set "msg=No food left."
)
goto loop

:heal
if !med! gtr 0 (
  set /a med-=1
  set /a hp+=40
  if !hp! gtr 100 set /a hp=100
  set "msg=You patch your wounds (+40 HP)."
) else (
  set "msg=No medkits left."
)
goto loop

:camp
if !scrap! gtr 0 (
  set /a scrap-=1
  set /a hp+=20
  if !hp! gtr 100 set /a hp=100
  set /a hunger+=10
  if !hunger! gtr 100 set /a hunger=100
  set "msg=Warm fire keeps the dark away (+20 HP, +10 Hunger)."
) else (
  set "msg=You need 1 Scrap to light a campfire."
)
goto loop

:win
cls
echo ============================================================
echo   YOU MADE IT OUT OF THE FOREST. (!goal! / !goal! km)
echo   HP left: !hp!/100   Hunger: !hunger!/100
echo ============================================================
pause
exit /b

:lose
cls
echo ============================================================
echo   GAME OVER — the night forest claimed you at !dist! km.
echo ============================================================
pause
exit /b