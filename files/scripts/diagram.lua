package.path = "./?.lua;"  .. package.path

local config = require("config")
local h5tk = require("h5tk").init(true, 2, false)
local inspect = require("inspect")

local function calcMaxLevel(seq, level)
	for k, elemName in pairs(seq) do

		local elem = config.SequenceElements[elemName]

		if elem.Type == "COND_ACTION" then
			print(inspect(elem.SequenceByResult.Sequence))

			for result, v in pairs(elem.SequenceByResult.Sequence) do
				level = level + 1
				level = calcMaxLevel(v, level)
			end
		end

	end

	return level
end

ELEM_WIDTH = 240

local function getSequencesDiv(seq, level, branch, width, result)

	local seqTag = {}
	print(inspect(seq))

	if result ~= nil and result ~= "" then
		table.insert(seqTag, h5tk.span{result})
	end

	for k, elemName in pairs(seq) do

		local elem = config.SequenceElements[elemName]

		if elem.Type == "COND_ACTION" then

			print(inspect(elem.SequenceByResult.Sequence))

			table.insert(seqTag, h5tk.div{class="arrow", "&darr;"})
			table.insert(seqTag, h5tk.div{class="elem cond s"..tostring(branch), h5tk.span{class="block cond", elemName.."<br>("..elem.Action..")"}})
			table.insert(seqTag, h5tk.div{class="arrow", "&darr;"})

			local subseqElems = {}
			local i = 1;
			for result, v in pairs(elem.SequenceByResult.Sequence) do
				local newWidth = width/2
				if width == ELEM_WIDTH then newWidth = width end
				table.insert(subseqElems, getSequencesDiv(v, level + 1, branch + i,  newWidth, result))
				i = i + 1
			end

			table.insert(seqTag, h5tk.div{class="elem", style = "width: "..width.."px; overflow: hidden;", subseqElems})
		else
--				<div class= "arrow" >&darr;</div>
			table.insert(seqTag, h5tk.div{class="arrow", "&darr;"})
			table.insert(seqTag, h5tk.div{class="elem s"..tostring(branch), h5tk.span{class="block", elemName.."<br>("..elem.Action..")"}})
		end

	end

	if level == 1 then
		print("width: "..width)
		return h5tk.div{class="subseq main", style = "width: "..width.."px", seqTag}
	end

	return  h5tk.div{class="subseq", style = "width: "..width.."px", seqTag}
end

local now = os.time()
local nowDatetime = os.date("%Y-%m-%d %H:%M:%S", now)
local nowDate = os.date("%Y-%m-%d", now)



local dir = ""

if arg[1] ~= nil and arg[1] ~= "" then
	dir = arg[1]
end

-- Opens a file in append mode
file = io.open(dir.."auto-seq-diagram-"..nowDate..".html", "w")

-- sets the default output file as test.lua
io.output(file)

local actionSequences = config.ActionSequences

table.sort(actionSequences, function (left, right) return left.Condition.priority < right.Condition.priority end )

local sequences = {}

for k,seq in pairs(actionSequences) do
	local maxLevel = calcMaxLevel(seq.Sequence, 0)
	if maxLevel == 0 then maxLevel = 1 end
	print("Max level: "..maxLevel)
	local seqTag = h5tk.div{class="seq",
			h5tk.div{
				class="elem condition",
				h5tk.span{"Conditions:"},
				h5tk.span{"Prioity:"..inspect(seq.Condition.priority)},
				h5tk.span{"Traffic Source:"..inspect(seq.Condition.source)},
				h5tk.span{"Traffic Class:"..inspect(seq.Condition.trafficClass)} },
			getSequencesDiv(seq.Sequence, 1, 1, ELEM_WIDTH * maxLevel)
	}
	table.insert(sequences, seqTag)
end

local content = h5tk.html{
			h5tk.head{
				h5tk.style{" .seq-content {display: block; overflow: auto} .seq {display: block; padding: 20 0; border-bottom: 1px solid black; margin: 0 auto; } .subseq {display: block; float: left; } .main { margin: 0 auto; float: none; } .elem { display: block; width: 200px; margin: 15 auto; } .elem span {display: block;  text-align: center; word-wrap: break-word;} .block { border:1px solid black; padding: 20px;} .cond {border-radius: 25px;} .arrow {display: block; text-align: center; width: 200px;  margin: 0 auto; } .condition {margin-bottom: 50px; width: 400px;} table { width: 100%; } .s1 {background: #ff3333;} .s2 {background: #99ccff;} .s3 {background: #33cc33;} .s4 {background: orange;} .s5 {background: grey;} h1 { width: 100%; text-align: center; padding: 30px; border-bottom: 1px solid black; }"}
			},
			h5tk.body{
				h5tk.h1{ "iCarrier Data Actions Sequences Diagram - "..nowDatetime},
				h5tk.div{ class="seq-content", sequences}
			}
}

io.write(h5tk.emit{content})
io.close(file)
