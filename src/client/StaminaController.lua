--!strict
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local StaminaController = {}

local player = Players.LocalPlayer
local SprintStateChanged = ReplicatedStorage:WaitForChild("SprintStateChanged") :: RemoteEvent

local isSprinting = false

-- Функция переключения состояния бега
local function setSprinting(state: boolean)
    if isSprinting == state then return end
    isSprinting = state

    -- Уведомляем сервер об изменении состояния спринта
    SprintStateChanged:FireServer(state)

    -- Динамическое изменение Field of View камеры
    local camera = Workspace.CurrentCamera
    if camera then
        local targetFOV = state and 80 or 70
        local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local tween = game:GetService("TweenService"):Create(camera, info, {FieldOfView = targetFOV})
        tween:Play()
    end
end

function StaminaController.Start()
    -- Отслеживание нажатия Shift на ПК
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.LeftShift then
            setSprinting(true)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.LeftShift then
            setSprinting(false)
        end
    end)

    -- Дополнительно сбрасываем спринт, если игрок остановился
    task.spawn(function()
        while true do
            task.wait(0.2)
            if isSprinting then
                local character = player.Character
                if character then
                    local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?
                    if humanoid then
                        -- Если игрок стоит на месте, выключаем спринт
                        if humanoid.MoveDirection.Magnitude == 0 then
                            setSprinting(false)
                        end
                    end
                end
            end
        end
    end)
end

return StaminaController
