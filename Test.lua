local success, err = pcall(function()
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local Workspace = game:GetService("Workspace")
    local UserInputService = game:GetService("UserInputService")
    
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    
    -- Очистка старой версии перед перезапуском
    if PlayerGui:FindFirstChild("SpectateModGui") then
        PlayerGui["SpectateModGui"]:Destroy()
    end

    -- ==========================================
    -- СОЗДАНИЕ ИНТЕРФЕЙСА (UI)
    -- ==========================================
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "SpectateModGui"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.Parent = PlayerGui

    -- 1. Квадратная кнопка активации слева на экране
    local CamButton = Instance.new("TextButton")
    CamButton.Name = "CamButton"
    CamButton.Size = UDim2.new(0, 50, 0, 50)
    CamButton.Position = UDim2.new(0.02, 0, 0.4, 0) -- Слева по центру
    CamButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255) -- Белый фон
    CamButton.Text = "📷" -- Эмодзи камеры вместо текста
    CamButton.TextSize = 25
    CamButton.Parent = ScreenGui

    local CamCorner = Instance.new("UICorner")
    CamCorner.CornerRadius = UDim.new(0, 10)
    CamCorner.Parent = CamButton

    -- 2. Центральный прямоугольник (панель переключения)
    local MainPanel = Instance.new("Frame")
    MainPanel.Name = "MainPanel"
    MainPanel.Size = UDim2.new(0, 280, 0, 60)
    MainPanel.Position = UDim2.new(0.5, -140, 0.15, 0) -- В верхней-центральной части
    MainPanel.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    MainPanel.Visible = false -- Изначально скрыт
    MainPanel.Active = true
    MainPanel.Parent = ScreenGui

    local PanelCorner = Instance.new("UICorner")
    PanelCorner.CornerRadius = UDim.new(0, 12)
    PanelCorner.Parent = MainPanel

    -- Стрелочка Влево (<)
    local LeftBtn = Instance.new("TextButton")
    LeftBtn.Size = UDim2.new(0, 40, 0, 40)
    LeftBtn.Position = UDim2.new(0, 10, 0, 10)
    LeftBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    LeftBtn.Text = "<"
    LeftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    LeftBtn.Font = Enum.Font.GothamBold
    LeftBtn.TextSize = 18
    LeftBtn.Parent = MainPanel

    local LeftCorner = Instance.new("UICorner")
    LeftCorner.CornerRadius = UDim.new(0, 8)
    LeftCorner.Parent = LeftBtn

    -- Стрелочка Вправо (>)
    local RightBtn = Instance.new("TextButton")
    RightBtn.Size = UDim2.new(0, 40, 0, 40)
    RightBtn.Position = UDim2.new(1, -50, 0, 10)
    RightBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    RightBtn.Text = ">"
    RightBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    RightBtn.Font = Enum.Font.GothamBold
    RightBtn.TextSize = 18
    RightBtn.Parent = MainPanel

    local RightCorner = Instance.new("UICorner")
    RightCorner.CornerRadius = UDim.new(0, 8)
    RightCorner.Parent = RightBtn

    -- Текст с Ником посередине прямоугольника
    local NicknameLabel = Instance.new("TextLabel")
    NicknameLabel.Size = UDim2.new(1, -110, 1, 0)
    NicknameLabel.Position = UDim2.new(0, 55, 0, 0)
    NicknameLabel.BackgroundTransparency = 1
    NicknameLabel.Text = "Ваш ник (Вы)"
    NicknameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    NicknameLabel.Font = Enum.Font.GothamBold
    NicknameLabel.TextSize = 14
    NicknameLabel.TextWrapped = true
    NicknameLabel.Parent = MainPanel

    -- ==========================================
    -- ФУНКЦИЯ ПЕРЕТАСКИВАНИЯ (DRAG) ДЛЯ ТЕЛЕФОНА
    -- ==========================================
    local function MakeDraggable(guiObject)
        local dragging, dragInput, dragStart, startPos
        guiObject.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = guiObject.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging = false end
                end)
            end
        end)
        guiObject.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                local delta = input.Position - dragStart
                guiObject.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
    end

    MakeDraggable(CamButton)
    MakeDraggable(MainPanel)

    -- ==========================================
    -- ЛОГИКА НАБЛЮДЕНИЯ (SPECTATE)
    -- ==========================================
    local CurrentTargetIndex = 1
    local ServerPlayers = {}
    local IsSpectating = false
    local Camera = Workspace.CurrentCamera

    -- Функция обновления списка игроков
    local function UpdatePlayerList()
        ServerPlayers = {}
        -- Сначала добавляем себя, чтобы можно было вернуться к своему персонажу
        table.insert(ServerPlayers, LocalPlayer)
        
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                table.insert(ServerPlayers, player)
            end
        end
    end

    -- Функция переключения камеры на игрока по индексу
    local function SpectateCurrentTarget()
        local targetPlayer = ServerPlayers[CurrentTargetIndex]
        
        if targetPlayer then
            if targetPlayer == LocalPlayer then
                NicknameLabel.Text = targetPlayer.DisplayName .. " (Вы)"
            else
                NicknameLabel.Text = targetPlayer.DisplayName .. " (@" .. targetPlayer.Name .. ")"
            end
            
            -- Переключаем камеру на Humanoid выбранного игрока
            local character = targetPlayer.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    Camera.CameraSubject = humanoid
                    return
                end
            end
            NicknameLabel.Text = targetPlayer.DisplayName .. " (Не прогружен)"
        end
    end

    -- Открытие/Закрытие панели по нажатию на Камеру
    CamButton.MouseButton1Click:Connect(function()
        IsSpectating = not IsSpectating
        MainPanel.Visible = IsSpectating
        
        if IsSpectating then
            UpdatePlayerList()
            CurrentTargetIndex = 1
            SpectateCurrentTarget()
        else
            -- Возвращаем камеру на себя при закрытии панели
            CurrentTargetIndex = 1
            SpectateCurrentTarget()
        end
    end)

    -- Кнопка Влево
    LeftBtn.MouseButton1Click:Connect(function()
        UpdatePlayerList()
        CurrentTargetIndex = CurrentTargetIndex - 1
        if CurrentTargetIndex < 1 then
            CurrentTargetIndex = #ServerPlayers -- Идем в конец списка
        end
        SpectateCurrentTarget()
    end)

    -- Кнопка Вправо
    RightBtn.MouseButton1Click:Connect(function()
        UpdatePlayerList()
        CurrentTargetIndex = CurrentTargetIndex + 1
        if CurrentTargetIndex > #ServerPlayers then
            CurrentTargetIndex = 1 -- Возвращаемся в начало списка
        end
        SpectateCurrentTarget()
    end)

    -- Коррекция камеры при респавне, чтобы ничего не ломалось
    LocalPlayer.CharacterAdded:Connect(function(char)
        task.wait(1)
        if not IsSpectating then
            local hum = char:WaitForChild("Humanoid", 5)
            if hum then Camera.CameraSubject = hum end
        end
    end)

    print("[CAMERA BOT] Пробная версия успешно запущена!")
end)

if not success then
    print("Ошибка запуска Спектатора: " .. tostring(err))
end
