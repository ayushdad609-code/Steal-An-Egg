local Enum = {
	EasingStyle={Quad="Quad",Linear="Linear"},EasingDirection={Out="Out"},
	SurfaceType={Smooth="Smooth"},ModelStreamingMode={Atomic="Atomic"},PartType={Ball="Ball"},
	Material={Neon="Neon"},Font={GothamBold="GothamBold"},
}
local frame = {}
local function cf(position) return setmetatable({Position=position},frame) end
frame.__mul = function(a) return a end
frame.__add = function(a,b) return cf(a.Position+b) end
local CFrame = {new=cf,Angles=function() return cf(v(0,0,0)) end}
local TweenInfo = {new=function(duration) return duration end}
local UDim2 = {fromOffset=function() return {} end,fromScale=function() return {} end}
Color3.new = Color3.fromRGB
local now = 100
local workspace = {CurrentCamera={CFrame=cf(v(0,5,0))},GetServerTimeNow=function() return now end}
local objects, tweens = {}, {}
local Instance = {new=function(class)
	local object = {ClassName=class,Tags={},Changed=signal(),Destroying=signal(),attributes={}}
	function object:Destroy()
		self.Parent=nil
		self.destroyed=true
	end
	function object:SetAttribute(name,value) self.attributes[name]=value end
	function object:GetAttribute(name) return self.attributes[name] end
	function object:AddTag(tag) self.Tags[tag]=true end
	function object:IsA(name) return name==class end
	function object:GetPivot() return self.pivot or cf(self.PrimaryPart.Position) end
	function object:PivotTo(pivot) self.pivot=pivot end
	table.insert(objects,object)
	return object
end}
local added = signal()
local guiService = {ReducedMotionEnabled=false}
local storage = {}
local game = {GetService=function(_,name)
	if name=="ReplicatedStorage" then return storage end
	if name=="CollectionService" then
		return {GetTagged=function() return {} end,GetInstanceAddedSignal=function(_,tag)
			assert(tag=="MeadowChickHatch")
			return added
		end}
	elseif name=="GuiService" then
		return guiService
	end
	assert(name=="TweenService")
	return {Create=function(_,target,duration,goal)
		local tween={Completed=signal(),target=target,duration=duration,goal=goal}
		function tween:Play() self.started=true end
		function tween:Destroy() self.destroyed=true end
		table.insert(tweens,tween)
		return tween
	end}
end}

-- EGG CATALOG INSERTED HERE
storage.GameShared={EggCatalog=EggCatalog}
local function require(value) return value end
-- WORLD SOURCE INSERTED HERE
-- EFFECT SOURCE INSERTED HERE

local nest=item(v(0,1,0))
nest.Size=v(4,0.5,4)
local chick=World.chick(nest,"Meadow Chick",now)
assert(chick.PrimaryPart.Name=="Body" and chick.Parent==nest and chick.ModelStreamingMode=="Atomic")
assert(chick:GetAttribute("HatchedAt")==now and chick.Tags.MeadowChickHatch)
assert(#objects==14)
for i=2,#objects do
	local piece=objects[i]
	assert(piece.Parent==chick and piece.Anchored and not piece.CanCollide and not piece.CanTouch and not piece.CanQuery)
end
local savedChick=World.chick(nest,"Meadow Chick")
assert(savedChick.PrimaryPart and not savedChick.Tags.MeadowChickHatch)
print("PASS anchored chick model builds and only fresh hatches carry an effect cue")

local hud={Destroying=signal()}
HatchEffects.bind(hud)
added:fire(savedChick)
added:fire(chick)
added:fire(chick)
assert(#tweens==8)
for i=1,#tweens do assert(tweens[i].started) end
local bounce=tweens[8]
local rest=chick:GetPivot().Position
bounce.target.Changed:fire(0.5)
assert(chick:GetPivot().Position.Y>rest.Y)
for _, tween in tweens do
	tween.Completed:fire()
	assert(tween.destroyed and tween.target.destroyed)
end
assert(chick:GetPivot().Position.Y==rest.Y)
print("PASS one shell burst, bounded hop, and cleanup restores the resting pose")

now+=3
added:fire(World.chick(nest,"Meadow Chick",100))
local farNest=item(v(100,1,0))
farNest.Size=nest.Size
added:fire(World.chick(farNest,"Meadow Chick",now))
guiService.ReducedMotionEnabled=true
added:fire(World.chick(nest,"Meadow Chick",now))
guiService.ReducedMotionEnabled=false
assert(#tweens==8)
hud.Destroying:fire()
added:fire(World.chick(nest,"Meadow Chick",now))
assert(#tweens==8)
print("PASS stale, distant, reduced-motion, and detached listeners skip hatch animation")

local variant=World.egg(nest,nest.Position,EggCatalog.get("Speckled"))
local spottedChick=World.chick(nest,"Speckled Chick")
assert(variant.Name=="Speckled Egg" and variant:GetAttribute("EggName")=="Speckled Egg")
assert(variant.Size.X>2.5 and spottedChick.Name=="Speckled Chick")
local spots=0
for _, piece in objects do
	if piece.Parent==spottedChick and string.find(piece.Name,"speckle") then spots+=1 end
end
assert(spots==4)
print("PASS uncommon egg and chick have distinct geometry and labels")

local map=World.create()
local floors, lines = {}, {}
for _, obj in objects do
	if obj.Name=="Cavern Floor" or obj.Name=="Safe Plaza" or obj.Name=="Whispering Meadow" then floors[obj.Name]=obj end
	if obj.Name=="Safe Zone Line" or obj.Name=="Cavern Safe Zone Line" then lines[obj.Name]=obj end
end
assert(#map.biomes==2 and #map.bases==4)
local plaza=floors["Safe Plaza"]
local cavern=floors["Cavern Floor"]
local meadow=floors["Whispering Meadow"]
assert(cavern.Position.Z+cavern.Size.Z/2==plaza.Position.Z-plaza.Size.Z/2)
assert(meadow.Position.Z-meadow.Size.Z/2==plaza.Position.Z+plaza.Size.Z/2)
for _, biome in map.biomes do
	local line=lines[biome.exitLineName]
	assert(math.abs(line.Position.Z-biome.safeBoundaryZ)<=line.Size.Z/2)
	assert((biome.eggSpawn.Z-biome.safeBoundaryZ)*biome.outward>0)
	assert((biome.guardian.Position.Z-biome.eggSpawn.Z)*biome.outward>0)
end
assert(map.biomes[2].chaseSpeed>map.biomes[1].chaseSpeed)
print("PASS both biome floors meet the plaza and exits line up with each chase boundary")
