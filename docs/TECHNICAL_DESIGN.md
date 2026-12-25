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

## Как собираются материалы
Папка tools/ в игру не попадает. Нужен Python 3.13 с numpy, scipy и Pillow.
- `tools/characters/build_humans.py <исходники MakeHuman и CMU> assets/characters [digger|dweller]`, `build_dog.py assets/characters`. После пересборки удалить извлечённые `assets/characters/<имя>_*.jpg|png` и `.godot/imported/<имя>.glb-*`, затем дважды выполнить импорт.
- `tools/decals/make_decals.py assets/decals`, `tools/decals/make_wing.py assets/decals` (план, класс, жетоны, луч фонаря), `tools/sounds/make_sounds.py assets/sfx`, `tools/sounds/make_works.py assets/sfx`, `tools/texts.py` для фраз RU/EN.
- `Works` (хост): двери битами, насос, проектор, жетон, стойка; один пакет `_state` на всё. `Progress`: накопления в user://progress.cfg, в тестах файл не трогается.
- `Extra` (хост): след и позы игроков в буфере, двойник идёт по следу с задержкой, `_move` 25 раз в секунду. Его модель стоит на слое 7: фонарь игрока не светит только на своё тело.
- `Haul` (хост): тяжёлые вещи, до двух рук на каждой; ребят стягивает к концам груза, руки и наклон спины считает `body_pose.gd`.
- `Boys`: реплики ребят, перекличка, имена. Записи assets/voice/<язык>/boy<0–3>/, скрипт `tools/voice/make_boys.py`.
- `tools/sounds/make_extra.py assets/sfx` — звуки лишнего, волока, жетона, низкого гула и просадки здания.
- Автотесты частями одновременно: `tests/run_tests.gd -- 1`, `-- 2`, `-- 3`; без числа идёт всё подряд. Сетевые тесты — только по очереди.
- `tests/extra_look.gd` — лишний и переноска в окне, `tests/extra_network.gd` — то же вдвоём.
- Сеть: `tests/{dialogue,events,works,voice}_network.gd`, два запуска с `-- host` и `-- client`.
- Полная вылазка нажатиями клавиш в окне: `tests/walkthrough.gd` (45 с). Собранный файл проверять так же: `godot --path <пустая папка> --main-pack <exe> --script <полный путь>/tests/walkthrough.gd`.
- Просмотр: `tests/{shots,man_look,boys_look,menu_look,speed}.gd`. Кадры сохраняются в `.godot/`. Два окна с хостом одновременно не запускать: порт 7000 один.

## Проверки
```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 120
godot --headless --path . --script res://tests/run_tests.gd
```
Тесты: счётчик сна по таблице «шум → стадия»; правила директора на 1000 seed; добыча. Микрофон и сеть проверяются руками: два окна, затем два ПК.

## Экспорт
Preset «Windows Desktop», вывод в `build/` (не коммитить).

Для T0 используется официальный Godot 4.8 stable. Из Godot_v4.8-stable_export_templates.tpz взять templates/windows_release_x86_64.exe и положить в .godot/windows_release_x86_64.exe. Создать build/T0 и пустой build/.gdignore. После импорта выполнить `godot --headless --path . --export-release "Windows Desktop" <путь к exe>`. Перед упаковкой добавить qa/T0_FRIEND.txt как README.txt, assets/ASSET_REGISTER.csv как ASSETS.csv и Godot-LICENSE.txt с лицензиями движка и библиотек. Проверить журнал запуска распакованной сборки на ошибки загрузки скриптов, переводов и звуков.
