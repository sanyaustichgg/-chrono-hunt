local shared=game.ReplicatedStorage:WaitForChild("Chrono")
local player=game.Players.LocalPlayer
local UIS=game:GetService("UserInputService")
local cfg=require(shared:WaitForChild("Config"))
local shoot=shared:WaitForChild("Shoot")
local ui=require(script.Parent:WaitForChild("Journal"))
local RunService=game:GetService("RunService")
local flightEvent=shared:WaitForChild("GuidedFlight")
local steer=shared:WaitForChild("Steer")
local settings=cfg.Guided
local flying=false
local frame
local restore
local overlay=Instance.new("ScreenGui")
overlay.Name="FlightView"
overlay.Enabled=false
overlay.ResetOnSpawn=false
overlay.Parent=player:WaitForChild("PlayerGui")
local function mark(name,size,y,color)
	local bar=Instance.new("Frame")
	bar.Name=name
	bar.AnchorPoint=Vector2.new(.5,.5)
	bar.Position=UDim2.fromScale(.5,y)
	bar.Size=size
	bar.BackgroundColor3=color
	bar.BorderSizePixel=0
	bar.Parent=overlay
	return bar
end
mark("Sight",UDim2.fromOffset(5,5),.5,Color3.fromRGB(191,255,247))
local timer=mark("FlightTime",UDim2.fromOffset(140,4),.84,Color3.fromRGB(101,245,219))
local touch,origin
UIS.InputBegan:Connect(function(input)
	if flying and input.UserInputType==Enum.UserInputType.Touch and not touch then
		touch=input
		origin=Vector2.new(input.Position.X,input.Position.Y)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input==touch then touch=nil end
end)

local function returnCamera()
	if not restore then return end
	flying=false
	touch=nil
	overlay.Enabled=false
	if frame then frame:Disconnect() end
	local saved=restore
	local camera=saved.Camera
	UIS.MouseBehavior=saved.Mouse
	UIS.MouseIconEnabled=saved.Icon
	local start=camera.CFrame
	local fov=camera.FieldOfView
	local timeElapsed=0
	frame=RunService.RenderStepped:Connect(function(dt)
		timeElapsed+=dt
		local t=math.clamp(timeElapsed/settings.CameraBlend,0,1)
		local alpha=t*t*(3-2*t)
		local offset=if saved.Root and saved.Root.Parent then saved.Root.Position-saved.RootStart else Vector3.zero
		camera.CFrame=start:Lerp(saved.View+offset,alpha)
		camera.FieldOfView=fov+(saved.Fov-fov)*alpha
		if t==1 then
			frame:Disconnect()
			frame=nil
			restore=nil
			camera.CameraType=saved.Type
		end
	end)
end

flightEvent.OnClientEvent:Connect(function(kind,tip)
	if kind=="end" then returnCamera() return end
	if restore or not tip then return end
	local camera=workspace.CurrentCamera
	local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	restore={Camera=camera,View=camera.CFrame,Fov=camera.FieldOfView,Type=camera.CameraType,
		Root=root,RootStart=root and root.Position,Mouse=UIS.MouseBehavior,Icon=UIS.MouseIconEnabled}
	local saved=restore
	camera.CameraType=Enum.CameraType.Scriptable
	flying=true
	overlay.Enabled=true
	if UIS.MouseEnabled then UIS.MouseBehavior=Enum.MouseBehavior.LockCenter UIS.MouseIconEnabled=false end
	local age,send=0,0
	local input=Vector2.zero
	frame=RunService.RenderStepped:Connect(function(dt)
		if not tip.Parent or player.Character==nil then returnCamera() return end
		age+=dt
		local target=Vector2.zero
		if touch then
			target=(Vector2.new(touch.Position.X,touch.Position.Y)-origin)/70
		elseif UIS.MouseEnabled then
			target=UIS:GetMouseDelta()/math.max(dt*700,2)
		end
		if target.Magnitude>1 then target=target.Unit end
		input=input:Lerp(target,1-math.exp(-dt*17))
		send+=dt
		if send>=settings.InputInterval then send=0 steer:FireServer(input) end
		local view=tip.CFrame*CFrame.new(0,.27,1.35)
		local alpha=math.clamp(age/settings.CameraBlend,0,1)
		alpha=alpha*alpha*(3-2*alpha)
		camera.CFrame=if alpha<1 then saved.View:Lerp(view,alpha) else camera.CFrame:Lerp(view,1-math.exp(-dt*32))
		camera.FieldOfView=saved.Fov+(settings.Fov-saved.Fov)*alpha
		timer.Size=UDim2.fromOffset(140*math.max(0,1-age/settings.Duration),4)
	end)
end)
player.CharacterRemoving:Connect(function()
	if flying then returnCamera() end
end)
local last=-math.huge
local function fire(pos)
	if restore or ui.blocked() or time()-last<cfg.Flight+cfg.Reload then return end
	local char=player.Character
	if not char or not char:FindFirstChild("Гарпун") then return end
	last=time()
	local ray=workspace.CurrentCamera:ViewportPointToRay(pos.X,pos.Y)
	local filter=RaycastParams.new()
	filter.FilterType=Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances={char}
	local hit=workspace:Raycast(ray.Origin,ray.Direction*(cfg.Range+100),filter)
	shoot:FireServer(if hit then hit.Position else ray.Origin+ray.Direction*cfg.Range)
end
UIS.InputBegan:Connect(function(input,used)
	if not used and input.UserInputType==Enum.UserInputType.MouseButton1 then fire(UIS:GetMouseLocation()) end
end)
UIS.TouchTapInWorld:Connect(function(pos,used) if not used then fire(pos) end end)
shared:WaitForChild("Feedback").OnClientEvent:Connect(function(kind,data)
	if kind=="hatch" then ui.hatch(data) else ui.hint(data) end
end)
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end)
