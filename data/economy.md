# Hotel Paradox [Anomalies] — экономика игры

Стартовая версия для тестирования в Roblox. Цель при длительности этажа 45–60 секунд — открыть дрон за 10–15 минут и получить первый престиж за 50–70 минут активной игры. В модели при 52,5 секунды на этаж медианы составили **12,3 минуты до дрона** и **60,4 минуты до P1** с двумя офлайн-дверями.

## 1. Первый час игры

Игрок начинает с $0, одного кадра, нулевой удачи и закрытого дрона. На каждом этаже есть хотя бы одна аномалия. Первый удачный снимок открывает EXIT ELEVATOR. Остальные снимки дают дополнительный доход.

| Активное время | Покупка | Цена |
|---|---|---:|
| Старт | Film 1 | $0 |
| 3,5 мин | Film 2 | $650 |
| 12,3 мин | Открытие Drone, уровень 0 | $4 400 |
| 14 мин | Luck 1 | $900 |
| 19,3 мин | Film 3 | $3 200 |
| 21,9 мин | Luck 2 | $1 800 |
| 25,4 мин | Drone 1 | $2 200 |
| 38,5 мин | Film 4 | $9 000 |
| 60,4 мин | Prestige 1 | $17 500 и 55 успешных этажей |

Это маршрут симуляции. Покупки можно делать в любом порядке. До P1 маршрут требует $22 150 на улучшения и дрон, всего $39 650 с оплатой престижа. Две двери дрона первого уровня покрывают $1 500 из этой суммы.

## 2. UpgradesConfig.lua

Помести каждый блок Luau из разделов 2 и 3 в отдельный ModuleScript. Функции цен получают **текущий** уровень до покупки. Film начинается с 1, Luck и Prestige с 0. Для дрона нужен отдельный флаг DroneUnlocked, так как уровень 0 уже приносит доход.

~~~lua
local Config = {
    StartCash = 0,
    StartFilm = 1,
    MaxFilm = 6,
    MaxLuck = 20,
    MaxDrone = 20,

    DronePrice = 4400,
    LuckBaseCost = 900,
    DroneBaseCost = 2200,
    FilmPrices = {650, 3200, 9000, 28000, 85000},

    PrestigeBaseCost = 17500,
    PrestigeCostGrowth = 6,
    PrestigeBaseLevel = 55,
    PrestigePayGrowth = 4,

    BaseCash = 100,
    GoldenKeyMultiplier = 1.5,
    HazardMultiplier = 1.5,
    ComboStep = 0.5,
    ComboCap = 3,
    StreakStep = 0.03,
    StreakCap = 1.5,

    AnomalyCountWeights = {42, 30, 16, 8, 3, 1},

    DroneBaseDoorTime = 600,
    DroneBaseReward = 650,
    DroneMaxOffline = 8 * 3600,
}

function Config.TotalLuck(level, prestige)
    return math.clamp(level + 2 * prestige, 0, Config.MaxLuck)
end

function Config.LuckCost(level, prestige)
    if Config.TotalLuck(level, prestige or 0) >= Config.MaxLuck then
        return math.huge
    end
    return math.round(Config.LuckBaseCost * 2 ^ level)
end

function Config.FilmCost(film)
    return Config.FilmPrices[film] or math.huge
end

function Config.DroneCost(level)
    if level >= Config.MaxDrone then return math.huge end
    return math.round(Config.DroneBaseCost * 2.15 ^ level)
end

function Config.PrestigeCost(p)
    return math.round(Config.PrestigeBaseCost * Config.PrestigeCostGrowth ^ p)
end

function Config.PrestigeLevel(p)
    return Config.PrestigeBaseLevel + 10 * p
end

function Config.PrestigeMultiplier(p)
    return Config.PrestigePayGrowth ^ p
end

function Config.CanPrestige(cash, clearedFloors, p)
    return cash >= Config.PrestigeCost(p)
        and clearedFloors >= Config.PrestigeLevel(p)
end

function Config.GetAnomalyWeights(luck)
    local L = math.clamp(luck, 0, Config.MaxLuck)
    return {
        Common = 50 - 2 * L,
        Uncommon = 27 + L,
        Rare = 14 + 0.6 * L,
        Epic = 6 + 0.3 * L,
        Legendary = 2.5 + 0.1 * L,
        Mythic = 0.5,
    }
end

-- Вызывать один раз за уникальный успешный снимок.
function Config.CalculateReward(data)
    local streak = math.min(1 + data.Streak * Config.StreakStep, Config.StreakCap)
    local combo = math.min(1 + (data.ScanNumber - 1) * Config.ComboStep, Config.ComboCap)
    local golden = data.GoldenKey and Config.GoldenKeyMultiplier or 1
    local hazard = data.IsChase and Config.HazardMultiplier or 1

    return math.round(
        Config.BaseCash * data.LocTierPay * data.ThemePay
        * data.AnomalyPay * data.ModPay * data.RoomPay
        * golden * hazard * combo * streak
        * Config.PrestigeMultiplier(data.Prestige)
    )
