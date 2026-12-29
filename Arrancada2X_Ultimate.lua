--[[
ARRANCADA 2X ULTIMATE - Local Dashboard v1.0
Compatibilidade: APIs padrao do cliente Roblox (Luau).
Nao usa RemoteEvents/RemoteFunctions, APIs de exploit, bypass ou alteracao de recompensas.
A automacao incluida e um lembrete local periodico; nao inicia corridas nem coleta dinheiro.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then
    warn("[A2X] LocalPlayer indisponivel.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local GUI_NAME = "Arrancada2XUltimate"

-- Evita duas copias da interface na mesma sessao.
local oldGui = playerGui:FindFirstChild(GUI_NAME)
if oldGui then
    oldGui:Destroy()
end

local COLORS = {
    background = Color3.fromRGB(15, 15, 18),
    panel = Color3.fromRGB(23, 23, 28),
    panel2 = Color3.fromRGB(31, 31, 37),
    red = Color3.fromRGB(220, 45, 55),
    redDark = Color3.fromRGB(135, 25, 34),
    text = Color3.fromRGB(240, 240, 244),
    muted = Color3.fromRGB(155, 155, 165),
    green = Color3.fromRGB(70, 205, 125),
    border = Color3.fromRGB(55, 55, 65)
}

local state = {
    notifications = true,
    minimized = false,
    reminderEnabled = false,
    reminderPaused = false,
    reminderInterval = 30,
    reminderToken = 0,
    raceRunning = false,
    raceStart = 0,
    raceElapsed = 0,
    connections = {},
    destroyed = false
}

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, parent)
end

local function stroke(parent, color, thickness)
    make("UIStroke", {
        Color = color or COLORS.border,
        Thickness = thickness or 1,
        Transparency = 0.15
    }, parent)
end

local function tween(object, duration, properties)
    local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local animation = TweenService:Create(object, info, properties)
    animation:Play()
    return animation
end

local screen = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local root = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(690, 440),
    BackgroundColor3 = COLORS.background,
    BorderSizePixel = 0
}, screen)
corner(root, 12)
stroke(root, COLORS.red, 1.5)

local sizeConstraint = make("UISizeConstraint", {
    MinSize = Vector2.new(320, 260),
    MaxSize = Vector2.new(900, 650)
}, root)

local top = make("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0
}, root)
corner(top, 12)

local title = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 0),
    Size = UDim2.new(1, -120, 1, 0),
    Font = Enum.Font.GothamBold,
    Text = "ARRANCADA 2X  |  ULTIMATE",
    TextColor3 = COLORS.text,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left
}, top)

