local function signal()
	local listeners = {}
	local self = {}
	function self:Connect(fn)
		listeners[fn] = true
		return {Disconnect = function() listeners[fn] = nil end}
	end
	function self:Once(fn)
		local connection
		connection = self:Connect(function(...)
			connection:Disconnect()
			fn(...)
		end)
	end
	function self:fire(...)
		for fn in table.clone(listeners) do
			if listeners[fn] then fn(...) end
		end
	end
	return self
end

local vector = {}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z}, vector) end
vector.__add = function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vector.__sub = function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vector.__mul = function(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
vector.__index = function(a,k)
	local mag = math.sqrt(a.X^2+a.Y^2+a.Z^2)
	if k=="Magnitude" then return mag end
	if k=="Unit" then return a * (1/mag) end
end
local Vector3 = {new=v}
local Color3 = {fromRGB=function() return {} end}
local CFrame = {new=function() return 1 end}
local function item(position)
	local attributes = {}
	return {Position=position, Parent=true, Destroy=function(self) self.destroyed=true end,
		IsDescendantOf=function(self) return not self.destroyed end, IsA=function() return true end,
		FindFirstChildOfClass=function(self) return self.promptObject end,
		SetAttribute=function(_,k,x) attributes[k]=x end, GetAttribute=function(_,k) return attributes[k] end}
end

local clock = 1000
local elapsed = 0
local os = {clock=function() return elapsed end}
local wildRoll = 1
local Random = {new=function() return {NextNumber=function() return wildRoll end} end}
local workspaceAttributes = {CashDeveloperProductId=777,CashDeveloperProductAward=125}
local workspace = {GetServerTimeNow=function() return clock end,GetAttribute=function(_,key) return workspaceAttributes[key] end}
local onlinePlayers = {}
local players = {PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end,
	GetPlayerByUserId=function(_,id) return onlinePlayers[id] end}
players.PlayerRemoving:Connect(function(player)
	onlinePlayers[player.UserId]=nil
	player.Parent=nil
end)
local heartbeat = signal()
local sequence = 0
local marketplace = {}
local Enum = {ProductPurchaseDecision={PurchaseGranted="PurchaseGranted",NotProcessedYet="NotProcessedYet"}}
local services = {Players=players,MarketplaceService=marketplace,RunService={Heartbeat=heartbeat,IsStudio=function() return false end},
	HttpService={GenerateGUID=function() sequence+=1 return tostring(sequence) end}}
local game = {GetService=function(_,n) return assert(services[n]) end}
local waitHook
local task = {spawn=function(fn,... ) fn(...) end,wait=function(seconds)
	elapsed+=seconds
	if waitHook then waitHook() end
end}
local Instance = {new=function() return {} end}
local bases = {}
for i=1,4 do
	local nests = {item(v(i*30,1,0)), item(v(i*30+6,1,0)), item(v(i*30-6,1,0))}
	bases[i]={floor=item(v(i*30,0,0)),label={},shield=item(v(i*30,1,2)),speed=item(v(i*30,1,6)),nests=nests}
end
local guardian = item(v(0,3.5,91))
local caveGuardian = item(v(0,3.5,-108))
local world = {bases=bases,map={},biomes={
	{wildEggPartName="Wild Meadow Egg",eggSpawn=v(0,1.7,77),exitLineName="Safe Zone Line",
		safeBoundaryZ=31,outward=1,guardian=guardian,moveGuardian=function(pos) guardian.Position=pos end,
		sleepColor={},chaseSpeed=15},
	{wildEggPartName="Wild Cavern Egg",eggKind="Obsidian",eggSpawn=v(0,1.9,-87),exitLineName="Cavern Safe Zone Line",
		safeBoundaryZ=-55,outward=-1,guardian=caveGuardian,moveGuardian=function(pos) caveGuardian.Position=pos end,
		sleepColor={},chaseSpeed=16.8},
}}
local World = {create=function() return world end,
	egg=function(parent,pos) local egg=item(pos) egg.Parent=parent return egg end,
	prompt=function(parent)
		parent.prompt=signal()
		parent.promptObject={Triggered=parent.prompt,Destroy=function() end}
		parent.promptObjects=parent.promptObjects or {}
		table.insert(parent.promptObjects,parent.promptObject)
		return parent.promptObject
	end}
local displayedChicks = {}
function World.chick(nest,petName,hatchedAt)
	local chick=item(nest.Position)
	chick.Name=petName
	chick.Parent=nest
	chick:SetAttribute("HatchedAt",hatchedAt)
	displayedChicks[nest]=chick
	return chick
end
local originalEgg = World.egg
local wild, caveEgg, stolenVisual
World.egg = function(parent,pos,definition)
	local egg = originalEgg(parent,pos)
	egg:SetAttribute("EggName",definition.eggName)
	if parent==world.map then
		if pos.Z==77 and pos.Y==1.7 then
			wild=egg
		elseif pos.Z==-87 and pos.Y==1.9 then
			caveEgg=egg
		else
			stolenVisual=egg
		end
	end
	return egg
end

local function clone(value)
	if type(value)~="table" then return value end
	local copy={}
	for key, child in value do copy[key]=clone(child) end
	return copy
end
local profiles = {}
local saved, sessions, inbox, messages, saves = {}, {}, {}, {}, {}
local store = {}
local function deliver()
	for key, queue in inbox do
		local profile=sessions[key]
		if profile and profile:IsActive() and profile.handler then
			for _, entry in queue do
				if not entry.delivered then
					entry.delivered=true
					profile.handler(clone(entry.message), function() entry.processed=true end)
				end
			end
		end
	end
end
local function saveProfile(profile)
	local key=profile.key
	saved[key]=clone(profile.Data)
	profile.LastSavedData=clone(saved[key])
	for i=#(inbox[key] or {}),1,-1 do
		if inbox[key][i].processed then table.remove(inbox[key], i) end
	end
	profile.OnAfterSave:fire(profile.LastSavedData)
end
local function pump()
	for _=1,30 do
		deliver()
		if #saves==0 then return end
		local batch=saves
		saves={}
		for _, profile in batch do
			if profile:IsActive() then saveProfile(profile) end
		end
	end
	error("mock saves failed to settle")
end
function store:MessageAsync(key,message)
	inbox[key]=inbox[key] or {}
	table.insert(inbox[key],{message=clone(message)})
	table.insert(messages,{key=key,message=clone(message)})
	return true
end
function store:StartSessionAsync(key)
	local data=clone(saved[key] or self.template)
	profiles[tonumber(key:match("%d+$"))]=data
	local profile={key=key,Data=data,LastSavedData=clone(data),
		OnAfterSave=signal(),OnSessionEnd=signal(),IsActive=function(self) return not self.ended end,
		Reconcile=function(self)
			for key,value in store.template do
				if self.Data[key]==nil then self.Data[key]=clone(value) end
			end
		end,AddUserId=function() end,
		Save=function(self) table.insert(saves,self) end,
		MessageHandler=function(self,handler) self.handler=handler end,
		EndSession=function(self)
			self.ended=true
			saveProfile(self)
			self.OnSessionEnd:fire()
		end}
	sessions[key]=profile
	return profile
end
local profileStoreModule = {
	New=function(_,template) store.template=template return store end,
	DataStoreState="Access",
}
services.ServerScriptService={Packages={ProfileStore=profileStoreModule}}
local function require(module) return module end
-- PROFILES SOURCE INSERTED HERE
-- EGG CATALOG INSERTED HERE
services.ReplicatedStorage={GameShared={EggCatalog=EggCatalog}}
local script = {Parent={Profiles=Profiles,World=World}}
-- RECEIPTS SOURCE INSERTED HERE
script.Parent.PurchaseReceipts=PurchaseReceipts
local function player(id)
	local p=item(v(0,0,0))
	p.UserId=id
	p.DisplayName="Test "..id
	p.Parent=players
	onlinePlayers[id]=p
	p.CharacterAdded=signal()
	p.CharacterRemoving=signal()
	p.Kick=function(_,message) error(message) end
	local character=item(v(0,0,0))
	local root=item(v(0,3,77))
	root.CFrame=1
	local humanoid={Health=100,WalkSpeed=16,Parent=character,Died=signal(),IsA=function() return true end}
	character.FindFirstChild=function() return root end
	character.FindFirstChildOfClass=function() return humanoid end
	character.WaitForChild=function() return humanoid end
	p.Character=character
	return p,root,humanoid
end
local function advance(seconds)
	clock+=seconds
	elapsed+=seconds
	heartbeat:fire(seconds)
end
-- SERVER SOURCE INSERTED BELOW
