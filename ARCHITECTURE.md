# ARCHITECTURE.md — Технический чертёж для вайбкодинга (Rojo + Luau)

Этот документ предназначен для этапа разработки (**Neon / Carbon / Hydrogen**): здесь зафиксированы стек, структура папок, схема сохранений и контракты модулей, чтобы код с самого начала был чистым и легко масштабировался.

---

## 1. Технический стек

* **Язык:** Luau (`--!strict` где уместно).
* **Синхронизация:** `Rokit` + `Rojo 7.x` (`default.project.json`).
* **Пакеты (`Wally`):**
  * `loleris/profilestore` — надёжное хранение данных игроков с защитой от потери/дюпа и поддержкой оффлайн-времени (`LastLogoutUnix`).
  * `sleitnick/trove` (опционально) — аккуратная очистка временных объектов, моделей и соединений при удалении комнаты.
* **Среда сборки:** Windows PC (Roblox Studio + VS Code / Antigravity) + GitHub для синхронизации с MacBook.

---

## 2. Структура проекта (Rojo)

```text
anomaly-hotel/
├── DESIGN.md
├── GRAPHICS_AND_TOOLS.md
├── WORKFLOW_PLAN.md
├── ARCHITECTURE.md
├── rokit.toml
├── wally.toml
├── default.project.json
├── ServerPackages/                  # Wally-пакеты (ProfileStore и др.)
├── Packages/                        # Клиентские/общие пакеты (Trove и др.)
└── src/
    ├── ReplicatedStorage/
    │   └── Shared/
    │       ├── Configs/
    │       │   ├── RarityConfig.luau        # Таблицы тиров локаций, аномалий и модификаторов
    │       │   ├── LocationsConfig.luau     # Варианты комнат и биомов внутри каждой редкости
    │       │   ├── AnomaliesConfig.luau     # Метаданные 50+ аномалий (имя, базовый шанс, награда, биом, описание)
    │       │   ├── UpgradesConfig.luau      # Формулы цен Luck, Drone, Scanner, Prestige
    │       │   └── ShopConfig.luau          # ID Game Passes и Developer Products
    │       ├── Remotes.luau                 # Централизованное создание/получение RemoteEvent & RemoteFunction
    │       └── Utils/
    │           └── WeightedRoll.luau        # Чистая математика взвешенного ролла с учётом TotalLuck
    │
    ├── ServerScriptService/
    │   └── Server/
    │       ├── DataManager.luau             # ProfileStore + расчёт TotalLuck + Group Check (30%!)
    │       ├── ShiftManager.luau            # Управление забегами игроков (генерация комнаты, проверка выходов и фото)
    │       ├── LocationBuilder.luau         # Модульная сборка комнат по Socket-точкам + зачистка
    │       ├── AnomalySpawner.luau          # Подгрузка нужного модуля аномалии + применение Модификаторов
    │       ├── OfflineVaultManager.luau     # Оффлайн-дрон, расчёт os.time(), двери-слоты, таймеры и ускорение
    │       ├── MarketplaceHandler.luau      # ProcessReceipt (Dev Products) + кэш Game Passes
    │       ├── ServerEventsManager.luau     # Server Luck x3, Blood Hour каждые 15 мин, чат-анонсы редких дропов
    │       └── Anomalies/                   # <-- Сюда пачками добавляются модули аномалий!
    │           ├── _TemplateAnomaly.luau    # Эталонный шаблон (Spawn / Cleanup / OnScanned)
    │           └── ...
    │
    └── StarterPlayer/
        └── StarterPlayerScripts/
            └── Client/
                ├── ScannerController.luau   # Наведение, вспышка, отправка запроса фиксации на сервер
                ├── CutsceneReveal.luau      # Полноэкранные анимации Rare / Epic / Mythic / 1M+
                ├── VaultDoorVisuals.luau    # 3D-таймеры и лампы над дверями на стене OFFLINE VAULT
                ├── JuiceController.luau     # Звуки, твины, тряска камеры, смена Atmosphere/Lighting
                └── UI/
                    ├── HUDController.luau   # Деньги, Streak, Удача, кнопка Index/Shop/Prestige
                    ├── IndexUI.luau         # Папка аномалий + модификаторы + локации + сеты
                    ├── ShopUI.luau          # Магазин за Cash + Robux (цены через GetProductInfo!)
                    └── PrestigeUI.luau      # Окно Rebirth с предпросмотром бонусов
```

---

## 3. Схема данных игрока (`ProfileStore` Template)

