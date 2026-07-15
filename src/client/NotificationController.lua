--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local NotificationController = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local notificationGui: ScreenGui? = nil
local messageFrame: Frame? = nil
local alertLabel: TextLabel? = nil
local typingSound: Sound? = nil

local isTyping = false

local function setupNotificationUI()
    notificationGui = Instance.new("ScreenGui")
    notificationGui.Name = "NotificationHUD"
    notificationGui.ResetOnSpawn = false

    -- Горизонтальный контейнер внизу по центру
    messageFrame = Instance.new("Frame")
    messageFrame.Name = "MessageFrame"
    messageFrame.Size = UDim2.new(0, 600, 0, 70)
    messageFrame.Position = UDim2.new(0.5, -300, 1, -100)
    messageFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    messageFrame.BackgroundTransparency = 0.4
    messageFrame.BorderSizePixel = 2
    messageFrame.BorderColor3 = Color3.fromRGB(150, 50, 50)
    messageFrame.Parent = notificationGui

    alertLabel = Instance.new("TextLabel")
    alertLabel.Name = "AlertLabel"
    alertLabel.Size = UDim2.new(1, -20, 1, -20)
    alertLabel.Position = UDim2.new(0, 10, 0, 10)
    alertLabel.BackgroundTransparency = 1
    alertLabel.Text = ""
    alertLabel.TextColor3 = Color3.fromRGB(255, 230, 100)
    alertLabel.Font = Enum.Font.Code
    alertLabel.TextSize = 16
    alertLabel.TextWrapped = true
    alertLabel.TextXAlignment = Enum.TextXAlignment.Center
    alertLabel.TextYAlignment = Enum.TextYAlignment.Center
    alertLabel.Parent = messageFrame

    -- Локальный звук печати
    typingSound = Instance.new("Sound")
    typingSound.SoundId = "rbxassetid://9113753556" -- Короткий звук клика/клавиши
    typingSound.Volume = 0.5
    typingSound.Parent = SoundService

    notificationGui.Parent = playerGui
end

-- Печатает текст посимвольно (Typewriter Effect)
local function typewrite(text: string)
    if not alertLabel then return end
    isTyping = true
    alertLabel.Text = ""

    -- Если сообщение экстренное (с предупреждающим знаком), красим рамку в красный
    if string.find(text, "⚠️") or string.find(text, "Внимание") or string.find(text, "Экстренные") then
        if messageFrame then
            messageFrame.BorderColor3 = Color3.fromRGB(255, 50, 50)
            messageFrame.BackgroundColor3 = Color3.fromRGB(40, 10, 10)
        end
        alertLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    else
        if messageFrame then
            messageFrame.BorderColor3 = Color3.fromRGB(50, 150, 50)
            messageFrame.BackgroundColor3 = Color3.fromRGB(10, 25, 10)
        end
        alertLabel.TextColor3 = Color3.fromRGB(200, 255, 200)
    end

    for i = 1, #text do
        if not isTyping then break end
        alertLabel.Text = string.sub(text, 1, i)

        -- Проигрываем легкий звук каждую пару символов
        if i % 3 == 0 and typingSound then
            typingSound:Play()
        end
        task.wait(0.04)
    end

    isTyping = false
end

function NotificationController.Start()
    setupNotificationUI()

    local DayChanged = ReplicatedStorage:WaitForChild("DayChanged") :: RemoteEvent
    DayChanged.OnClientEvent:Connect(function(day: number, message: string)
        -- Принудительно сбрасываем текущую печать, если она активна
        isTyping = false
        task.wait(0.1)

        typewrite(string.format("День %d: %s", day, message))
    end)
end

return NotificationController