end

function Config.DroneDoorTime(level)
    return math.max(180, math.round(Config.DroneBaseDoorTime * 0.94 ^ level))
end

function Config.DroneReward(level, prestige)
    return math.round((Config.DroneBaseReward + 100 * level)
        * Config.PrestigeMultiplier(prestige))
end

function Config.DroneCapacity(level)
    return 2 + math.floor(level / 2)
end

-- Вызывать только для разблокированного дрона.
function Config.DroneEarnings(seconds, level, prestige)
    local elapsed = math.clamp(seconds, 0, Config.DroneMaxOffline)
    local doors = math.min(
        math.floor(elapsed / Config.DroneDoorTime(level)),
        Config.DroneCapacity(level)
    )
    return doors * Config.DroneReward(level, prestige), doors
end

return Config
~~~

### Стоимость перехода на следующий уровень

| Новый уровень | Luck при P0 | Film | Drone после открытия |
|---:|---:|---:|---:|
| 1 | $900 | Бесплатно | $2 200 |
| 2 | $1 800 | $650 | $4 730 |
| 3 | $3 600 | $3 200 | $10 170 |
| 4 | $7 200 | $9 000 | $21 864 |
| 5 | $14 400 | $28 000 | $47 009 |
| 6 | $28 800 | $85 000 | $101 068 |
| 7 | $57 600 | — | $217 297 |
| 8 | $115 200 | — | $467 188 |

Film ограничен шестью кадрами, так как на этаже максимум шесть целей и плёнка восстанавливается на следующем этаже. Резервные цены для будущего расширения до 7–10 кадров — $260 000, $800 000, $2 400 000 и $7 500 000. В активный конфиг они не входят.

При покупке Luck передавай текущий Prestige в LuckCost. При достижении лимита показывай MAX. Значение math.huge служит сигналом для блокировки покупки, его не нужно сохранять в профиле.

## 3. RarityConfig.lua

Веса в каждой таблице составляют 100. На этаж выбирается по одной локации, теме и модификатору. Для каждой цели отдельно выбирается редкость, затем доступная аномалия этого тира.

~~~lua
local Rarity = {}

Rarity.Locations = {
    Common    = {Weight = 55,  Pay = 1.00},
    Uncommon  = {Weight = 23,  Pay = 1.10},
    Rare      = {Weight = 11,  Pay = 1.25},
    Epic      = {Weight = 6,   Pay = 1.45},
    Legendary = {Weight = 3,   Pay = 1.70},
    Mythic    = {Weight = 1.5, Pay = 2.00},
    Secret    = {Weight = 0.5, Pay = 2.50},
}

Rarity.Themes = {
    Classic   = {Weight = 45, Pay = 1.00},
    Medieval  = {Weight = 15, Pay = 1.10},
    Overgrown = {Weight = 12, Pay = 1.15},
    Frost     = {Weight = 10, Pay = 1.20},
    Golden    = {Weight = 7,  Pay = 1.35},
    CyberNoir = {Weight = 6,  Pay = 1.40},
    Void      = {Weight = 3,  Pay = 1.55},
    Inferno   = {Weight = 2,  Pay = 1.70},
}

Rarity.Modifiers = {
    Normal    = {Weight = 70, Pay = 1.00},
    Foggy     = {Weight = 13, Pay = 1.10},
    Blackout  = {Weight = 9,  Pay = 1.20},
    Unstable  = {Weight = 5,  Pay = 1.35},
    Nightmare = {Weight = 3,  Pay = 1.50},
}

Rarity.Anomalies = {
    Common    = {Weight = 50,  Pay = 1.00},
    Uncommon  = {Weight = 27,  Pay = 1.50},
    Rare      = {Weight = 14,  Pay = 2.20},
    Epic      = {Weight = 6,   Pay = 3.30},
    Legendary = {Weight = 2.5, Pay = 5.50},
    Mythic    = {Weight = 0.5, Pay = 10.00},
}

Rarity.Rooms = {
    StandardTwin = 1, WritersRoom = 1, CheckOutRoom = 1,
    KingSuite = 1, VIPLounge = 1, Bathroom = 1,
    Laundry = 1, Storage = 1, Dining = 1,
    Backrooms = 1.10, Poolrooms = 1.15, Radiation = 1.20,
    Rift = 1.25, Void = 1.30,
}

