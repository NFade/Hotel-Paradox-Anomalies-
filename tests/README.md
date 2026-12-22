# Playtest в Roblox Studio

Для ручной проверки используйте обычную сборку из корневого `default.project.json`. Она не содержит автозапуска тестов. Подключение к Rojo нужно только для синхронизации редактируемого плейса.

## Версия 3.5

Соберите игру командой \`rojo build -o HotelParadox-3.5.rbxl\` и автотесты командой \`rojo build tests/default.project.json -o HotelParadox-3.5-Tests.rbxl\`. В локальном файле тестов запустите Play и проверьте обе строки \`[HP35] ... PASS\` в Output. Для ручной проверки откройте обычную сборку.

1. В первом лице откройте Index клавишей I или кнопкой в HUD. На ПК и в эмуляторе iPhone XR проверьте прокрутку, вкладки, свободный курсор и закрытие. В Preview рекорд и задания остаются прежними.
2. В обычной смене снимите аномалию, найдите ключ, сделайте ещё один снимок при наличии плёнки. Сравните рекорд и Best. В рекорд входят редкость локации и комбо этажа. Серия и Prestige влияют только на деньги. До выплаты за первую цель её поле Cash равно нулю. Находки с меньшим множителем не заменяют рекорд.
3. Выберите «На бейдж» и вернитесь в лобби. Проверьте надпись у другого игрока, две доски на левой стене и исчезновение бейджа при входе на этаж. При NoAccess доски показывают текущий сервер. Сохранение между запусками требует работающего хранилища.
4. Откройте «Цели» клавишей G. Заберите награду за запись и проверьте замену задания. Введите HOTEL500 дважды и заберите ежедневную награду. Повторно деньги не начисляются. Следующий день начинается в 00:00 UTC, после пропуска серия начинается заново.
5. При GroupId = 0 стенд показывает заглушку. С настроенной группой проверьте +30% Luck для участника и однократные $500. За каждые пять записей начисляется +10% Luck и ещё +5% за каждую полную вкладку.

## Особые номера и шкафы в 3.4

1. В Paradox Hotel повторите запуск с одним и тем же сидом, затем поменяйте сид. При одинаковом сиде сверяйте номера дверей и расположение крыльев. При разных сидах проверьте оба этажа. У Backrooms, Poolrooms, Radiation, Rift и Void на двери и в промпте должны быть обычные номера. Санузлу, прачечной, буфету и подсобке оставлены их названия.
2. Запросите TEST 💡 Подсказка перед открытием Void. Она должна указать этаж и обычный номер. Откройте дверь и проверьте тёмный проход, плитки, неоновые грани и аномалию над бездной. Идите по плиткам и проверьте возврат тем же путём.
3. Откройте 101 и проверьте, что при закрытом шкафе глаз не видно и сканер не может взять их через створки. Нажмите E или тапните промпт «Шкаф». Обе створки должны повернуться наружу. Во втором сценарии отойдите на несколько шагов от стола и наведите камеру под столешницу. В третьем зайдите в номер и осмотрите участок между открытой входной дверью и стеной. Прогоните погоню рядом со шкафом и убедитесь, что Pursuer открывает вход в номер, а створки шкафа не двигаются.

## Двухэтажный отель

1. На новом профиле войдите в MAIN SHIFT. Пройдите коридор, откройте номера 101 и 102, оба санузла и номера 201 и 202. Лестница слева у ресепшна, заход со стороны стены за спиной. Проверьте камеру на повороте, проход без прыжка и высоту дверей. На ПК используйте E для двери, клик для точного снимка, Q для автоприцеливания и F для фонарика. На телефоне нажмите на подсказку двери, затем попробуйте тап по цели, SNAP и кнопку фонарика.
2. В первой учебной комнате включите «В лобби после комнаты», выйдите через SAFE и снова запустите смену. Проверьте, что обучение продолжается с перевёрнутого стула у ресепшна. После удачного снимка выход QUARANTINE подсвечен. Первое улучшение Luck стоит $75 и добавляет 0,20 к базовой удаче.
3. В обычной игре сфотографируйте несколько целей. После первой находки можно сразу выйти. Следующие находки дают по 50% стоимости своей цели и 5 XP сразу. Повторный снимок одной цели не должен менять деньги, Index или попытки. Промах после первой находки сохраняет открытый выход. Выплата на выходе зависит от первой найденной цели.

### Принудительный просмотр

Запустите Play в обычной сборке. Из лобби в контексте Server выполните одну строку в Window → Command Bar. Между проверками вернитесь через Lobby. Preview не начисляет награды и не меняет Index или счётчик чистых комнат.

```luau
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", {"InvertedChair","Ghost","FaultyLight"}, {"Near","201","Bathroom"})
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Mythic_Paradox", {"ThirteenthHour","Ghost","Entity"}, {"UpperLevel","Poolrooms","Rift"})
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Rare_Aquatic", "Pursuer", "Poolrooms")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Drowned", "Ghost", "UpperLevel")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Epic_Threshold", "ExtraDoor", "Rift")
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Legendary_Reactor", "Ghost", "Radiation")
```

- В Grand Hall сфотографируйте стул у стойки и нажмите TEST 💡 Подсказка. Должен быть назван номер 201. Снимите призрака там и запросите подсказку снова. Проверьте, что она ведёт в санузел на первом этаже. После третьего снимка подсказка и прицел исчезают.
- В Paradox Hotel найдите часы с 13 делениями и осмотрите пять особых крыльев.
- В Blue Gallery начните погоню в Poolrooms, закройте дверь за собой и уведите Pursuer на другой этаж в обычный номер. Проверьте, что Pursuer открывает двери и доходит до игрока. Сканирование преследователя оглушает его на 3,5 секунды.
- В остальных примерах проверьте гостиную наверху, перевёрнутую мебель и радиационный отсек.

### Точки для проверки 3.6 (Темы, Граф-генератор, Film и Золотой Ключ 13)

`ShiftManager.Preview(player, locationId, anomalyId, anchorName, seed, themeId, forceKey)`:

```luau
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Medieval", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Overgrown", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Frost", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Golden", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "CyberNoir", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Void", true)
local s = require(game.ServerScriptService.Server.ShiftManager); s.Preview(game.Players:GetPlayers()[1], "Hotel_Expanded_Promenade", "InvertedChair", "Near", 41, "Inferno", true)
```

### Точки для проверки 3.4

Последний аргумент Preview задаёт сид планировки. ID биома в команде сохраняется при смене номера. Если нужен номер и этаж Void до входа, нажмите TEST 💡 Подсказка.

```luau
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Mythic_Paradox", "Entity", "Void", 41)
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", "Tendrils", "101_Wardrobe", 41)
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", "Tendrils", "101_UnderDesk", 41)
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", "Tendrils", "101_BehindDoor", 41)
local shift = require(game.ServerScriptService.Server.ShiftManager); shift.Preview(game.Players:GetPlayers()[1], "Hotel_Corridor_A", "Tendrils", "Corridor2_CeilingCorner", 41)
```

## Автоматические проверки

Соберите локальный тестовый плейс из корня репозитория.

```powershell
wally install
rojo build tests/default.project.json -o HotelParadox-3.4-Tests.rbxl
```

Откройте HotelParadox-3.4-Tests.rbxl без подключения Rojo. Нажмите F5 и оставьте управление персонажем тесту. Проверки рассчитаны на один локальный клиент и пустой профиль. В опубликованном плейсе они отключены.

В Output ожидаются строки с пометкой `PASS`.

- `seeded rooms, disguises and hidden anchors` проверяет воспроизводимость 64 сидов для каждой локации, маскировку номеров и размещение скрытых точек.
- `compact Tendrils and cabinet isolation` проверяет, что створки закрывают аномалию от луча сканера и Pursuer не управляет шкафом.
- `Economy and Vault` проверяет покупку и улучшения дрона, расчёт времени, заполнение дверей, взлом, тестовые покупки и Prestige.
- `32 combinations and hazard pay` проверяет восемь аномалий с четырьмя модификаторами и бонус за опасность.
- `three targets and hint` проверяет разные зоны, оба этажа и выбор ненайденной цели.
- `chase through 101 and 102 + stun` проверяет путь преследователя и остановку при вспышке.
- `run` проверяет выдачу сканера, обучение, подсказку, промах, Retry, попадание, подсветку, сохранение серии и случайный этаж при повторном входе.

Тесты не проверяют сохранение в облаке или реальные платежи.
