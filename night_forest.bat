@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion
title НОЧНОЙ ЛЕС - Консольная RPG
color 0A

:init
set "km=0"
set "goal=10"
set "hp=100"
set "max_hp=100"
set "ammo=5"
set "meds=2"
set "scrap=1"
set "food=2"
set "hunger=100"
set "day_part=Полночь"
set "last_msg=Ты стоишь на обочине пустой трассы. Впереди 10 км темноты."

:menu
if !hp! leq 0 goto gameover_hp
if !hunger! leq 0 goto gameover_hunger
if !km! geq !goal! goto victory

call :update_time
cls
echo ==========================================================
echo   НОЧНОЙ ЛЕС  ^|  До выхода: !km! / !goal! км  ^|  !day_part!
echo ==========================================================
echo   HP: !hp!/!max_hp!   Сытость: !hunger!/100
echo   Патроны: !ammo!   Аптечки: !meds!   Лом: !scrap!   Еда: !food!
echo ----------------------------------------------------------
echo   !last_msg!
echo ----------------------------------------------------------
echo   [1] Идти дальше по трассе (+1 км, -12 сытости)
echo   [2] Обыскать обочину (риск засады, но есть лут)
echo   [3] Использовать аптечку (+35 HP)
echo   [4] Перекусить консервой (+40 сытости)
echo   [5] Скрафтить патроны (2 лома -^> 3 патрона)
echo   [6] Скрафтить аптечку (3 лома -^> 1 аптечка)
echo   [7] Начать заново
echo   [8] Выйти
echo ==========================================================
set "choice="
set /p "choice=Выбор: "

if "!choice!"=="1" goto walk
if "!choice!"=="2" goto scavenge
if "!choice!"=="3" goto heal
if "!choice!"=="4" goto eat
if "!choice!"=="5" goto craft_ammo
if "!choice!"=="6" goto craft_med
if "!choice!"=="7" goto init
if "!choice!"=="8" exit /b

set "last_msg=Введи цифру от 1 до 8."
goto menu

:update_time
if !km! leq 2 set "day_part=Полночь"
if !km! geq 3 if !km! leq 5 set "day_part=Глухая ночь"
if !km! geq 6 if !km! leq 8 set "day_part=Перед рассветом"
if !km! geq 9 set "day_part=Первые лучи"
exit /b

:walk
set /a km+=1
set /a hunger-=12
if !hunger! lss 0 set "hunger=0"
set /a roll=%random% %% 100

if !roll! lss 30 goto event_ambush
if !roll! lss 55 goto event_find
if !roll! lss 70 goto event_campfire
if !roll! lss 85 goto event_trader

set "last_msg=Пройден ещё 1 км. Вокруг только шум сосен и мокрый асфальт."
goto menu

:event_ambush
set "enemy_name=Стая диких псов"
set "enemy_hp=35"
set "enemy_dmg=16"
if !km! geq 5 (
    set "enemy_name=Лесной мародёр"
    set "enemy_hp=55"
    set "enemy_dmg=22"
)
goto combat

:event_find
set /a found_scrap=(%random% %% 2) + 1
set /a scrap+=found_scrap
set /a bonus=%random% %% 2
if !bonus! equ 1 (
    set /a ammo+=2
    set "last_msg=У столба брошенный рюкзак: +!found_scrap! лома и +2 патрона."
) else (
    set /a food+=1
    set "last_msg=В кювете нашлась целая банка тушёнки и +!found_scrap! лома."
)
goto menu

:event_campfire
set /a hp+=15
if !hp! gtr !max_hp! set "hp=!max_hp!"
set "last_msg=Тлеющий костёр у остановки. Ты согрелся и восстановил +15 HP."
goto menu

:event_trader
cls
echo ==========================================================
echo   НОЧНОЙ ПУТНИК У ФУРГОНА
echo ==========================================================
echo   Твой лом: !scrap!   Патроны: !ammo!   Аптечки: !meds!   Еда: !food!
echo ----------------------------------------------------------
echo   [1] Купить 4 патрона (2 лома)
echo   [2] Купить 1 аптечку (2 лома)
echo   [3] Купить 1 консерву (1 лом)
echo   [0] Идти дальше
echo ==========================================================
set "tchoice="
set /p "tchoice=Сделка: "
if "!tchoice!"=="1" goto buy_ammo
if "!tchoice!"=="2" goto buy_med
if "!tchoice!"=="3" goto buy_food
set "last_msg=Ты кивнул путнику и пошёл дальше по трассе."
goto menu

:buy_ammo
if !scrap! lss 2 (
    set "last_msg=Не хватило лома на патроны."
    goto menu
)
set /a scrap-=2
set /a ammo+=4
set "last_msg=Обменял 2 лома на 4 патрона."
goto menu

:buy_med
if !scrap! lss 2 (
    set "last_msg=Не хватило лома на аптечку."
    goto menu
)
set /a scrap-=2
set /a meds+=1
set "last_msg=Обменял 2 лома на аптечку."
goto menu

:buy_food
if !scrap! lss 1 (
    set "last_msg=Не хватило лома на еду."
    goto menu
)
set /a scrap-=1
set /a food+=1
set "last_msg=Обменял 1 лом на консерву."
goto menu

