local UDim = {new=function() return {} end}
local UDim2 = {fromOffset=function() return {} end, fromScale=function() return {} end}
local Enum = {Font={GothamBold="GothamBold"}}
local ColorSequence = {new=function(value) return value end}
local NumberSequence = {new=function(value) return value end}
local workspace = {}
local objects = {}
local Instance = {new=function(class)
	local object = {ClassName=class}
	function object:Destroy()
		self.Parent=nil
		self.destroyed=true
	end
	table.insert(objects,object)
	return setmetatable(object,{__index=function(self,key)
		if key=="WorldPosition" then return self.Parent.Position+self.Position end
	end})
end}
-- OBJECTIVE SOURCE INSERTED HERE

local close, far, busy = item(v(14,0,0)), item(v(28,0,0)), item(v(2,0,0))
close:SetAttribute("NestFree",true)
far:SetAttribute("NestFree",true)
busy:SetAttribute("HatchAt",100)
local base = {GetChildren=function() return {far,busy,close} end}
local free, nextHatch, deadline = Guide.findNests(base,v(0,0,0))
assert(free==close and nextHatch==busy and deadline==100)
close:SetAttribute("NestFree",false)
assert(Guide.findNests(base,v(0,0,0))==far)
assert(Guide.findPart({FindFirstChild=function() return busy end},"Nest 1")==busy)
assert(Guide.findPart(nil,"Nest 1")==nil)
print("PASS objective guide selects nearest open nest and next hatch")

local hud = {Destroying=signal()}
local playerGui = {}
local show = Guide.create(hud,playerGui)
local marker, beam = objects[1], objects[4]
local root = item(v(0,3,0))
close.Name="Nest 1"
close.Size=v(4,1,4)
show(root,close,"Your open nest")
assert(beam.Enabled and marker.Enabled and marker.Adornee.Parent==close)
local start, finish = beam.Attachment0, beam.Attachment1
show(root,close,"Your open nest")
assert(beam.Attachment0==start and beam.Attachment1==finish)
root.Position=v(14,3,0)
show(root,close,"Your open nest")
assert(not beam.Enabled and not marker.Enabled)
show(root,close,"Hatching nest",true)
assert(not beam.Enabled and marker.Enabled)
show(root,nil,"")
assert(not beam.Enabled and not marker.Enabled)
print("PASS objective route stays out of close prompts and clears with no target")

local newRoot = item(v(99,3,0))
local safe = item(v(0,0,31))
safe.Name="Safe Zone Line"
safe.Size=v(104,0.15,2)
safe.CFrame={PointToObjectSpace=function(_,position) return position-safe.Position end}
show(newRoot,safe,"Safe zone",true)
assert(start.destroyed and finish.destroyed and beam.Attachment0.Parent==newRoot)
assert(beam.Attachment1.Position.X==50 and marker.Adornee.Parent==safe)
local oldEnd=beam.Attachment1
oldEnd:Destroy()
show(newRoot,safe,"Safe zone",true)
assert(beam.Attachment1~=oldEnd and beam.Attachment1.Parent==safe)
safe.Name="Cavern Safe Zone Line"
safe.Size=v(96,0.15,2)
show(newRoot,safe,"Safe zone",true)
assert(beam.Attachment1.Position.X==46)
hud.Destroying:fire()
assert(beam.destroyed and marker.destroyed and beam.Attachment1.destroyed)
print("PASS guide retargets through respawn, streamed targets, and HUD teardown")
