--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SurvivalConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalConfig") :: ModuleScript)

local HUDController = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

-- Ссылки на элементы UI
local mainGui: ScreenGui? = nil
local statusFrame: Frame? = nil
local dayLabel: TextLabel? = nil
local timeLabel: TextLabel? = nil
local dangerLabel: TextLabel? = nil
local freezeOverlay: ImageLabel? = nil

local healthBar: Frame? = nil
local hungerBar: Frame? = nil
local coldBar: Frame? = nil
local staminaBar: Frame? = nil

-- Создание структуры HUD программно
local function setupHUD()
    mainGui = Instance.new("ScreenGui")
    mainGui.Name = "SurvivalHUD"
    mainGui.ResetOnSpawn = false

    -- Контейнер для полос статов в левом нижнем углу
    statusFrame = Instance.new("Frame")
    statusFrame.Name = "StatusFrame"
    statusFrame.Size = UDim2.new(0, 250, 0, 160)
    statusFrame.Position = UDim2.new(0, 20, 1, -180)
    statusFrame.BackgroundTransparency = 1
    statusFrame.Parent = mainGui

    -- Общая функция создания полосы состояния
    local function createBar(name: string, index: number, color: Color3, labelText: string)
        local bg = Instance.new("Frame")
        bg.Name = name .. "_BG"
        bg.Size = UDim2.new(1, 0, 0, 25)
        bg.Position = UDim2.new(0, 0, 0, (index - 1) * 35)
        bg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        bg.BorderSizePixel = 1
        bg.Parent = statusFrame

        local bar = Instance.new("Frame")
        bar.Name = name .. "_Bar"
        bar.Size = UDim2.new(1, 0, 1, 0)
        bar.BackgroundColor3 = color
        bar.BorderSizePixel = 0
        bar.Parent = bg

        local text = Instance.new("TextLabel")
        text.Name = "Label"
        text.Size = UDim2.new(1, -10, 1, 0)
        text.Position = UDim2.new(0, 10, 0, 0)
        text.BackgroundTransparency = 1
        text.Text = labelText
        text.TextColor3 = Color3.fromRGB(255, 255, 255)
        text.Font = Enum.Font.SourceSansBold
        text.TextSize = 14
        text.TextXAlignment = Enum.TextXAlignment.Left
        text.Parent = bg

        return bar
    end

    healthBar = createBar("Health", 1, Color3.fromRGB(200, 50, 50), "❤️ Здоровье")
    hungerBar = createBar("Hunger", 2, Color3.fromRGB(220, 130, 40), "🍗 Голод")
    coldBar = createBar("Cold", 3, Color3.fromRGB(50, 150, 200), "❄️ Тепло")
    staminaBar = createBar("Stamina", 4, Color3.fromRGB(50, 180, 100), "🏃 Выносливость")

    -- Панель дня и ночи в верхней части экрана
    local topFrame = Instance.new("Frame")
    topFrame.Name = "TopFrame"
    topFrame.Size = UDim2.new(0, 300, 0, 60)
    topFrame.Position = UDim2.new(0.5, -150, 0, 15)
    topFrame.BackgroundTransparency = 1
    topFrame.Parent = mainGui

    dayLabel = Instance.new("TextLabel")
    dayLabel.Name = "DayLabel"
    dayLabel.Size = UDim2.new(1, 0, 0, 30)
    dayLabel.Position = UDim2.new(0, 0, 0, 0)
    dayLabel.BackgroundTransparency = 1
    dayLabel.Text = "День 1"
    dayLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    dayLabel.Font = Enum.Font.SourceSansBold
    dayLabel.TextSize = 24
    dayLabel.Parent = topFrame

    timeLabel = Instance.new("TextLabel")
    timeLabel.Name = "TimeLabel"
    timeLabel.Size = UDim2.new(1, 0, 0, 20)
    timeLabel.Position = UDim2.new(0, 0, 0, 30)
    timeLabel.BackgroundTransparency = 1
    timeLabel.Text = "Осталось: 120 сек (☀️ День)"
    timeLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    timeLabel.Font = Enum.Font.SourceSans
    timeLabel.TextSize = 16
    timeLabel.Parent = topFrame

    -- Индикатор уровня опасности
    dangerLabel = Instance.new("TextLabel")
    dangerLabel.Name = "DangerLabel"
    dangerLabel.Size = UDim2.new(0, 200, 0, 30)
    dangerLabel.Position = UDim2.new(1, -220, 0, 20)
    dangerLabel.BackgroundTransparency = 1
    dangerLabel.Text = "🌧️ Угроза: ⭐☆☆☆☆"
    dangerLabel.TextColor3 = Color3.fromRGB(80, 180, 255)
    dangerLabel.Font = Enum.Font.SourceSansBold
    dangerLabel.TextSize = 18
    dangerLabel.TextXAlignment = Enum.TextXAlignment.Right
    dangerLabel.Parent = mainGui

    -- Эффект обморожения на весь экран (изморозь)
    freezeOverlay = Instance.new("ImageLabel")
    freezeOverlay.Name = "FreezeOverlay"
    freezeOverlay.Size = UDim2.new(1, 0, 1, 0)
    freezeOverlay.BackgroundTransparency = 1
    freezeOverlay.Image = "rbxassetid://5061611009" -- Изображение изморози
    freezeOverlay.ImageColor3 = Color3.fromRGB(150, 220, 255)
    freezeOverlay.ImageTransparency = 1 -- По дефолту прозрачно
    freezeOverlay.Parent = mainGui

    mainGui.Parent = playerGui