local function topButton(text, x)
    local button = make("TextButton", {
        Position = UDim2.new(1, x, 0, 9),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = COLORS.panel2,
        Text = text,
        TextColor3 = COLORS.text,
        TextSize = 16,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, top)
    corner(button, 7)
    return button
end

local minimizeButton = topButton("—", -76)
local closeButton = topButton("×", -40)
closeButton.BackgroundColor3 = COLORS.redDark

local sidebar = make("Frame", {
    Position = UDim2.fromOffset(10, 58),
    Size = UDim2.new(0, 145, 1, -68),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0
}, root)
corner(sidebar, 9)

local content = make("Frame", {
    Position = UDim2.new(0, 165, 0, 58),
    Size = UDim2.new(1, -175, 1, -68),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, root)
corner(content, 9)

local pageTitle = make("TextLabel", {
    Position = UDim2.fromOffset(16, 10),
    Size = UDim2.new(1, -32, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "Dashboard",
    TextColor3 = COLORS.text,
    TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left
}, content)

local pageBody = make("Frame", {
    Position = UDim2.fromOffset(12, 46),
    Size = UDim2.new(1, -24, 1, -58),
    BackgroundTransparency = 1
}, content)

local pages = {}
local activePage = nil

local function newPage(name)
    local page = make("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = COLORS.red,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false
    }, pageBody)
    make("UIListLayout", {
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, page)
    make("UIPadding", {
        PaddingRight = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 8)
    }, page)
    pages[name] = page
    return page
end

local function showPage(name)
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end
    activePage = name
    pageTitle.Text = name
end

local function card(parent, height)
    local frame = make("Frame", {
        Size = UDim2.new(1, -3, 0, height or 74),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0
    }, parent)
    corner(frame, 8)
    return frame
end

local function label(parent, text, position, size, textSize, color)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Position = position,
        Size = size,
        Font = Enum.Font.Gotham,
        Text = text,
        TextColor3 = color or COLORS.text,
        TextSize = textSize or 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function button(parent, text, position, size, callback)
    local b = make("TextButton", {
        Position = position,
        Size = size,
        BackgroundColor3 = COLORS.redDark,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = COLORS.text,
        TextSize = 12
    }, parent)
    corner(b, 7)
    b.MouseEnter:Connect(function()
        tween(b, 0.12, {BackgroundColor3 = COLORS.red})
    end)
    b.MouseLeave:Connect(function()
        tween(b, 0.12, {BackgroundColor3 = COLORS.redDark})
    end)
    b.Activated:Connect(callback)
    return b
end

local notificationHolder = make("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -16, 0, 16),
    Size = UDim2.fromOffset(270, 160),
    BackgroundTransparency = 1
}, screen)
make("UIListLayout", {
    Padding = UDim.new(0, 7),
    VerticalAlignment = Enum.VerticalAlignment.Top,
    SortOrder = Enum.SortOrder.LayoutOrder
}, notificationHolder)

local function notify(message)
    if not state.notifications or state.destroyed then return end
    local item = make("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = COLORS.panel,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0
    }, notificationHolder)
    corner(item, 8)
    stroke(item, COLORS.red, 1)
    local txt = label(item, tostring(message), UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0), 12)
    txt.TextWrapped = true
    item.BackgroundTransparency = 1
    txt.TextTransparency = 1
    tween(item, 0.18, {BackgroundTransparency = 0.05})
    tween(txt, 0.18, {TextTransparency = 0})
    task.delay(3, function()
        if item and item.Parent then
            tween(item, 0.2, {BackgroundTransparency = 1})
            tween(txt, 0.2, {TextTransparency = 1})
            task.wait(0.22)
            item:Destroy()
        end
    end)
end

-- Dashboard
local dashboard = newPage("Dashboard")
local welcome = card(dashboard, 82)
label(welcome, "Bem-vindo ao Ultimate Hub", UDim2.fromOffset(13, 9), UDim2.new(1, -26, 0, 23), 15)
label(welcome, "Painel local de informacoes e acompanhamento.", UDim2.fromOffset(13, 37), UDim2.new(1, -26, 0, 20), 11, COLORS.muted)

local stats = card(dashboard, 92)
local fpsLabel = label(stats, "FPS: calculando...", UDim2.fromOffset(13, 9), UDim2.new(0.5, -15, 0, 25), 14, COLORS.green)
local vehicleLabel = label(stats, "Veiculo: nenhum", UDim2.new(0.5, 0, 0, 9), UDim2.new(0.5, -10, 0, 25), 12)
local speedLabel = label(stats, "Velocidade: 0", UDim2.fromOffset(13, 43), UDim2.new(0.5, -15, 0, 25), 13)
local stateLabel = label(stats, "Estado: a pe", UDim2.new(0.5, 0, 0, 43), UDim2.new(0.5, -10, 0, 25), 12, COLORS.muted)

local note = card(dashboard, 65)
label(note, "Aviso", UDim2.fromOffset(13, 7), UDim2.new(1, -26, 0, 20), 13, COLORS.red)
local noteText = label(note, "Este painel apenas le dados locais. Nao altera dinheiro, corridas ou dados do servidor.", UDim2.fromOffset(13, 28), UDim2.new(1, -26, 0, 27), 11, COLORS.muted)
noteText.TextWrapped = true

