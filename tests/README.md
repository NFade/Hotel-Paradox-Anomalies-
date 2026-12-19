# Playtest в Roblox Studio

Для ручной проверки используйте обычную сборку из корневого `default.project.json`. Она не содержит автозапуска тестов. Подключение к Rojo нужно только для синхронизации редактируемого плейса.

## Двухэтажный отель 3.3B

1. На новом профиле войдите в MAIN SHIFT. Пройдите коридор, откройте номера 101 и 102, оба санузла и номера 201 и 202. Лестница слева у ресепшна, заход со стороны стены за спиной. Проверьте камеру на повороте, проход без прыжка и высоту дверей. На ПК используйте E для двери, клик для точного снимка и F для автоприцеливания. На телефоне нажмите на подсказку двери, затем попробуйте тап по цели и SNAP.
2. В первой учебной комнате включите «В лобби после комнаты», выйдите через SAFE и снова запустите смену. Проверьте, что обучение продолжается с перевёрнутого стула у ресепшна. После удачного снимка выход QUARANTINE подсвечен. Первое улучшение Luck стоит $75 и добавляет 0,20 к базовой удаче.
3. В обычной игре сфотографируйте несколько целей. После первой находки можно сразу выйти. Следующие находки дают по 50% стоимости своей цели и 5 XP сразу. Повторный снимок одной цели не должен менять деньги, Index или попытки. Промах после первой находки сохраняет открытый выход. Выплата на выходе зависит от первой найденной цели.

### Принудительный просмотр

Запустите Play в обычной сборке. Из лобби в контексте Server выполните одну строку в Window → Command Bar. Между проверками вернитесь через Lobby. Preview не начисляет награды и не меняет Index или счётчик чистых комнат.

```luau
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", {"InvertedChair","Ghost","FaultyLight"}, {"Near","201","Bathroom"})
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Mythic_Paradox", {"ThirteenthHour","Ghost","Entity"}, {"202","Poolrooms","Rift"})
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Rare_Aquatic", "Pursuer", "Poolrooms")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Drowned", "Ghost", "UpperLevel")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Threshold", "ExtraDoor", "Rift")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Legendary_Reactor", "Ghost", "Radiation")
```

- В Grand Hall сфотографируйте стул у стойки и нажмите TEST 💡 Подсказка. Должен быть назван номер 201. Снимите призрака там и запросите подсказку снова. Проверьте, что она ведёт в санузел на первом этаже. После третьего снимка подсказка и прицел исчезают.
- В Paradox Hotel найдите часы с 13 делениями и осмотрите все четыре крыла.
- В Blue Gallery начните погоню в Poolrooms, закройте дверь за собой и спуститесь по лестнице в номер 101. Проверьте, что Pursuer открывает двери и доходит до игрока. Сканирование преследователя оглушает его на 3,5 секунды.
- В остальных примерах проверьте гостиную наверху, перевёрнутую мебель и радиационный отсек.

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
- `32 combinations and hazard pay` проверяет восемь аномалий с четырьмя модификаторами и бонус за опасность.
- `three targets and hint` проверяет разные зоны, оба этажа и выбор ненайденной цели.
- `chase through 101 and 102 + stun` проверяет путь преследователя и остановку при вспышке.
- `run` проверяет выдачу сканера, обучение, подсказку, промах, Retry, попадание, подсветку, сохранение серии и случайный этаж при повторном входе.

Тесты не проверяют сохранение в облаке или реальные платежи.
