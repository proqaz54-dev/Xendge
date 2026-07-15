--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local SurvivalConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SurvivalConfig") :: ModuleScript)

local TimeManager = {}

-- Переменные состояния времени
local currentDay = 1
local isNight = false
local timeRemaining = SurvivalConfig.DAY_DURATION

-- Значения для репликации клиентам
local CurrentDayValue = Instance.new("IntValue")
CurrentDayValue.Name = "CurrentDay"
CurrentDayValue.Value = currentDay
CurrentDayValue.Parent = ReplicatedStorage

local IsNightValue = Instance.new("BoolValue")
IsNightValue.Name = "IsNight"
IsNightValue.Value = isNight
IsNightValue.Parent = ReplicatedStorage

local TimeRemainingValue = Instance.new("IntValue")
TimeRemainingValue.Name = "TimeRemaining"
TimeRemainingValue.Value = timeRemaining
TimeRemainingValue.Parent = ReplicatedStorage

-- Дистанционные события для оповещений
local DayChangedEvent = Instance.new("RemoteEvent")
DayChangedEvent.Name = "DayChanged"
DayChangedEvent.Parent = ReplicatedStorage

local function broadcastNotification(day: number)
    local message = SurvivalConfig.STORY_NOTIFICATIONS[day]
    if message then
        DayChangedEvent:FireAllClients(day, message)
    end
end

function TimeManager.Start()
    task.spawn(function()
        -- Отправляем стартовое оповещение первого дня
        task.wait(2)
        broadcastNotification(currentDay)

        while true do
            task.wait(1)
            timeRemaining = timeRemaining - 1
            TimeRemainingValue.Value = timeRemaining

            if timeRemaining <= 0 then
                if isNight then
                    -- Наступает новый день
                    isNight = false
                    currentDay = currentDay + 1
                    timeRemaining = SurvivalConfig.DAY_DURATION

                    CurrentDayValue.Value = currentDay
                    IsNightValue.Value = isNight

                    print("Наступил новый день: " .. tostring(currentDay))
                    broadcastNotification(currentDay)
                else
                    -- Наступает ночь
                    isNight = true
                    timeRemaining = SurvivalConfig.NIGHT_DURATION

                    IsNightValue.Value = isNight

                    print("Наступила ночь дня: " .. tostring(currentDay))
                    -- Если есть специальное ночное сообщение в конфиге для этого дня, можно отправить
                end
            end
        end
    end)
end

return TimeManager