-- Automation: safe local reminder, not gameplay automation.
local automation = newPage("Automacao")
local autoCard = card(automation, 126)
label(autoCard, "Lembrete periodico", UDim2.fromOffset(13, 8), UDim2.new(1, -26, 0, 22), 14)
label(autoCard, "Envia um aviso local no intervalo escolhido.", UDim2.fromOffset(13, 34), UDim2.new(1, -26, 0, 18), 11, COLORS.muted)
local autoStatus = label(autoCard, "Status: desligado", UDim2.fromOffset(13, 62), UDim2.new(0.55, -10, 0, 22), 12, COLORS.muted)
local autoToggle
autoToggle = button(autoCard, "INICIAR", UDim2.new(1, -112, 0, 59), UDim2.fromOffset(96, 32), function()
    if state.reminderEnabled then
        state.reminderEnabled = false
        state.reminderPaused = false
        state.reminderToken += 1
        autoStatus.Text = "Status: desligado"
        autoToggle.Text = "INICIAR"
        notify("Lembrete interrompido.")
    else
        state.reminderEnabled = true
        state.reminderPaused = false
        state.reminderToken += 1
        local myToken = state.reminderToken
        autoStatus.Text = "Status: ativo"
        autoToggle.Text = "PARAR"
        notify("Lembrete iniciado.")
        task.spawn(function()
            while state.reminderEnabled and state.reminderToken == myToken and not state.destroyed do
                task.wait(state.reminderInterval)
                if state.reminderEnabled and not state.reminderPaused and state.reminderToken == myToken then
                    notify("Lembrete: verifique a proxima acao no jogo.")
                end
            end
        end)
    end
end)

local intervalCard = card(automation, 88)
label(intervalCard, "Intervalo (segundos)", UDim2.fromOffset(13, 8), UDim2.new(1, -26, 0, 20), 13)
local intervalValue = label(intervalCard, tostring(state.reminderInterval) .. " s", UDim2.fromOffset(13, 39), UDim2.fromOffset(70, 24), 13, COLORS.green)
button(intervalCard, "−", UDim2.new(1, -100, 0, 34), UDim2.fromOffset(34, 32), function()
    state.reminderInterval = math.max(5, state.reminderInterval - 5)
    intervalValue.Text = tostring(state.reminderInterval) .. " s"
end)
button(intervalCard, "+", UDim2.new(1, -55, 0, 34), UDim2.fromOffset(34, 32), function()
    state.reminderInterval = math.min(300, state.reminderInterval + 5)
    intervalValue.Text = tostring(state.reminderInterval) .. " s"
end)

local pauseCard = card(automation, 65)
label(pauseCard, "Pausar ou retomar lembrete", UDim2.fromOffset(13, 0), UDim2.new(0.55, -10, 1, 0), 12)
local pauseButton
pauseButton = button(pauseCard, "PAUSAR", UDim2.new(1, -112, 0, 16), UDim2.fromOffset(96, 32), function()
    if not state.reminderEnabled then
        notify("Inicie o lembrete primeiro.")
        return
    end
    state.reminderPaused = not state.reminderPaused
    pauseButton.Text = state.reminderPaused and "RETOMAR" or "PAUSAR"
    autoStatus.Text = state.reminderPaused and "Status: pausado" or "Status: ativo"
    notify(state.reminderPaused and "Lembrete pausado." or "Lembrete retomado.")
end)

