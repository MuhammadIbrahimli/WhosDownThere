# Технический дизайн

## Стек
- Godot 4.8 stable (10 декабря 2026), GDScript. Если нужный аддон не работает на 4.8, взять 4.7.x и записать в DECISIONS.md.
- Forward+, настройка низкой графики обязательна. Цель 1080p/60 на среднем ПК.
- GodotSteam — только с P3, проверив совместимость.

## Микрофон
- `ProjectSettings.audio/driver/enable_input = true` — без этого вход не работает.
- AudioStreamPlayer с AudioStreamMicrophone на отдельной **заглушённой** шине `Mic` с AudioEffectCapture (себя в колонках не слышно).
- `MicService` (autoload): единственный читатель буфера; считает RMS, калибрует, отдаёт уровень для шума и кадры для голоса.
- Проверить на Windows с выключенным разрешением микрофона: игра не падает и пишет, что делать.

## Голосовые аддоны (проверить на 4.8 до выбора, не установлены)
- Proximity Voice, MIT, для 4.6: https://godotengine.org/asset-library/asset/5671
- Earshot, для 4.7, чистый GDScript, платный: https://forum.godotengine.org/t/earshot-proximity-voice-chat-for-multiplayer-in-plain-gdscript-4-7/148626
- TwoVoip (Opus, GDExtension): https://github.com/goatchurchprime/two-voip-godot-4
Если аддон сам захватывает микрофон, сделать так, чтобы уровень для шума брался из того же захвата.

## Структура
```
project.godot
scenes/{main,player,rooms,encounters,items,ui}/
scripts/{net,audio,player,interaction,encounters,items,systems,ui}/
data/{encounters,items}/
assets/{models,materials,textures,sfx,fonts}/
localization/
tests/
```

## Компоненты
- `Player`: CharacterBody3D, камера, SpotLight3D, луч взаимодействия, Carry.
- `NetTransport`, `SessionService`.
- `RunState` (хост): camp, descent, search, result; seed; добыча.
- `NoiseSystem` (хост): источники (позиция, сила) → затухание по расстоянию и стенам → счётчики спящих.
- `SleeperState`: asleep, stirring, waking, awake; пороги из EncounterDef.
- `EncounterDirector` (хост) + `EncounterDef` (.tres).
- `ItemDef` (.tres): id, слоты, цена, хрупкость.

## Проверки
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 120
godot --headless --path . --script res://tests/run_tests.gd
```
Тесты: счётчик сна по таблице «шум → стадия»; правила директора на 1000 seed; добыча. Микрофон и сеть проверяются руками: два окна, затем два ПК.

## Экспорт
Preset «Windows Desktop», вывод в `build/` (не коммитить).
