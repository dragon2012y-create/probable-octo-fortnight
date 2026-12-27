-- 2K | ฆาตกรรมลึกลับ 2 เล็งเป้าอัตโนมัติ + วงกลม FOV (กระสุนวาปเข้าฆาตกร)
if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end
local Hub = { Running = true, Flags = { Aim = true, Fov = 300, ShowCircle = true, Wallbang = true, AutoFire = false, Mode = "ฆาตกร" }, Conns = {} }
getgenv().TwoK = Hub

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI

local isMobile = UIS.TouchEnabled and not UIS.MouseEnabled

-- ===== วงกลม FOV =====
local gui = Instance.new("ScreenGui")
gui.Name = "TwoKAimFov"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local circle = Instance.new("Frame")
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.Size = UDim2.fromOffset(600, 600)
circle.Position = UDim2.fromOffset(0, 0)
circle.Parent = gui
local cCorner = Instance.new("UICorner")
cCorner.CornerRadius = UDim.new(1, 0)
cCorner.Parent = circle
local cStroke = Instance.new("UIStroke")
cStroke.Thickness = 2
cStroke.Color = Color3.fromRGB(0, 255, 170)
cStroke.Transparency = 0.15
cStroke.Parent = circle

-- ===== ตัวช่วย =====
local function alive(p)
    local char = p.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum ~= nil and hrp ~= nil and hum.Health > 0
end

local function hasKnife(p)
    local char = p.Character
    local bp = p:FindFirstChild("Backpack")
    for _, cont in ipairs({ char, bp }) do
        if cont then
            for _, t in ipairs(cont:GetChildren()) do
                if t:IsA("Tool") and (t:GetAttribute("IsKnife") == true or t.Name == "Knife") then
                    return true
                end
            end
        end
    end
    return false
end

local function getAimPoint()
    if isMobile then
        local vp = Camera.ViewportSize
        return Vector2.new(vp.X / 2, vp.Y / 2), true
    end
    return UIS:GetMouseLocation(), false
end

local function getTarget()
    local aim = getAimPoint()
    local best, bestDist = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and alive(p) then
            local ok = true
            if Hub.Flags.Mode == "ฆาตกร" then ok = hasKnife(p) end
            if ok then
                local hrp = p.Character.HumanoidRootPart
                local sp, onScreen
                if isMobile then
                    sp, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                else
                    sp, onScreen = Camera:WorldToScreenPoint(hrp.Position)
                end
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - aim).Magnitude
                    if d <= Hub.Flags.Fov and d < bestDist then
                        bestDist = d
                        best = p
                    end
                end
            end
        end
    end
    return best
end

local function getGunTool()
    local char = LP.Character
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and (t:GetAttribute("IsGun") == true or t.Name:find("Gun")) then
                return t
            end
        end
    end
    return nil
end

-- ===== เล็งเป้าอัตโนมัติ (ดัก RemoteEvent "Shoot" ใน Tool) =====
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and Hub.Flags.Aim and (method == "FireServer" or method == "InvokeServer") then
        if typeof(self) == "Instance" and self.Name == "Shoot" then
            local parent = self.Parent
            if parent and parent:IsA("Tool") then
                local args = table.pack(...)
                local target = getTarget()
                if target then
                    local hrp = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local pos = hrp.Position
                        if Hub.Flags.Wallbang then
                            args[1] = CFrame.new(pos + Vector3.new(0, 2.5, 0))
                        end
                        args[2] = CFrame.new(pos)
                        return oldNamecall(self, table.unpack(args, 1, args.n))
                    end
                end
            end
        end
    end
    return oldNamecall(self, ...)
end)

-- ===== วาดวงกลมตามเมาส์/กลางจอ =====
Hub.Conns[#Hub.Conns + 1] = RunService.RenderStepped:Connect(function()
    if not Hub.Running then return end
    local aim, isVp = getAimPoint()
    local inset = GuiService:GetGuiInset()
    local drawPos = isVp and (aim + inset) or aim
    circle.Position = UDim2.fromOffset(drawPos.X, drawPos.Y)
    circle.Size = UDim2.fromOffset(Hub.Flags.Fov * 2, Hub.Flags.Fov * 2)
    circle.Visible = Hub.Flags.ShowCircle and Hub.Flags.Aim
    if Hub.Flags.Aim and getTarget() then
        cStroke.Color = Color3.fromRGB(255, 60, 60)
    else
        cStroke.Color = Color3.fromRGB(0, 255, 170)
    end
end)

-- ===== ยิงอัตโนมัติ =====
task.spawn(function()
    while Hub.Running do
        task.wait(0.1)
        if Hub.Flags.AutoFire and Hub.Flags.Aim then
            local tool = getGunTool()
            if tool then
                local shoot = tool:FindFirstChild("Shoot")
                local target = getTarget()
                if shoot and target then
                    local hrp = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    local myChar = LP.Character
                    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if hrp and myHrp then
                        local att = myHrp:FindFirstChild("GunRaycastAttachment")
                        local origin = att and att.WorldCFrame or myHrp.CFrame
                        local pos = hrp.Position
                        local o = Hub.Flags.Wallbang and CFrame.new(pos + Vector3.new(0, 2.5, 0)) or origin
                        pcall(function() shoot:FireServer(o, CFrame.new(pos)) end)
                    end
                end
            end
        end
    end
end)

-- ===== กันเด้งออกเซิร์ฟ (AFK) =====
Hub.Conns[#Hub.Conns + 1] = LP.Idled:Connect(function()
    local vu = game:GetService("VirtualUser")
    vu:CaptureController()
    vu:ClickButton2(Vector2.new())
end)

-- ===== เมนู =====
UI:SetTitle("2K | ฆาตกรรมลึกลับ 2")
local Main = UI:Tab("เล็งเป้า")
local S = Main:Section("เล็งเป้าอัตโนมัติ")
S:Toggle({ Name = "เปิดเล็งเป้า", Desc = "กระสุนวาปเข้าตัวฆาตกร", Default = true, Callback = function(v) Hub.Flags.Aim = v end })
S:Toggle({ Name = "แสดงวงกลม FOV", Default = true, Callback = function(v) Hub.Flags.ShowCircle = v end })
S:Slider({ Name = "ขนาดวงกลม", Min = 50, Max = 800, Step = 10, Default = 300, Callback = function(v) Hub.Flags.Fov = v end })
S:Dropdown({ Name = "โหมดเป้า", Options = { "ฆาตกร", "ใกล้สุด" }, Default = "ฆาตกร", Callback = function(v) Hub.Flags.Mode = v end })
S:Toggle({ Name = "ทะลุกำแพง", Desc = "ยิงทะลุกำแพงโดนตัว", Default = true, Callback = function(v) Hub.Flags.Wallbang = v end })
S:Toggle({ Name = "ยิงอัตโนมัติ", Desc = "ยิงอัตโนมัติเมื่อเจอเป้า", Default = false, Callback = function(v) Hub.Flags.AutoFire = v end })
S:Keybind({ Name = "เปิด/ปิดเล็งเป้า", Default = Enum.KeyCode.E, Callback = function(key) Hub.Flags.Aim = not Hub.Flags.Aim end })
S:Label("ฆาตกร = คนถือมีด, ใกล้สุด = คนใกล้สุดในวงกลม")

function Hub.Stop()
    Hub.Running = false
    pcall(function() hookmetamethod(game, "__namecall", oldNamecall) end)
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() gui:Destroy() end)
    pcall(function() UI:Destroy() end)
end

UI:AddSettingsTab()
UI:Toggle(true)