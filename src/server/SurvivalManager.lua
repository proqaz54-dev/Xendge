--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SurvivalConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalConfig") :: ModuleScript)

local SurvivalManager = {}

-- Хранилище для активных игроков и их статов на сервере
local playerStats = {}

-- Remote events
local SprintStateChanged = Instance.new("RemoteEvent")
SprintStateChanged.Name = "SprintStateChanged"
SprintStateChanged.Parent = ReplicatedStorage

local UpdateStatsEvent = Instance.new("RemoteEvent")
UpdateStatsEvent.Name = "UpdateStats"
UpdateStatsEvent.Parent = ReplicatedStorage

-- Функция рейкаста для проверки укрытия
local function checkIsUnderShelter(character: Model): boolean
    local head = character:FindFirstChild("Head") :: BasePart
    if not head then return false end

    local rayOrigin = head.Position
    local rayDirection = Vector3.new(0, 300, 0) -- Направлен строго вверх

    local raycastParams = RaycastParams.new()
    raycastParams.FilterDescendantsInstances = {character}
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude

    local raycastResult = workspace:Raycast(rayOrigin, rayDirection, raycastParams)

    if raycastResult then
        local part = raycastResult.Instance
        if part and part.CanCollide == true then
            return true -- Игрок под плотной крышей
        end
    end

    return false
end

-- Инициализация статов игрока
local function onPlayerAdded(player: Player)
    playerStats[player.UserId] = {
        Hunger = SurvivalConfig.MAX_HUNGER,
        Cold = SurvivalConfig.MAX_COLD,
        Stamina = SurvivalConfig.MAX_STAMINA,
        IsSprinting = false
    }

    player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid") :: Humanoid
        humanoid.WalkSpeed = SurvivalConfig.WALK_SPEED

        humanoid.Died:Connect(function()
            -- Сброс статов при смерти
            local stats = playerStats[player.UserId]
            if stats then
                stats.Hunger = SurvivalConfig.MAX_HUNGER
                stats.Cold = SurvivalConfig.MAX_COLD
                stats.Stamina = SurvivalConfig.MAX_STAMINA
                stats.IsSprinting = false
            end
        end)
    end)
end

local function onPlayerRemoving(player: Player)
    playerStats[player.UserId] = nil
end

-- Обработка изменения состояния бега
SprintStateChanged.OnServerEvent:Connect(function(player, isSprinting: boolean)
    local stats = playerStats[player.UserId]
    if not stats then return end

    stats.IsSprinting = isSprinting

    local character = player.Character
    if character then
        local humanoid = character:FindFirstChild("Humanoid") :: Humanoid
        if humanoid and humanoid.Health > 0 then
            humanoid.WalkSpeed = isSprinting and SurvivalConfig.SPRINT_SPEED or SurvivalConfig.WALK_SPEED
        end
    end
end)

function SurvivalManager.Start()
    Players.PlayerAdded:Connect(onPlayerAdded)
    Players.PlayerRemoving:Connect(onPlayerRemoving)

    for _, player in Players:GetPlayers() do
        onPlayerAdded(player)
    end

    -- Основной цикл обновления статов (каждые 0.5 секунд)
    task.spawn(function()
        while true do
            task.wait(0.5)

            local isNight = ReplicatedStorage:WaitForChild("IsNight").Value :: boolean
            local currentDay = ReplicatedStorage:WaitForChild("CurrentDay").Value :: number

            for _, player in Players:GetPlayers() do
                local stats = playerStats[player.UserId]
                local character = player.Character
                if stats and character then
                    local humanoid = character:FindFirstChild("Humanoid") :: Humanoid
                    if humanoid and humanoid.Health > 0 then

                        -- Проверяем укрытие от дождя
                        local isSheltered = checkIsUnderShelter(character)

                        -- Расчет падения сытости
                        local hungerDecay = isNight and SurvivalConfig.HUNGER_DECAY_NIGHT or SurvivalConfig.HUNGER_DECAY_DAY
                        if stats.IsSprinting then
                            hungerDecay = hungerDecay * 1.5
                        end
                        stats.Hunger = math.max(0, stats.Hunger - (hungerDecay * 0.5))

                        -- Расчет холода (температуры тела)
                        if isSheltered then
                            -- Согреваемся в укрытии
                            stats.Cold = math.min(SurvivalConfig.MAX_COLD, stats.Cold + (SurvivalConfig.COLD_RESTORE_SHELTER * 0.5))
                        else
                            -- Теряем тепло под дождем
                            local coldDecay = isNight and SurvivalConfig.COLD_DECAY_NIGHT or SurvivalConfig.COLD_DECAY_DAY
                            stats.Cold = math.max(0, stats.Cold - (coldDecay * 0.5))
                        end

                        -- Управление выносливостью (Стаминой)
                        if stats.IsSprinting then
                            stats.Stamina = math.max(0, stats.Stamina - (SurvivalConfig.STAMINA_DRAIN_SPRINT * 0.5))
                            if stats.Stamina <= 0 then
                                -- Выносливость кончилась, принудительно останавливаем бег
                                stats.IsSprinting = false
                                humanoid.WalkSpeed = SurvivalConfig.WALK_SPEED
                            end
                        else
                            -- Восстанавливаем стамину
                            -- При обморожении или сильном голоде стамина восстанавливается медленнее
                            local recoverMultiplier = 1.0
                            if stats.Cold < 30 or stats.Hunger < 30 then
                                recoverMultiplier = 0.5
                            end
                            stats.Stamina = math.min(SurvivalConfig.MAX_STAMINA, stats.Stamina + (SurvivalConfig.STAMINA_RECOVER_BASE * 0.5 * recoverMultiplier))
                        end

                        -- Урон от негативных факторов
                        local damageToTake = 0

                        -- 1. Сильный голод
                        if stats.Hunger <= 0 then
                            damageToTake = damageToTake + 1 -- 2 HP в секунду (0.5 сек тики)
                        end

                        -- 2. Обморожение
                        if stats.Cold <= 0 then
                            damageToTake = damageToTake + 1.5 -- 3 HP в секунду
                        end

                        -- 3. Токсичный/кислотный дождь (с 30-го дня)
                        if currentDay >= 30 and not isSheltered then
                            damageToTake = damageToTake + 1 -- 2 HP в секунду под кислотным дождем
                        end

                        if damageToTake > 0 then
                            humanoid:TakeDamage(damageToTake)
                        end

                        -- Синхронизируем статы с клиентом
                        UpdateStatsEvent:FireClient(player, stats.Hunger, stats.Cold, stats.Stamina)
                    end
                end
            end
        end
    end)
end

return SurvivalManager