:scavenge
set /a hunger-=8
if !hunger! lss 0 set "hunger=0"
set /a roll=%random% %% 100
if !roll! lss 45 (
    set "enemy_name=Одичавший кабан"
    set "enemy_hp=40"
    set "enemy_dmg=18"
    goto combat
)
set /a gain=(%random% %% 3) + 1
set /a scrap+=gain
set /a extra=%random% %% 3
if !extra! equ 0 (
    set /a meds+=1
    set "last_msg=В разбитой машине нашлись аптечка и +!gain! лома."
    goto menu
)
if !extra! equ 1 (
    set /a ammo+=2
    set "last_msg=В бардачке нашлись 2 патрона и +!gain! лома."
    goto menu
)
set "last_msg=С обочины удалось собрать +!gain! лома."
goto menu

:combat
cls
echo ==========================================================
echo   ЗАСАДА: !enemy_name!  ^|  HP врага: !enemy_hp!
echo ==========================================================
echo   Твоё HP: !hp!/!max_hp!   Патроны: !ammo!   Аптечки: !meds!
echo ----------------------------------------------------------
echo   [1] Выстрелить (-1 патрон, 25-35 урона)
echo   [2] Ударить монтировкой (10-16 урона, но враг бьёт сильнее)
echo   [3] Использовать аптечку (+35 HP)
echo   [4] Попытаться сбежать (шанс 50%%)
echo ==========================================================
set "cchoice="
set /p "cchoice=Действие: "

if "!cchoice!"=="1" goto combat_shoot
if "!cchoice!"=="2" goto combat_melee
if "!cchoice!"=="3" goto combat_heal
if "!cchoice!"=="4" goto combat_run
goto combat

:combat_shoot
if !ammo! leq 0 (
    echo Патронов нет!
    timeout /t 1 >nul
    goto combat
)
set /a ammo-=1
set /a dmg=25 + (%random% %% 11)
set /a enemy_hp-=dmg
echo Выстрел! Нанесено !dmg! урона.
if !enemy_hp! leq 0 goto combat_win
set /a hp-=enemy_dmg
echo !enemy_name! контратакует на !enemy_dmg! урона.
timeout /t 2 >nul
if !hp! leq 0 goto gameover_hp
goto combat

:combat_melee
set /a dmg=10 + (%random% %% 7)
set /a enemy_hp-=dmg
echo Удар монтировкой! Нанесено !dmg! урона.
if !enemy_hp! leq 0 goto combat_win
set /a heavy_dmg=enemy_dmg + 5
set /a hp-=heavy_dmg
echo В ближнем бою враг задел тебя на !heavy_dmg! урона.
timeout /t 2 >nul
if !hp! leq 0 goto gameover_hp
goto combat

:combat_heal
if !meds! leq 0 (
    echo Аптечек нет!
    timeout /t 1 >nul
    goto combat
)
set /a meds-=1
set /a hp+=35
if !hp! gtr !max_hp! set "hp=!max_hp!"
set /a hp-=enemy_dmg
echo Перевязка (+35 HP), но враг успел ударить на !enemy_dmg!.
timeout /t 2 >nul
if !hp! leq 0 goto gameover_hp
goto combat

:combat_run
set /a flee=%random% %% 2
if !flee! equ 0 (
    set "last_msg=Удалось оторваться от врага в темноте."
    goto menu
)
set /a hp-=enemy_dmg
echo Побег не удался! Получено !enemy_dmg! урона.
timeout /t 2 >nul
if !hp! leq 0 goto gameover_hp
goto combat

:combat_win
set /a loot=(%random% %% 2) + 1
set /a scrap+=loot
set "last_msg=Победа над врагом (!enemy_name!). Трофей: +!loot! лома."
goto menu

:heal
if !meds! leq 0 (
    set "last_msg=Аптечек не осталось."
    goto menu
)
if !hp! geq !max_hp! (
    set "last_msg=Здоровье и так полное."
    goto menu
)
set /a meds-=1
set /a hp+=35
if !hp! gtr !max_hp! set "hp=!max_hp!"
set "last_msg=Использована аптечка (+35 HP)."
goto menu

:eat
if !food! leq 0 (
    set "last_msg=Еды больше нет."
    goto menu
)
set /a food-=1
set /a hunger+=40
if !hunger! gtr 100 set "hunger=100"
set "last_msg=Ты перекусил консервой (+40 сытости)."
goto menu

:craft_ammo
if !scrap! lss 2 (
    set "last_msg=Нужно минимум 2 лома для крафта патронов."
    goto menu
)
set /a scrap-=2
set /a ammo+=3
set "last_msg=Скрафчено +3 патрона из 2 лома."
goto menu

:craft_med
if !scrap! lss 3 (
    set "last_msg=Нужно минимум 3 лома для крафта аптечки."
    goto menu
)
set /a scrap-=3
set /a meds+=1
set "last_msg=Собрана +1 аптечка из 3 лома."
goto menu

:victory
cls
echo ==========================================================
echo   ПОБЕДА! Впереди огни блокпоста и рассвет.
echo   Пройдено: !km! км  ^|  Осталось HP: !hp!  ^|  Лом: !scrap!
echo ==========================================================
pause
goto init

:gameover_hp
cls
echo ==========================================================
echo   ПОРАЖЕНИЕ: силы кончились на !km! км трассы.
echo ==========================================================
pause
goto init

:gameover_hunger
cls
echo ==========================================================
echo   ПОРАЖЕНИЕ: истощение на !km! км трассы.
echo ==========================================================
pause
goto init