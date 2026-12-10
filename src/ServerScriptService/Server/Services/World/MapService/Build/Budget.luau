local Config = require("../Config")

local Budget = {}

local since = os.clock()
local steps = 0
local worst = 0

function Budget.Reset()
	since = os.clock()
	steps = 0
	worst = 0
end

function Budget.Spend()
	local used = os.clock() - since
	if used < Config.StepTime then return end

	worst = math.max(worst, used)
	steps += 1

	task.wait()
	since = os.clock()
end

function Budget.Report(): (number, number)
	return steps, worst
end

return Budget