function Rarity.GetAnomalyPay(anomaly)
    return anomaly.PayMult or Rarity.Anomalies[anomaly.Tier].Pay
end

function Rarity.GetRoomPay(roomId)
    return Rarity.Rooms[roomId] or 1
end

return Rarity
~~~

Индивидуальный PayMult заменяет стандартный Pay тира. Для Chase бонус ×1,5 применяется один раз внутри CalculateReward. Например, у WorldEater базовый PayMult равен 12, с Hazard получается 18.

## 4. Удача и число целей

Luck меняет только распределение аномалий. Используй GetAnomalyWeights(TotalLuck(level, prestige)) вместо базовых весов аномалий. Вероятность Mythic остаётся фиксированной.

| Редкость | Luck 0 | Luck 5 | Luck 10 | Luck 20 |
|---|---:|---:|---:|---:|
| Common | 50% | 40% | 30% | 10% |
| Uncommon | 27% | 32% | 37% | 47% |
| Rare | 14% | 17% | 20% | 26% |
| Epic | 6% | 7,5% | 9% | 12% |
| Legendary | 2,5% | 3% | 3,5% | 4,5% |
| Mythic | 0,5% | 0,5% | 0,5% | 0,5% |

| Целей на этаже | Шанс | Вероятность, что пригодится соответствующий кадр |
|---:|---:|---:|
| 1 | 42% | 100% |
| 2 | 30% | 58% |
| 3 | 16% | 28% |
| 4 | 8% | 12% |
| 5 | 3% | 4% |
| 6 | 1% | 1% |

В среднем на этаже **2,03 цели**. Последний столбец показывает вероятность наличия достаточного числа целей. Игрок может пропустить часть из них.

## 5. Награда за снимок

~~~text
round(100 × LocTierPay × ThemePay × AnomalyPay × ModPay × RoomPay
      × GoldenKey × Hazard × MultiScanCombo × Streak × 4^P)
~~~

- Golden Key даёт ×1,5 при активном ключе. Hazard даёт ×1,5 только за снимок преследователя.
- Streak учитывает предыдущие успешные этажи. Серия растёт на 3% за этаж и достигает ×1,5 после 17 этажей. Ложный скан без Retry сбрасывает серию.
- ScanNumber начинается с 1 на каждом этаже. Повторный снимок той же цели не оплачивается и не увеличивает Combo.
- Сервер проверяет цель и доступную плёнку, рассчитывает множители и округляет выплату один раз за снимок.

| Успешный снимок | Combo | Выплата при остальных множителях ×1 | Всего за этаж |
|---:|---:|---:|---:|
| 1 | ×1 | $100 | $100 |
| 2 | ×1,5 | $150 | $250 |
| 3 | ×2 | $200 | $450 |
| 4 | ×2,5 | $250 | $700 |
| 5 | ×3 | $300 | $1 000 |
| 6 | ×3 | $300 | $1 300 |

**Проверка максимальной комбинации при P0.** Если генератор допускает WorldEater в комнате Void на локации Secret с темой Inferno и модификатором Nightmare, с ключом, максимальным Combo и Streak один снимок принесёт $100 693.

~~~text
round(100 × 2.5 × 1.7 × 12 × 1.5 × 1.3 × 1.5 × 1.5 × 3 × 1.5) = 100693
~~~

## 6. Офлайн-дрон

Разблокировка стоит $4 400. Дрон уровня 0 сразу начинает работать при выходе игрока. Засчитываются только полностью пройденные двери. Время отсутствия ограничено восемью часами, накопление также ограничено вместимостью.

| Уровень | Секунд на дверь | За дверь при P0 | Вместимость | Максимум за отсутствие при P0 |
|---:|---:|---:|---:|---:|
| 0 | 600 | $650 | 2 | $1 300 |
| 1 | 564 | $750 | 2 | $1 500 |
| 2 | 530 | $850 | 3 | $2 550 |
| 4 | 468 | $1 050 | 4 | $4 200 |
| 6 | 414 | $1 250 | 5 | $6 250 |
| 10 | 323 | $1 650 | 7 | $11 550 |

На выплаты дрона влияет только его уровень и Prestige. Streak, Golden Key, Combo и Hazard не применяются. Офлайн-двери не увеличивают счётчик активных этажей. При входе используй уровень дрона и престиж на момент выхода. Сохраняй начисление и отметку о получении вместе, чтобы исключить повторную выдачу.

## 7. Prestige

Для перехода нужны одновременно деньги и успешные этажи текущего цикла. Цена растёт в 6 раз, множитель дохода в 4 раза. При неизменных остальных условиях денежная цель относительно заработка растёт в 1,5 раза за цикл.

