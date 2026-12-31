-- Small building blocks shared by the screens.

local Interface = {}

Interface.Gold = Color3.fromRGB(255, 205, 60)
Interface.Green = Color3.fromRGB(46, 174, 96)
Interface.Gray = Color3.fromRGB(120, 124, 135)
Interface.Dark = Color3.fromRGB(35, 35, 45)
Interface.White = Color3.new(1, 1, 1)

function Interface.Round(target: GuiObject, pixels: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, pixels)
	corner.Parent = target
end

function Interface.Text(class: string, name: string, text: string, color: Color3, parent: Instance): any
	local new: any = Instance.new(class)
	new.Name = name
	new.Text = text
	new.TextColor3 = color
	new.Font = Enum.Font.FredokaOne
	new.TextScaled = true
	new.BorderSizePixel = 0
	new.BackgroundTransparency = if class == "TextLabel" then 1 else 0
	new.Parent = parent
	return new
end

function Interface.Pad(target: GuiObject, x: number, y: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, x), UDim.new(0, x)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
	padding.Parent = target
end

-- 12345 becomes 12,345.
function Interface.Commas(number: number): string
	local text = tostring(math.floor(number))
	return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

return Interface
