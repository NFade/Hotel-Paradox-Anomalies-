# Playtest в Roblox Studio

Для ручной проверки используйте обычную сборку из корневого `default.project.json`. Она не содержит автозапуска тестов. Подключение к Rojo нужно только для синхронизации редактируемого плейса.

## Фаза 3.3A

1. На новом профиле войдите в MAIN SHIFT. Осмотрите ресепшн, санузел, номера 101 и 102. В первой комнате пройдите через SAFE, во второй найдите перевёрнутый стул у ресепшна, зафиксируйте его и выйдите через QUARANTINE.
2. Перед выходом из второй комнаты включите «В лобби после комнаты». Сразу вернитесь в MAIN SHIFT. Серия должна сохраниться, а первый этаж нового захода уже выбирается случайно. После завершения обучения оно не повторяется и при нулевой серии.
3. Проверьте проходы через номера и пристройки. Запросите Studio-подсказку и сравните названную зону с местом появления аномалии. На мобильном эмуляторе проверьте разворот, движение со скоростью 20 и SNAP из тесного помещения.

Для быстрого просмотра запустите обычный Play, дождитесь загрузки профиля в лобби. Переключите контекст теста с Client на Server и откройте **Window → Command Bar**. Каждая строка ниже запускает отдельный этаж. Между запусками используйте кнопку **Lobby** или выход из комнаты.

```luau
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Rare_Aquatic", "Pursuer", "Poolrooms")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Drowned", "Ghost", "UpperLevel")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Threshold", "ExtraDoor", "Rift")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Legendary_Reactor", "Ghost", "Radiation")
```

В Blue Gallery проверьте, как преследователь выходит из зала с водой в коридор. В Drowned Atrium поднимитесь на балкон и найдите аномалию на втором уровне, затем проверьте Backrooms. В Broken Threshold осмотрите перевёрнутую мебель. В Midnight Reactor проверьте проход через гермодверь. Параметры просмотра принимают ID этажа, допустимый по тиру ID аномалии и имя точки AnomalyAnchor. Режим доступен только в Studio и не начисляет награды за комнату.

## Автоматические проверки

Соберите локальный тестовый плейс из корня репозитория.

```powershell
wally install
rojo build tests/default.project.json -o HotelParadox-Tests.rbxl
```

Откройте HotelParadox-Tests.rbxl без подключения Rojo. Нажмите F5 и оставьте управление персонажем тесту. Проверки рассчитаны на один локальный клиент и пустой профиль. В опубликованном плейсе они отключены.

В Output ожидаются строки с пометкой `PASS`.

- `14 floors, anchors and rarity roll` проверяет геометрию по каталогу, названия зон, доступность всех тиров и порог редкости аномалии.
- `Economy and Vault` проверяет покупку и улучшения дрона, расчёт времени, заполнение дверей, взлом, тестовые покупки и Prestige.
- `28 combinations and hazard pay` проверяет семь аномалий с четырьмя модификаторами и бонус за опасность.
- `chase through 101 and 102 + stun` проверяет путь преследователя и остановку при вспышке.
- `run` проверяет выдачу сканера, обучение, подсказку, промах, Retry, попадание, подсветку, сохранение серии и случайный этаж при повторном входе.

Тесты не проверяют сохранение в облаке или реальные платежи.
