local _, ns = ...
local Core, Config = unpack(ns)
local bars = setmetatable({}, {__mode = "k"})

function Core:SmoothBar(bar)
	bars[bar] = true
	bar.smoothing = Config.DB.General.SmoothBars and Enum.StatusBarInterpolation.ExponentialEaseOut or Enum.StatusBarInterpolation.Immediate
end

function Core:UpdateBarSmoothing()
	for bar in pairs(bars) do
		Core:SmoothBar(bar)
	end
end