-- Vehicle telemetry
local vehicles = newPage("Veiculos")
local vehicleCard = card(vehicles, 116)
local vName = label(vehicleCard, "Veiculo: procurando...", UDim2.fromOffset(13, 10), UDim2.new(1, -26, 0, 22), 13)
local vSpeed = label(vehicleCard, "Velocidade: 0 studs/s", UDim2.fromOffset(13, 40), UDim2.new(1, -26, 0, 22), 13)
local vState = label(vehicleCard, "Estado: sem assento ocupado", UDim2.fromOffset(13, 70), UDim2.new(1, -26, 0, 22), 11, COLORS.muted)
local vInfo = card(vehicles, 66)
local vInfoText = label(vInfo, "A leitura depende de o personagem estar sentado em um VehicleSeat acessivel.", UDim2.fromOffset(13, 8), UDim2.new(1, -26, 1, -16), 11, COLORS.muted)
vInfoText.TextWrapped = true

-- Racing stopwatch
local racing = newPage("Corridas")
local raceCard = card(racing, 116)
local timerLabel = label(raceCard, "00:00.0", UDim2.fromOffset(13, 8), UDim2.new(1, -26, 0, 36), 25, COLORS.green)
local raceStatus = label(raceCard, "Cronometro local parado", UDim2.fromOffset(13, 48), UDim2.new(1, -26, 0, 20), 11, COLORS.muted)
local startRaceButton
startRaceButton = button(raceCard, "INICIAR", UDim2.fromOffset(13, 78), UDim2.fromOffset(100, 30), function()
    if state.raceRunning then
        state.raceElapsed += os.clock() - state.raceStart
        state.raceRunning = false
        startRaceButton.Text = "CONTINUAR"
        raceStatus.Text = "Cronometro pausado"
    else
        state.raceStart = os.clock()
        state.raceRunning = true
        startRaceButton.Text = "PAUSAR"
        raceStatus.Text = "Cronometro em andamento"
    end
end)
button(raceCard, "ZERAR", UDim2.fromOffset(124, 78), UDim2.fromOffset(100, 30), function()
    state.raceRunning = false
    state.raceElapsed = 0
    timerLabel.Text = "00:00.0"
    raceStatus.Text = "Cronometro local zerado"
    startRaceButton.Text = "INICIAR"
end)
local raceInfo = card(racing, 62)
local raceInfoText = label(raceInfo, "O cronometro e manual e local; nao representa resultado oficial nem detecta o fim da corrida.", UDim2.fromOffset(13, 8), UDim2.new(1, -26, 1, -16), 11, COLORS.muted)
raceInfoText.TextWrapped = true

-- Settings
local settings = newPage("Configuracoes")
local notifCard = card(settings, 70)
label(notifCard, "Notificacoes", UDim2.fromOffset(13, 0), UDim2.new(0.55, -10, 1, 0), 13)
local notifButton
notifButton = button(notifCard, "ATIVADAS", UDim2.new(1, -112, 0, 18), UDim2.fromOffset(96, 32), function()
    state.notifications = not state.notifications
    notifButton.Text = state.notifications and "ATIVADAS" or "DESATIVADAS"
    if state.notifications then notify("Notificacoes ativadas.") end
end)
local sizeCard = card(settings, 78)
label(sizeCard, "Tamanho da interface", UDim2.fromOffset(13, 7), UDim2.new(1, -26, 0, 20), 13)
button(sizeCard, "−", UDim2.new(1, -100, 0, 36), UDim2.fromOffset(34, 30), function()
    local current = root.Size.X.Offset
    root.Size = UDim2.fromOffset(math.max(520, current - 40), math.max(350, root.Size.Y.Offset - 25))
end)
button(sizeCard, "+", UDim2.new(1, -55, 0, 36), UDim2.fromOffset(34, 30), function()
    local current = root.Size.X.Offset
    root.Size = UDim2.fromOffset(math.min(850, current + 40), math.min(600, root.Size.Y.Offset + 25))
end)
local resetCard = card(settings, 65)
label(resetCard, "Restaurar tamanho padrao", UDim2.fromOffset(13, 0), UDim2.new(0.62, -10, 1, 0), 12)
button(resetCard, "RESTAURAR", UDim2.new(1, -112, 0, 16), UDim2.fromOffset(96, 32), function()
    root.Size = UDim2.fromOffset(690, 440)
    notify("Tamanho padrao restaurado.")
end)