end

-- Плавно обновляет масштаб полосы через твин
local function tweenBar(bar: Frame?, value: number, maxValue: number)
    if not bar then return end
    local percent = math.clamp(value / maxValue, 0, 1)
    TweenService:Create(bar, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(percent, 0, 1, 0)
    }):Play()
end

function HUDController.Start()
    setupHUD()

    -- Синхронизация статов
    local UpdateStats = ReplicatedStorage:WaitForChild("UpdateStats") :: RemoteEvent
    UpdateStats.OnClientEvent:Connect(function(hunger: number, cold: number, stamina: number)
        local character = player.Character
        if character then
            local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?
            if humanoid then
                tweenBar(healthBar, humanoid.Health, humanoid.MaxHealth)
            end
        end

        tweenBar(hungerBar, hunger, SurvivalConfig.MAX_HUNGER)
        tweenBar(coldBar, cold, SurvivalConfig.MAX_COLD)
        tweenBar(staminaBar, stamina, SurvivalConfig.MAX_STAMINA)

        -- Управление эффектом замерзания
        if freezeOverlay then
            local freezePercent = 1 - (cold / SurvivalConfig.MAX_COLD)
            if cold < 40 then
                -- Плавно проявляем лед, максимум 0.6 прозрачности
                freezeOverlay.ImageTransparency = math.clamp(1 - (freezePercent * 1.5), 0.4, 1)
            else
                freezeOverlay.ImageTransparency = 1
            end
        end
    end)

    -- Отслеживание изменения времени суток и дней
    local CurrentDayValue = ReplicatedStorage:WaitForChild("CurrentDay") :: IntValue
    local IsNightValue = ReplicatedStorage:WaitForChild("IsNight") :: BoolValue
    local TimeRemainingValue = ReplicatedStorage:WaitForChild("TimeRemaining") :: IntValue

    local function updateClockUI()
        local dayNum = CurrentDayValue.Value
        local isNight = IsNightValue.Value
        local rTime = TimeRemainingValue.Value

        if dayLabel then
            dayLabel.Text = (isNight and "Ночь " or "День ") .. tostring(dayNum)
        end

        if timeLabel then
            local cycleString = isNight and "🌙 Ночь" or "☀️ День"
            timeLabel.Text = string.format("Осталось: %d сек (%s)", rTime, cycleString)
        end

        -- Обновление индикатора опасности дождя
        if dangerLabel then
            local dangerStars = "⭐☆☆☆☆"
            if dayNum >= 99 then
                dangerStars = "⭐⭐⭐⭐⭐"
            elseif dayNum >= 75 then
                dangerStars = "⭐⭐⭐⭐★"
            elseif dayNum >= 50 then
                dangerStars = "⭐⭐⭐★★"
            elseif dayNum >= 30 then
                dangerStars = "⭐⭐★★★"
            elseif dayNum >= 15 then
                dangerStars = "⭐★★★★"
            end
            dangerLabel.Text = "🌧️ Угроза: " .. dangerStars
        end
    end

    CurrentDayValue.Changed:Connect(updateClockUI)
    IsNightValue.Changed:Connect(updateClockUI)
    TimeRemainingValue.Changed:Connect(updateClockUI)

    updateClockUI()
end

return HUDController
