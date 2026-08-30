-- AnnouncementGui handler - displays map announcements, notifications, and timer

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")
local gui = script.Parent
local announcementFrame = gui:WaitForChild("AnnouncementFrame")
local announcementText = announcementFrame:WaitForChild("AnnouncementText")
local notifLabel = gui:WaitForChild("NotificationLabel")
local timerLabel = gui:WaitForChild("TimerLabel")

local notifHideTask = nil

local function showNotification(text)
	notifLabel.Text = text
	notifLabel.Visible = true
	notifLabel.TextTransparency = 0
	notifLabel.BackgroundTransparency = 0.5
	if notifHideTask then task.cancel(notifHideTask) end
	notifHideTask = task.delay(4, function()
		local tween = TweenService:Create(notifLabel, TweenInfo.new(0.5), {
			TextTransparency = 1,
			BackgroundTransparency = 1,
		})
		tween:Play()
		tween.Completed:Connect(function()
			notifLabel.Visible = false
		end)
	end)
end

local function showAnnouncement(text)
	announcementText.Text = text
	announcementFrame.Visible = true
	announcementText.TextTransparency = 1

	local tween1 = TweenService:Create(announcementText, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {TextTransparency = 0})
	tween1:Play()

	task.wait(4)

	local tween3 = TweenService:Create(announcementText, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextTransparency = 1})
	tween3:Play()
	tween3.Completed:Connect(function()
		announcementFrame.Visible = false
	end)
end

gameEvent.OnClientEvent:Connect(function(event, data)
	if event == "mapAnnouncement" then
		task.spawn(showAnnouncement, data)
	elseif event == "notification" then
		showNotification(data)
	elseif event == "timer" then
		timerLabel.Text = data
		timerLabel.Visible = true
	elseif event == "roundEnd" then
		showNotification(data)
	end
end)