-- Sidebar navigation
local navLayout = make("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder
}, sidebar)
make("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8)
}, sidebar)

local navNames = {"Dashboard", "Automacao", "Veiculos", "Corridas", "Configuracoes"}
for _, name in ipairs(navNames) do
    local nav = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = COLORS.panel2,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamSemibold,
        Text = name,
        TextColor3 = COLORS.text,
        TextSize = 11
    }, sidebar)
    corner(nav, 7)
    nav.Activated:Connect(function()
        showPage(name)
        for _, child in ipairs(sidebar:GetChildren()) do
            if child:IsA("TextButton") then
                tween(child, 0.12, {
                    BackgroundColor3 = child == nav and COLORS.redDark or COLORS.panel2
                })
            end
        end
    end)
end

showPage("Dashboard")
for _, child in ipairs(sidebar:GetChildren()) do
    if child:IsA("TextButton") and child.Text == "Dashboard" then
        child.BackgroundColor3 = COLORS.redDark
    end
end

-- Drag window using the top bar.
local dragging = false
local dragStart, startPosition
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = root.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        root.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

minimizeButton.Activated:Connect(function()
    state.minimized = not state.minimized
    sidebar.Visible = not state.minimized
    content.Visible = not state.minimized
    root.Size = state.minimized and UDim2.fromOffset(260, 48) or UDim2.fromOffset(690, 440)
    minimizeButton.Text = state.minimized and "+" or "—"
end)

local function cleanup()
    if state.destroyed then return end
    state.destroyed = true
    state.reminderEnabled = false
    state.reminderToken += 1
    for _, connection in ipairs(state.connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(state.connections)
    screen:Destroy()
end

closeButton.Activated:Connect(cleanup)

-- Low-cost telemetry update.
local frameCount = 0
local fpsElapsed = 0
local updateAccumulator = 0

table.insert(state.connections, RunService.RenderStepped:Connect(function(dt)
    if state.destroyed then return end
    frameCount += 1
    fpsElapsed += dt
    updateAccumulator += dt

    if fpsElapsed >= 1 then
        fpsLabel.Text = "FPS: " .. tostring(math.floor(frameCount / fpsElapsed + 0.5))
        frameCount = 0
        fpsElapsed = 0
    end

    if updateAccumulator >= 0.2 then
        updateAccumulator = 0

        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local seat = humanoid and humanoid.SeatPart

        if seat and seat:IsA("VehicleSeat") then
            local speed = seat.AssemblyLinearVelocity.Magnitude
            local vehicleModel = seat:FindFirstAncestorOfClass("Model")
            local vehicleName = vehicleModel and vehicleModel.Name or seat.Name
            local speedText = string.format("%.1f studs/s", speed)

            vehicleLabel.Text = "Veiculo: " .. vehicleName
            speedLabel.Text = "Velocidade: " .. speedText
            stateLabel.Text = "Estado: dirigindo"
            vName.Text = "Veiculo: " .. vehicleName
            vSpeed.Text = "Velocidade: " .. speedText
            vState.Text = "Estado: sentado no VehicleSeat"
        else
            vehicleLabel.Text = "Veiculo: nenhum"
            speedLabel.Text = "Velocidade: 0"
            stateLabel.Text = "Estado: a pe"
            vName.Text = "Veiculo: nenhum detectado"
            vSpeed.Text = "Velocidade: indisponivel"
            vState.Text = "Estado: sem assento ocupado"
        end
    end

    local elapsed = state.raceElapsed
    if state.raceRunning then
        elapsed += os.clock() - state.raceStart
    end
    local minutes = math.floor(elapsed / 60)
    local seconds = elapsed % 60
    timerLabel.Text = string.format("%02d:%04.1f", minutes, seconds)
end))

notify("Ultimate Hub carregado. Painel local pronto.")
print("[A2X] ARRANCADA 2X ULTIMATE carregado.")