| Новый Prestige | Цена | Успешных этажей | Доход после перехода |
|---|---:|---:|---:|
| P1 | $17 500 | 55 | ×4 |
| P2 | $105 000 | 65 | ×16 |
| P3 | $630 000 | 75 | ×64 |
| P4 | $3 780 000 | 85 | ×256 |
| P5 | $22 680 000 | 95 | ×1 024 |
| P6 | $136 080 000 | 105 | ×4 096 |
| P7 | $816 480 000 | 115 | ×16 384 |
| P8 | $4 898 880 000 | 125 | ×65 536 |

| Сбрасывается | Сохраняется |
|---|---|
| Cash до $0, Film до 1, купленный Luck до 0 | Открытие Drone, Anomaly Index |
| Streak, Combo и пройденные этажи текущего цикла | Косметика и достижения |
| Уровень Drone до 0 | Постоянная удача +2 за каждый Prestige до общего лимита 20 |

После P1 первый кадр получает ×4 и эффективный Luck 2. После P10 постоянный бонус полностью заполняет шкалу Luck. Если планируется более длинная прогрессия, понадобится пересмотреть роль этого улучшения.

## 8. Проверка баланса

Расчётная модель, 6 000 забегов на каждый темп. Время измеряется в активных минутах. Паузы для получения офлайн-дохода в него не включены.

| Метрика | 10 минут | 45 минут | Сразу после P1 |
|---|---:|---:|---:|
| Film | 2 | 4 | 1 |
| Купленный Luck | 0 | 2 | 0 |
| Эффективный Luck | 0 | 2 | 2 |
| Медианная выплата за этаж | $337 | $382 | $690 |
| Средняя выплата за этаж | $462 | $636 | $944 |
| Медианный баланс | $2 883 | $6 683 | $0 до первого снимка |
| Следующая цель | Открыть Drone | Накопить на P1 | Вернуть Film 2–3 |

Для 10-й и 45-й минут взята выплата за последний завершённый этаж при темпе 52,5 секунды, баланс до покупок на этом этаже. Для P1 отдельно рассчитаны 6 000 первых этажей с бонусом Luck +2. Без бонуса удачи прежняя приблизительная оценка составляла $680 по медиане и около $940 в среднем.

| Секунд на этаж | Медиана до Drone | Медиана до P1 с двумя дверями |
|---:|---:|---:|
| 45 | 10,5 мин | 51,8 мин |
| 52,5 | 12,3 мин | 60,4 мин |
| 60 | 14 мин | 69 мин |

При темпе 52,5 секунды медиана до P1 без дрона в расчёте дохода составляет 62,1 минуты, с одной дверью 61,3 минуты. При двух дверях центральные 80% забегов достигают P1 за 51,6–71,8 минуты, открывают Drone за 8,8–15,8 минуты.

### Допущения модели

- 8% попыток заканчиваются без выплаты и со сбросом серии. Это упрощение для оценки потерь. В игре ложный снимок после удачного может иметь другие последствия.
- После первого снимка вероятность найти каждую следующую цель равна 75%, пока хватает плёнки. После пропуска поиск заканчивается.
- Golden Key активен на 5% этажей. Локация, тема и модификатор выпадают независимо.
- Внутри редкости выбор равномерный среди 32 новых аномалий. Ограничения якорей и 13 старых аномалий в расчёт не вошли. RoomPay принят равным 1. Бонусы секретных комнат могут ускорить прогрессию.
- Покупки совершаются по маршруту раздела 1 сразу при наличии средств. В расчёте P1 две двери Drone 1 добавляют $1 500 при проверке доступности престижа. Реальное время отсутствия для двух дверей на этом уровне — 18 минут 48 секунд.
- Модель проверяет первый цикл и старт P1. Сроки более поздних престижей требуют отдельного теста.

## 9. Проверка после релиза

После первых 500–1 000 игроков сравни медиану и 10-й и 90-й процентили времени до Drone и P1. Отдельно отслеживай длительность этажа, частоту ошибок, количество успешных снимков, доход от секретных комнат и долю офлайн-выплат.

| Наблюдение | Что проверить первым |
|---|---|
| Drone открывается позже 15 минут | Цену DronePrice и доход после Film 2 |
| P1 наступает позже 70 минут | Какое условие задерживает игрока — деньги или 55 успешных этажей |
| P1 наступает раньше 50 минут | Доход от Combo, частоту редких комбинаций и пропуск улучшений |
| Игроки редко покупают Film 4–6 | Частоту этажей с 4–6 доступными целями и время поиска |
| Поздние Prestige дают слишком большие суммы | Точность хранения целых денежных значений и отображение K, M, B, T, Qa |

Сначала меняй один параметр за раз. Основные настройки для первого цикла — DronePrice, PrestigeBaseCost и AnomalyCountWeights.
