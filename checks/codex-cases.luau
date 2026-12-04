local UDim = {new=function(scale,offset) return {Scale=scale,Offset=offset} end}
local UDim2 = {new=function(xs,xo,ys,yo) return {X=UDim.new(xs,xo),Y=UDim.new(ys,yo)} end}
UDim2.fromOffset=function(x,y) return UDim2.new(0,x,0,y) end
UDim2.fromScale=function(x,y) return UDim2.new(x,0,y,0) end
local Vector2 = {new=function(x,y) return {X=x,Y=y} end}
local Enum = {
	Font={GothamBold="GothamBold",GothamMedium="GothamMedium"},
	TextXAlignment={Left="Left"},TextYAlignment={Top="Top"},SortOrder={LayoutOrder="LayoutOrder"},
	AutomaticSize={Y="Y"},ScrollingDirection={Y="Y"},PreferredInput={Gamepad="Gamepad"},
	UserInputState={Begin="Begin"},ContextActionResult={Sink="Sink"},KeyCode={ButtonB="ButtonB"},
}
local objects={}
local Instance={new=function(class)
	local obj={ClassName=class,Activated=signal(),Visible=true}
	table.insert(objects,obj)
	return obj
end}
local actions={}
local guiService={}
local storage = {}
local game = {GetService=function(_,name)
	if name=="GuiService" then return guiService end
	if name=="ContextActionService" then
		return {BindAction=function(_,key,action) actions[key]=action end,
			UnbindAction=function(_,key) actions[key]=nil end}
	end
	if name=="UserInputService" then return {PreferredInput="Gamepad"} end
	assert(name=="ReplicatedStorage")
	return storage
end}
-- CATALOG INSERTED HERE
local shared = {WaitForChild=function(_,name) assert(name=="EggCatalog") return EggCatalog end}
storage.WaitForChild=function(_,name) assert(name=="GameShared") return shared end
local function require(value) return value end
-- CODEX INSERTED HERE

local function child(parent,name)
	for _, obj in objects do
		if obj.Parent==parent and obj.Name==name then return obj end
	end
	error("missing "..name)
end
local attributes={MeadowChicks=2}
local changed={}
local player={GetAttribute=function(_,key) return attributes[key] end}
function player:GetAttributeChangedSignal(key)
	changed[key]=changed[key] or signal()
	return changed[key]
end
local hud={Destroying=signal()}
local open=Codex.bind(hud,player)
local overlay=child(hud,"EggCodex")
local panel=child(overlay,"CodexPanel")
local close=child(panel,"CloseEggCodex")
local summary=child(panel,"DiscoveryProgress")
local list=child(panel,"EggEntries")
assert(not overlay.Visible and open.Visible and open.Size.Y.Offset==44 and close.Size.Y.Offset==44)
assert(list.ClassName=="ScrollingFrame" and list.AutomaticCanvasSize=="Y")
open.Activated:fire()
assert(overlay.Visible and not open.Visible and guiService.SelectedObject==close)
assert(summary.Text=="1 of 3 discovered")
assert(child(child(list,"Meadow"),"Owned").Text=="2 owned")
assert(child(child(list,"Speckled"),"Owned").Text=="Unhatched")
local obsidian=child(list,"Obsidian")
assert(child(obsidian,"PetAndBiome").Text=="Obsidian Chick  ·  Obsidian Cavern")
assert(child(obsidian,"Rewards").Text=="$100 hatch  ·  $4/min  ·  60s")
print("PASS Codex opens a scrollable catalog whose labels match the shared definitions")
attributes.ObsidianChicks=1
changed.ObsidianChicks:fire()
assert(summary.Text=="2 of 3 discovered" and child(obsidian,"Owned").Text=="1 owned")
actions.CloseEggCodex(nil,"Begin")
assert(not overlay.Visible and open.Visible and not actions.CloseEggCodex and guiService.SelectedObject==open)
open.Activated:fire()
close.Activated:fire()
assert(not overlay.Visible and not actions.CloseEggCodex)
open.Activated:fire()
hud.Destroying:fire()
assert(not actions.CloseEggCodex)
attributes.ObsidianChicks=0
changed.ObsidianChicks:fire()
assert(summary.Text=="2 of 3 discovered")
print("PASS Codex updates discovery in place, closes with both controls, and cleans up")
