-- MapVotingGui handler - lets players vote for the next map

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local gameEvent = ReplicatedStorage:WaitForChild("GameEvent")
local mapVote = ReplicatedStorage:WaitForChild("MapVote")

local gui = script.Parent
local mainFrame = gui:WaitForChild("MainFrame")
local timerLabel = mainFrame:WaitForChild("TimerLabel")
local resultLabel = mainFrame:WaitForChild("ResultLabel")

local buttons = {}
local voteCounts = {}
for i = 1, 4 do
	buttons[i] = mainFrame:WaitForChild("Option" .. i)
	voteCounts[i] = buttons[i]:WaitForChild("VoteCount")
	buttons[i].MouseButton1Click:Connect(function()
		mapVote:FireServer(i)
		-- Highlight selected
		for j = 1, 4 do
			buttons[j].BackgroundColor3 = (j == i)
				and Color3.fromRGB(60, 80, 50)
			or  Color3.fromRGB(30, 30, 40)
		end
	end)
end

gameEvent.OnClientEvent:Connect(function(event, data)
	if event == "votingStart" then
		mainFrame.Visible = true
		resultLabel.Visible = false
		resultLabel.Text = ""
		for i = 1, 4 do
			buttons[i].BackgroundColor3 = Color3.fromRGB(30, 30, 40)
			voteCounts[i].Text = "0"
			buttons[i].Text = data.options[i] or ("Option " .. i)
		end
		timerLabel.Text = "Vote now! " .. data.duration .. "s"

	elseif event == "votingUpdate" then
		for i = 1, 4 do
			voteCounts[i].Text = tostring(data[i] or 0)
		end

	elseif event == "votingTimer" then
		timerLabel.Text = "Vote now! " .. data .. "s"

	elseif event == "votingEnd" then
		timerLabel.Text = ""
		if data.restart then
			resultLabel.Text = data.winner .. " is not available yet! Revoting..."
			resultLabel.TextColor3 = Color3.fromRGB(255, 100, 50)
		else
			resultLabel.Text = data.winner .. " selected!"
			resultLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
		end
		resultLabel.Visible = true
		task.wait(3)
		mainFrame.Visible = false
	end
end)
