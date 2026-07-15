--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local RainManager = {}

-- Переменные окружения для плавной симуляции
local targetFogColor = Color3.fromRGB(150, 150, 150)
local targetFogEnd = 500
local targetBrightness = 2
local targetOutdoorAmbient = Color3.fromRGB(120, 120, 120)

-- Физический объект воды (высота подъема)
local waterPart: Part? = nil

-- Функция создания или обновления водяного блока для симуляции наводнения
local function updateWaterLevel(currentDay: number)
    if currentDay < 15 then return end

    -- Инициализируем воду, если её нет на карте
    if not waterPart then
        waterPart = workspace:FindFirstChild("WaterPart") :: Part?
        if not waterPart then
            waterPart = Instance.new("Part")
            waterPart.Name = "WaterPart"
            waterPart.Anchored = true
            waterPart.CanCollide = false
            waterPart.Material = Enum.Material.Water
            waterPart.Color = Color3.fromRGB(30, 60, 80)
            waterPart.Transparency = 0.4
            waterPart.Size = Vector3.new(2000, 2, 2000)
            -- Базовая начальная высота реки
            waterPart.CFrame = CFrame.new(0, -10, 0)
            waterPart.Parent = workspace
        end
    end

    if waterPart then
        -- Начиная с 15-го дня плавно увеличиваем уровень воды
        local baseHeight = -10
        local heightIncrease = (currentDay - 15) * 1.5 -- Поднимается на 1.5 студа за каждый день
        local targetY = baseHeight + heightIncrease

        -- Плавно сдвигаем уровень воды
        task.spawn(function()
            for i = 1, 30 do
                if not waterPart then break end
                local currentPos = waterPart.Position
                waterPart.Position = Vector3.new(currentPos.X, currentPos.Y + (targetY - currentPos.Y) / 10, currentPos.Z)
                task.wait(0.05)
            end
        end)
    end
end

-- Обновление атмосферных параметров на сервере
local function updateLightingSettings(currentDay: number, isNight: boolean)
    if isNight then
        targetFogColor = Color3.fromRGB(10, 15, 25)
        targetOutdoorAmbient = Color3.fromRGB(10, 10, 15)
        targetBrightness = 0.1

        -- Ночью туман сгущается по мере прогрессии дней
        targetFogEnd = math.max(30, 200 - (currentDay * 1.5))
    else
        -- Дневная погода становится мрачнее по мере дней
        local gloomLevel = math.min(0.9, currentDay / 100)

        targetFogColor = Color3.fromRGB(
            150 - (gloomLevel * 100),
            155 - (gloomLevel * 100),
            165 - (gloomLevel * 100)
        )
        targetOutdoorAmbient = Color3.fromRGB(
            100 - (gloomLevel * 80),
            100 - (gloomLevel * 80),
            110 - (gloomLevel * 80)
        )
        targetBrightness = 2.0 * (1 - gloomLevel)
        targetFogEnd = math.max(50, 500 - (currentDay * 4))
    end

    -- Плавный переход для освещения
    Lighting.FogColor = targetFogColor
    Lighting.FogEnd = targetFogEnd
    Lighting.Brightness = targetBrightness
    Lighting.OutdoorAmbient = targetOutdoorAmbient
end

-- Функция нанесения урона молнией игрокам рядом с точкой удара
local function strikeLightning()
    local players = Players:GetPlayers()
    if #players == 0 then return end

    -- Выбираем случайного выжившего
    local randomPlayer = players[math.random(1, #players)]
    local char = randomPlayer.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if hrp then
            local strikePos = hrp.Position + Vector3.new(math.random(-50, 50), 0, math.random(-50, 50))

            -- Рисуем визуальный эффект молнии (краткосрочный парт)
            local beam = Instance.new("Part")
            beam.Name = "LightningBolt"
            beam.Anchored = true
            beam.CanCollide = false
            beam.Color = Color3.fromRGB(180, 220, 255)
            beam.Material = Enum.Material.Neon
            beam.Size = Vector3.new(3, 500, 3)
            beam.CFrame = CFrame.new(strikePos + Vector3.new(0, 250, 0))
            beam.Parent = workspace

            -- Звук грома
            local sound = Instance.new("Sound")
            sound.SoundId = "rbxassetid://9114223163" -- ID звука взрыва/грома
            sound.Volume = 1.0
            sound.Parent = beam
            sound:Play()

            task.delay(0.2, function()
                beam:Destroy()
            end)

            -- Проверяем попадание по персонажам в радиусе 15 студов
            for _, p in players do
                local c = p.Character
                if c then
                    local p_hrp = c:FindFirstChild("HumanoidRootPart") :: BasePart?
                    local hum = c:FindFirstChild("Humanoid") :: Humanoid?
                    if p_hrp and hum then
                        local distance = (p_hrp.Position - strikePos).Magnitude
                        if distance < 15 then
                            hum:TakeDamage(50 * (1 - (distance / 15))) -- Чем ближе, тем больше урона
                        end
                    end
                end
            end
        end
    end
end

function RainManager.Start()
    local CurrentDayValue = ReplicatedStorage:WaitForChild("CurrentDay") :: IntValue
    local IsNightValue = ReplicatedStorage:WaitForChild("IsNight") :: BoolValue

    local function onStateChanged()
        updateLightingSettings(CurrentDayValue.Value, IsNightValue.Value)
        updateWaterLevel(CurrentDayValue.Value)
    end

    CurrentDayValue.Changed:Connect(onStateChanged)
    IsNightValue.Changed:Connect(onStateChanged)

    -- Первоначальная инициализация погоды
    onStateChanged()

    -- Потоковая логика молний на поздних этапах (день >= 75)
    task.spawn(function()
        while true do
            task.wait(math.random(10, 25))
            if CurrentDayValue.Value >= 75 then
                strikeLightning()
            end
        end
    end)
end

return RainManager