```luau
local ProfileTemplate = {
    Cash = 0,
    XP = 0,
    Prestige = 0,
    BestStreak = 0,

    -- Прокачка за Cash (сбрасывается при Prestige)
    Upgrades = {
        LuckLevel = 0,
        ScannerLevel = 0,
        WalkSpeedLevel = 0,
        DroneUnlocked = false,
        DroneSpeedLevel = 0,
        DroneLuckLevel = 0,
        DroneOfflineCapLevel = 0,
    },

    -- Коллекция (НЕ сбрасывается при Prestige!)
    Index = {
        Anomalies = {
            -- ["EyePainting"] = { Discovered = true, Count = 3, Modifiers = { Normal = true, Phantom = true } }
        },
        Locations = {
            -- ["Poolrooms_Expanded"] = true
        },
        EquippedTitle = "",
        EquippedShowcaseId = "",
    },

    -- Стена оффлайн-дверей OFFLINE VAULT
    Vault = {
        MaxSlots = 3,
        Doors = {
            -- [1] = {
            --     Occupied = true,
            --     AnomalyId = "RadiationStalker",
            --     LocationVariantId = "Radiation_Rare_A",
            --     ModifierId = "Glitch",
            --     State = "Locked" | "Cracking" | "Ready",
            --     CrackDurationSec = 1800,
            --     CrackRemainingSec = 1800,
            --     LastTickUnix = 0,
            -- }
        },
    },

    -- Социалка и возвраты
    Social = {
        GroupBonusClaimed = false,
        RedeemedCodes = {},
        DailyStreak = 0,
        LastDailyClaimUnix = 0,
    },

    -- Метрики для оффлайн-расчёта
    LastLogoutUnix = 0,
    CompletedFirstOnboarding = false,
}
```

---

## 4. Как работает модульный конструктор локаций (`LocationBuilder`)

Чтобы локация менялась **чаще, чем раз в редкость** и не требовала сотен ручных карт:

1. В `ReplicatedStorage/Assets/RoomModules/` хранятся **строительные блоки (Models)** с точкой привязки `EntryPivot` и `ExitPivot` (и опционально `BranchSocket` для боковой комнаты/лестницы):
   * Базовые коридоры: `Hotel_Corridor_A`, `Hotel_Corridor_B`, `Hotel_Service_C`.
   * Боковые модули (`Uncommon`): `SideRoom_Bedroom`, `SideRoom_Laundry`, `SideRoom_Kitchen`.
   * Развилки и биомы (`Expanded / Rare`): `Branch_Backrooms`, `Branch_Poolrooms`, `Branch_RadiationLab`.
   * Вторые уровни (`Epic+`): `Stairs_HotelBalcony`, `Stairs_BunkerDown`.
2. У каждого модуля в тегах/атрибутах прописаны:
   * `Biome = "Hotel" | "Radiation" | "Backrooms" | "Poolrooms" | "Rift"`
   * `AnomalyAnchor` — папка с точками (`CFrame`), куда безопасно могут спавниться аномалии (стены, стол, потолок, коридор, за стеклом), чтобы ничего не висело в пустоте и не застревало в стене!
3. **Изоляция забега (Anti-Collision & Clean):**
   * Каждая активная комната игрока (или кооп-пати 1–4 чел.) создаётся в отдельной координатной полосе по оси X/Z (например, слот `RunSlotIndex * 500` стадов в стороне от лобби), либо на клиенте для одиночных комнат, чтобы игроки из разных смен не мешали друг другу!
   * Как только игрок перешёл в следующую комнату (`Room N+1`), `Room N-1` уничтожается (`Trove:Destroy()`), освобождая память.

---

## 5. Жизненный цикл модуля аномалии (`_TemplateAnomaly.luau`)

Каждая аномалия — это компактный модуль с единым контрактом:

```luau
export type AnomalyContext = {
    RoomModel: Model,
    AnchorPoints: { BasePart },
    ModifierId: string, -- "Normal" | "Giant" | "Golden" | "Phantom" | "Glitch" | "Rainbow" | "Void"
    Players: { Player },
}

local Anomaly = {}
Anomaly.Id = "ExampleAnomaly"

-- Вызывается сервером при создании комнаты
function Anomaly.Spawn(ctx: AnomalyContext): (() -> ())
    -- Создаёт/меняет объекты внутри ctx.RoomModel,
    -- вешает атрибут TargetAnomalyPart = true на кликабельную цель
    -- и возвращает функцию cleanup() для гарантированной очистки
    return function()
        -- cleanup
    end
end

return Anomaly
```

*Плюс такого подхода:*
1. Модификатор (`Giant`, `Rainbow`, `Phantom` и т.д.) накладывается **одним общим хелпером** поверх созданной аномалии — автору конкретной аномалии даже не нужно думать про 7 модификаторов!
2. За счёт простоты контракта модели класса **Hydrogen** и **субагенты** смогут безопасно писать десятки новых аномалий, не ломая остальную игру.

---

## 6. Безопасность (Анти-чит и Защита Покупок)

1. **Никакого доверия клиенту в наградах:**
   * Клиент при клике сканером отправляет на сервер только `{ HitPart: Instance, RayOrigin, RayDirection }`.
   * **Сервер** проверяет: игрок действительно в этой комнате? Расстояние до цели адекватное? У объекта есть серверный тег/ссылка на активную аномалию этой комнаты? И только тогда сервер начисляет деньги, обновляет `Index` и открывает `QUARANTINE EXIT`.
2. **То же с выходом в дверь:** дверь проверяет касание на сервере + проверяет, что текущая комната действительно чистая (если это `SAFE EXIT`) или аномалия уже зафиксирована (`QUARANTINE EXIT`).
3. **Покупки через `ProcessReceipt`:**
   * Обязательно возвращать `Enum.ProductPurchaseDecision.PurchaseGranted` только **после** успешного начисления бонуса в активный `Profile` и записи ID транзакции (чтобы избежать двойного зачисления при сбое).
   * Цены в UI **всегда** подгружаются динамически через `MarketplaceService:GetProductInfo()`.
