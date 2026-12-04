local a, ar, ah = player(1)
local b, br = player(2)
players.PlayerAdded:fire(a)
players.PlayerAdded:fire(b)
local first = assert(wild)
assert(first.Name=="Wild Meadow Egg" and bases[1].nests[1]:GetAttribute("NestFree")==true)
first.prompt:fire(a)
first.prompt:fire(b)
assert(a:GetAttribute("CarryingEgg")==true and b:GetAttribute("CarryingEgg")==false)
assert(a:GetAttribute("GuardianChasing")==true and b:GetAttribute("GuardianChasing")~=true)
assert(ah.WalkSpeed==12.8 and first.Name=="Meadow Egg")
print("PASS one winner for two pickup callbacks")

advance(0.6)
assert(guardian.Position.Z<91)
ar.Position=v(0,3,30)
advance(0.5)
assert(guardian.Position.Z==91 and a:GetAttribute("CarryingEgg")==true)
assert(a:GetAttribute("GuardianChasing")==false)
ar.Position=bases[2].nests[1].Position
bases[2].nests[1].prompt:fire(a)
assert(a:GetAttribute("CarryingEgg")==true and next(profiles[1].Incubations)==nil)
ar.Position=bases[1].nests[1].Position
bases[1].nests[1].prompt:fire(a)
assert(a:GetAttribute("CarryingEgg")==false and ah.WalkSpeed==16 and wild~=first)
assert(profiles[1].Incubations["1"])
print("PASS chase cutoff, nest ownership, placement and speed restore")

ar.Position=bases[1].shield.Position
advance(0.3)
bases[1].shield.prompt:fire(a)
assert(a:GetAttribute("ShieldEndsAt")==clock+60)
advance(1)
bases[1].shield.prompt:fire(a)
assert(a:GetAttribute("ShieldEndsAt")==clock+59)
print("PASS shield deadline and no active extension")

players.PlayerRemoving:fire(a)
advance(31)
local a2 = player(1)
players.PlayerAdded:fire(a2)
assert(a2:GetAttribute("Cash")==25 and a2:GetAttribute("HatchAwardTotal")==0)
assert(displayedChicks[bases[a2:GetAttribute("Base")].nests[1]]:GetAttribute("HatchedAt")==nil)
assert(next(profiles[1].Incubations)==nil and next(profiles[1].Pets)~=nil)
advance(1)
assert(a2:GetAttribute("Cash")==25)
print("PASS overdue hatch and one award across mocked rejoin")

br.Position=v(0,3,77)
local second=wild
second.prompt:fire(b)
assert(b:GetAttribute("CarryingEgg")==true)
players.PlayerRemoving:fire(b)
assert(wild~=second and second.destroyed and b:GetAttribute("CarryingEgg")==false)
print("PASS disconnect restores one wild egg")

local c, cr, ch=player(3)
players.PlayerAdded:fire(c)
local third=wild
third.prompt:fire(c)
assert(c:GetAttribute("CarryingEgg")==true)
ch.Health=0
ch.Died:fire()
assert(wild~=third and third.destroyed and c:GetAttribute("CarryingEgg")==false and ch.WalkSpeed==16)
assert(c:GetAttribute("GuardianChasing")==false and c:GetAttribute("GuardianCaughtAt")==nil)
print("PASS death restores egg and walk speed")

advance(1)
local fourth=wild
fourth.prompt:fire(c)
assert(c:GetAttribute("CarryingEgg")==false)
ch.Health=100
advance(0.3)
fourth.prompt:fire(c)
assert(c:GetAttribute("GuardianChasing")==true)
cr.Position=guardian.Position
advance(0.6)
assert(c:GetAttribute("GuardianCaughtAt")==clock)
assert(c:GetAttribute("CarryingEgg")==false and c:GetAttribute("GuardianChasing")==false)
assert(ch.WalkSpeed==16 and wild~=fourth and fourth.destroyed)
cr.Position=v(0,3,77)
wild.prompt:fire(c)
assert(c:GetAttribute("GuardianCaughtAt")==nil and c:GetAttribute("GuardianChasing")==true)
print("PASS catch marks feedback, restores one egg, and resets feedback on next pickup")

local function join(id)
	local p, root, humanoid=player(id)
	players.PlayerAdded:fire(p)
	return p, root, humanoid, bases[p:GetAttribute("Base")].nests[1]
end
-- Finish the latest wild carry from an earlier case, then free that base.
players.PlayerRemoving:fire(c)
local d, dr, dh, dn = join(4)
local e, er, eh, en = join(5)
local f, fr = join(6)
local sourceEgg = wild
sourceEgg.prompt:fire(d)
dr.Position=dn.Position
advance(0.3)
dn.prompt:fire(d)
assert(profiles[4].Incubations["1"])
local eggId=profiles[4].Incubations["1"].eggId
local dShield=bases[d:GetAttribute("Base")].shield
dr.Position=dShield.Position
advance(0.3)
dShield.prompt:fire(d)
er.Position=dn.Position
dn.prompt:fire(e)
assert(e:GetAttribute("CarryingEgg")==false)
-- Set the shield deadline to expire via time without settling this egg first.
clock+=61
profiles[4].Incubations["1"].hatchAt=clock+12
dn.prompt:fire(e)
fr.Position=dn.Position
dn.prompt:fire(f)
assert(e:GetAttribute("CarryingStolenEgg")==true and f:GetAttribute("CarryingEgg")==false)
assert(eh.WalkSpeed==12.8 and profiles[4].Incubations["1"].pausedSeconds==12)
assert(d:GetAttribute("EggStolenAt")==clock)
print("PASS shield blocks theft and one thief reserves the egg")

local recovery=stolenVisual
recovery.prompt:fire(f)
assert(e:GetAttribute("CarryingStolenEgg")==true)
advance(13)
assert(profiles[4].Incubations["1"].pausedSeconds==12 and d:GetAttribute("Cash")==0)
dr.Position=stolenVisual.Position
recovery.prompt:fire(d)
assert(eh.WalkSpeed==16 and profiles[4].Incubations["1"].pausedSeconds==nil)
assert(profiles[4].Incubations["1"].hatchAt==clock+12 and d:GetAttribute("EggReturnedAt")==clock)
print("PASS only the nearby owner can recover the egg")

advance(0.3)
dn.prompt:fire(e)
advance(0.3)
er.Position=en.Position
en.prompt:fire(e)
assert(e:GetAttribute("PendingEggDelivery")==true and next(profiles[4].OutgoingEggs)~=nil)
assert(profiles[4].Incubations["1"]==nil and profiles[5].Incubations["1"]==nil)
assert(#messages==0)
players.PlayerRemoving:fire(e)
pump()
assert(#messages==1 and messages[1].message.kind=="EggTransfer")
assert(next(saved.player_4.OutgoingEggs)~=nil)
local e2=join(5)
pump()
assert(profiles[5].Incubations["1"].eggId==eggId and next(profiles[4].OutgoingEggs)==nil)
advance(15)
assert(e2:GetAttribute("Cash")==25 and d:GetAttribute("Cash")==0)
assert(displayedChicks[bases[e2:GetAttribute("Base")].nests[1]]:GetAttribute("HatchedAt")==clock)
store:MessageAsync(messages[1].key,messages[1].message)
pump()
advance(15)
assert(profiles[5].Incubations["1"]==nil and e2:GetAttribute("Cash")==25)
print("PASS durable sender handoff, offline recipient delivery, and replay-safe hatch payout")

dr.Position=v(0,3,77)
wild.prompt:fire(d)
dr.Position=dn.Position
advance(0.3)
dn.prompt:fire(d)
fr.Position=dn.Position
advance(0.3)
dn.prompt:fire(f)
assert(f:GetAttribute("CarryingStolenEgg")==true)
players.PlayerRemoving:fire(f)
assert(profiles[4].Incubations["1"].pausedSeconds==nil)
local f2, f2r=join(6)
f2r.Position=dn.Position
advance(0.3)
dn.prompt:fire(f2)
assert(f2:GetAttribute("CarryingStolenEgg")==true)
players.PlayerRemoving:fire(d)
assert(f2:GetAttribute("CarryingStolenEgg")==false and f2.Character:FindFirstChildOfClass().WalkSpeed==16)
assert(saved.player_4.Incubations["1"].pausedSeconds==nil)
print("PASS either player disconnecting before deposit returns the egg")

local d2, _, _, dn2=join(4)
f2r.Position=dn2.Position
advance(0.3)
dn2.prompt:fire(f2)
assert(f2:GetAttribute("CarryingStolenEgg")==true)
local fn=bases[f2:GetAttribute("Base")].nests[1]
advance(0.3)
f2r.Position=fn.Position
fn.prompt:fire(f2)
players.PlayerRemoving:fire(d2)
pump()
assert(profiles[6].Incubations["1"])
assert(saved.player_4.Incubations["1"]==nil)
print("PASS sender disconnect after deposit still delivers from final save")

saved.player_7={
	Cash=40,
	Pets={legacy={kind="Meadow Chick",slot="1"}},
	Incubations={["2"]={eggId="legacy-hatch",hatchAt=clock+10}},
}
local g=join(7)
assert(g:GetAttribute("Cash")==40 and g:GetAttribute("OfflineEarnings")==0 and g:GetAttribute("CashPerMinute")==1)
advance(59)
assert(g:GetAttribute("Cash")==66 and g:GetAttribute("HatchAwardTotal")==25)
assert(g:GetAttribute("CashPerMinute")==2)
advance(6)
assert(g:GetAttribute("Cash")==67)
print("PASS old profiles initialize safely and online income starts at each hatch")

advance(25)
players.PlayerRemoving:fire(g)
advance(10)
local g2=join(7)
assert(g2:GetAttribute("Cash")==68 and g2:GetAttribute("OfflineEarnings")==1)
players.PlayerRemoving:fire(g2)
local g3=join(7)
assert(g3:GetAttribute("Cash")==68 and g3:GetAttribute("OfflineEarnings")==0)
print("PASS saved income fractions carry over and immediate rejoins cannot pay twice")

players.PlayerRemoving:fire(g3)
advance(2*24*60*60)
local g4=join(7)
assert(g4:GetAttribute("OfflineEarnings")==480 and g4:GetAttribute("Cash")==548)
players.PlayerRemoving:fire(g4)
print("PASS two days away pays two chicks for only eight hours at half rate")

local h, hr, _, hn=join(8)
hr.Position=v(0,3,77)
wild.prompt:fire(h)
advance(0.3)
hr.Position=hn.Position
hn.prompt:fire(h)
assert(profiles[8].Incubations["1"] and h:GetAttribute("Cash")==0)
players.PlayerRemoving:fire(h)
advance(150)
local h2=join(8)
assert(h2:GetAttribute("Cash")==26 and h2:GetAttribute("OfflineEarnings")==1)
assert(h2:GetAttribute("CashPerMinute")==1 and h2:GetAttribute("HatchAwardTotal")==0)
players.PlayerRemoving:fire(h2)
print("PASS offline hatch earns only for time after its hatch deadline")

local beforeClock=clock
clock-=60
local h3=join(8)
assert(h3:GetAttribute("Cash")==26 and h3:GetAttribute("OfflineEarnings")==0)
advance(60)
assert(clock==beforeClock and h3:GetAttribute("Cash")==26)
print("PASS a backward clock does not replay credited time")

-- The test catalog is configured only in the fake workspace.
local granted=Enum.ProductPurchaseDecision.PurchaseGranted
local pending=Enum.ProductPurchaseDecision.NotProcessedYet
local function receipt(id, userId, productId)
	return {PurchaseId=id,PlayerId=userId,ProductId=productId or 777}
end

local wallet=profiles[8].Cash
assert(marketplace.ProcessReceipt(receipt("unknown-product",8,123))==pending)
assert(marketplace.ProcessReceipt(receipt("offline-player",9))==pending)
profileStoreModule.DataStoreState="NoAccess"
assert(marketplace.ProcessReceipt(receipt("no-store",8))==pending)
profileStoreModule.DataStoreState="Access"
assert(profiles[8].Cash==wallet and next(profiles[8].PurchaseReceipts)==nil)
print("PASS receipt defers for unknown product, absent buyer, and unavailable persistent store")

local delayed=receipt("delayed-save",8)
assert(marketplace.ProcessReceipt(delayed)==pending)
assert(profiles[8].Cash==wallet+125 and not saved.player_8.PurchaseReceipts["delayed-save"])
pump()
assert(marketplace.ProcessReceipt(delayed)==granted and profiles[8].Cash==wallet+125)
assert(saved.player_8.Cash==wallet+125)
print("PASS purchase acknowledgment waits for a saved grant and receipt")

local concurrent=receipt("concurrent",8)
waitHook=function()
	assert(not saved.player_8.PurchaseReceipts.concurrent)
	waitHook=pump
	assert(marketplace.ProcessReceipt(concurrent)==granted)
end
assert(marketplace.ProcessReceipt(concurrent)==granted)
waitHook=nil
assert(profiles[8].Cash==wallet+250 and saved.player_8.Cash==wallet+250)
print("PASS overlapping deliveries grant a receipt only once")

local disconnectReceipt=receipt("disconnect",8)
waitHook=function()
	waitHook=nil
	players.PlayerRemoving:fire(h3)
end
assert(marketplace.ProcessReceipt(disconnectReceipt)==granted)
assert(saved.player_8.Cash==wallet+375 and saved.player_8.PurchaseReceipts.disconnect==777)
local h4=join(8)
assert(marketplace.ProcessReceipt(disconnectReceipt)==granted and profiles[8].Cash==wallet+375)
print("PASS a saved receipt survives disconnect and retry on a fresh profile session")

local unsaved=receipt("lost-session",8)
waitHook=function()
	waitHook=nil
	sessions.player_8.ended=true
	players.PlayerRemoving:fire(h4)
end
assert(marketplace.ProcessReceipt(unsaved)==pending and not saved.player_8.PurchaseReceipts["lost-session"])
local h5=join(8)
assert(profiles[8].Cash==wallet+375)
waitHook=pump
assert(marketplace.ProcessReceipt(unsaved)==granted and saved.player_8.Cash==wallet+500)
waitHook=nil
print("PASS unsaved grant retries once after session loss")

players.PlayerRemoving:fire(h5)
local buyer=player(9)
waitHook=function()
	players.PlayerAdded:fire(buyer)
	waitHook=pump
end
assert(marketplace.ProcessReceipt(receipt("during-load",9))==granted and saved.player_9.Cash==125)
waitHook=nil
print("PASS receipt arriving during profile load is processed after readiness")

players.PlayerRemoving:fire(buyer)
saved.player_10={
	Cash=75, Incubations={}, Pets={
		one={kind="Meadow Chick",slot="1"},
		two={kind="Meadow Chick",slot="2"},
		three={kind="Meadow Chick",slot="3"},
	},
}
local collector, collectorRoot, _, collectorNest=join(10)
assert(collector:GetAttribute("NestsFull") and collector:GetAttribute("ChickCount")==3)
assert(collectorNest.promptObject.ActionText=="Store chick" and collectorNest.promptObject.Enabled)
local firstChick=displayedChicks[collectorNest]
collectorNest.prompt:fire(collector) -- The owner is still in the Meadow.
local rivalRoot=e2.Character:FindFirstChild("HumanoidRootPart")
rivalRoot.Position=collectorNest.Position
collectorNest.prompt:fire(e2)
assert(profiles[10].Pets.one.slot=="1" and not firstChick.destroyed)
assert(collector:GetAttribute("ChickStoredAt")==nil)
wild.prompt:fire(collector)
assert(collector:GetAttribute("CarryingEgg")==false)
print("PASS storage requires the nearby nest owner and full nests block another pickup")

collectorRoot.Position=collectorNest.Position
advance(0.3)
collectorNest.prompt:fire(collector)
assert(firstChick.destroyed and profiles[10].Pets.one.slot=="")
assert(collectorNest:GetAttribute("NestFree")==true and collectorNest.promptObject.ActionText=="Place egg")
assert(collector:GetAttribute("NestsFull")==false)
local storeTime=collector:GetAttribute("ChickStoredAt")
advance(0.3)
collectorNest.prompt:fire(collector)
assert(collector:GetAttribute("ChickStoredAt")==storeTime and collector:GetAttribute("StoredChickCount")==1)
assert(collector:GetAttribute("ChickCount")==3 and collector:GetAttribute("CashPerMinute")==3)
print("PASS storage releases one nest and preserves ownership, cash rate, and repeat safety")

collectorRoot.Position=v(0,3,77)
wild.prompt:fire(collector)
assert(collector:GetAttribute("CarryingEgg")==true)
collectorRoot.Position=collectorNest.Position
advance(0.4)
collectorNest.prompt:fire(collector)
assert(profiles[10].Incubations["1"] and collector:GetAttribute("CarryingEgg")==false)
advance(30)
assert(collector:GetAttribute("ChickCount")==4 and collector:GetAttribute("StoredChickCount")==1)
assert(collector:GetAttribute("CashPerMinute")==4)
players.PlayerRemoving:fire(collector)
advance(120)
local rejoinedCollector=join(10)
assert(rejoinedCollector:GetAttribute("ChickCount")==4 and rejoinedCollector:GetAttribute("StoredChickCount")==1)
assert(rejoinedCollector:GetAttribute("OfflineEarnings")==4)
print("PASS freed nests support another complete hatch and stored chicks earn across rejoin")

players.PlayerRemoving:fire(rejoinedCollector)
saved.player_11={Cash=49,Incubations={},Pets={}}
local runner, runnerRoot, runnerHumanoid, runnerNest=join(11)
local runnerBase=bases[runner:GetAttribute("Base")]
local offers=runnerBase.speed.promptObjects
assert(runner:GetAttribute("SpeedLevel")==0 and runnerHumanoid.WalkSpeed==16)
assert(offers[1].Enabled and not offers[2].Enabled and not offers[3].Enabled)
offers[1].Triggered:fire(runner) -- Out of range.
rivalRoot.Position=runnerBase.speed.Position
offers[1].Triggered:fire(e2) -- Wrong base.
assert(runner:GetAttribute("SpeedUpgradeDeniedAt")==nil and profiles[11].Cash==49)
runnerRoot.Position=runnerBase.speed.Position
advance(0.3)
offers[1].Triggered:fire(runner)
assert(runner:GetAttribute("SpeedUpgradeDeniedAt")==clock and profiles[11].Cash==49)
print("PASS speed offer validates owner, range, funding, and inactive levels")

profiles[11].Cash=400
advance(0.3)
offers[2].Triggered:fire(runner)
assert(profiles[11].Cash==400 and runnerHumanoid.WalkSpeed==16)
offers[1].Triggered:fire(runner)
assert(profiles[11].Cash==350 and runnerHumanoid.WalkSpeed==17 and runner:GetAttribute("SpeedLevel")==1)
assert(not offers[1].Enabled and offers[2].Enabled)
advance(0.3)
offers[1].Triggered:fire(runner)
assert(profiles[11].Cash==350 and runnerHumanoid.WalkSpeed==17)
print("PASS stale speed offer cannot debit the next price")

runnerRoot.Position=v(0,3,77)
wild.prompt:fire(runner)
assert(runner:GetAttribute("CarryingEgg") and math.abs(runnerHumanoid.WalkSpeed-13.6)<0.0001)
advance(0.3)
runnerRoot.Position=runnerBase.speed.Position
offers[2].Triggered:fire(runner)
assert(runner:GetAttribute("CarryingEgg") and math.abs(runnerHumanoid.WalkSpeed-14.4)<0.0001)
assert(profiles[11].Cash==250 and profiles[11].SpeedLevel==2)
advance(0.3)
runnerRoot.Position=runnerNest.Position
runnerNest.prompt:fire(runner)
assert(not runner:GetAttribute("CarryingEgg") and runnerHumanoid.WalkSpeed==18)
print("PASS buying while carrying preserves slowdown and restores the new base speed")

advance(0.3)
runnerRoot.Position=runnerBase.speed.Position
offers[3].Triggered:fire(runner)
assert(profiles[11].Cash==75 and runnerHumanoid.WalkSpeed==19 and runner:GetAttribute("SpeedLevel")==3)
assert(not offers[1].Enabled and not offers[2].Enabled and not offers[3].Enabled)
advance(0.3)
offers[3].Triggered:fire(runner)
assert(profiles[11].Cash==75)
local respawnCharacter, respawnHumanoid
do
	local spawnStub, _, newHumanoid=player(99)
	respawnCharacter=spawnStub.Character
	respawnHumanoid=newHumanoid
end
runner.CharacterRemoving:fire(runner.Character)
runner.Character=respawnCharacter
runner.CharacterAdded:fire(respawnCharacter)
assert(respawnHumanoid.WalkSpeed==19)
players.PlayerRemoving:fire(runner)
local runner2, _, rejoinHumanoid=join(11)
assert(runner2:GetAttribute("SpeedLevel")==3 and rejoinHumanoid.WalkSpeed==19 and profiles[11].Cash==75)
print("PASS speed levels cap at three and persist through respawn and rejoin")

players.PlayerRemoving:fire(runner2)
local speckledOwner, speckledRoot, speckledHumanoid, firstNest=join(12)
local secondNest=bases[speckledOwner:GetAttribute("Base")].nests[2]
assert(wild:GetAttribute("EggName")=="Meadow Egg")
wild.prompt:fire(speckledOwner)
advance(0.3)
speckledRoot.Position=firstNest.Position
wildRoll=0.1
firstNest.prompt:fire(speckledOwner)
assert(wild:GetAttribute("EggName")=="Speckled Egg")
wildRoll=1
speckledRoot.Position=v(0,3,77)
advance(0.3)
wild.prompt:fire(speckledOwner)
assert(math.abs(speckledHumanoid.WalkSpeed-11.52)<0.0001)
speckledHumanoid.Died:fire()
assert(wild:GetAttribute("EggName")=="Speckled Egg")
assert(speckledHumanoid.WalkSpeed==16)
print("PASS uncommon spawn, carry weight, and return keep the egg variant")

advance(0.3)
wild.prompt:fire(speckledOwner)
advance(0.3)
speckledRoot.Position=secondNest.Position
secondNest.prompt:fire(speckledOwner)
assert(profiles[12].Incubations["2"].eggKind=="Speckled")
assert(profiles[12].Incubations["2"].hatchAt==clock+45)
assert(wild:GetAttribute("EggName")=="Meadow Egg")
local thiefRoot=e2.Character:FindFirstChild("HumanoidRootPart")
local thiefNest=bases[e2:GetAttribute("Base")].nests[2]
local rateBefore=e2:GetAttribute("CashPerMinute")
local awardBefore=e2:GetAttribute("HatchAwardTotal")
thiefRoot.Position=secondNest.Position
advance(0.3)
secondNest.prompt:fire(e2)
assert(e2:GetAttribute("CarryingStolenEgg") and stolenVisual:GetAttribute("EggName")=="Speckled Egg")
advance(0.3)
speckledRoot.Position=stolenVisual.Position
stolenVisual.prompt:fire(speckledOwner)
assert(not e2:GetAttribute("CarryingStolenEgg") and profiles[12].Incubations["2"].eggKind=="Speckled")
advance(0.3)
secondNest.prompt:fire(e2)
advance(0.3)
thiefRoot.Position=thiefNest.Position
thiefNest.prompt:fire(e2)
pump()
assert(profiles[5].Incubations["2"].eggKind=="Speckled")
advance(45)
assert(displayedChicks[thiefNest].Name=="Speckled Chick")
assert(e2:GetAttribute("HatchAwardTotal")==awardBefore+60 and e2:GetAttribute("CashPerMinute")==rateBefore+2)
print("PASS uncommon incubation and recovery retain the variant through durable theft and hatch")

players.PlayerRemoving:fire(speckledOwner)
saved.player_13={
	Cash=0, IncomeAtMs=math.round(clock*1000), Pets={},
	Incubations={["2"]={eggId="offline-speckled",eggKind="Speckled",hatchAt=clock+45}},
}
advance(105)
local offlineSpeckled=join(13)
assert(offlineSpeckled:GetAttribute("Cash")==61 and offlineSpeckled:GetAttribute("OfflineEarnings")==1)
assert(profiles[13].Pets["offline-speckled"].kind=="Speckled Chick" and offlineSpeckled:GetAttribute("CashPerMinute")==2)
print("PASS an uncommon offline hatch grants the right reward and generation rate")

players.PlayerRemoving:fire(offlineSpeckled)
players.PlayerRemoving:fire(f2)
local meadowRunner, meadowRoot, _, meadowNest=join(14)
local caveRunner, caveRoot, caveHumanoid, caveNest=join(15)
assert(caveEgg.Name=="Wild Cavern Egg" and caveEgg:GetAttribute("EggName")=="Obsidian Egg")
local oldMeadow, oldCave=wild,caveEgg
caveRoot.Position=v(0,3,-87)
oldCave.prompt:fire(caveRunner)
oldMeadow.prompt:fire(meadowRunner)
assert(caveRunner:GetAttribute("GuardianChasing") and meadowRunner:GetAttribute("GuardianChasing"))
assert(caveRunner:GetAttribute("GuardianExitLine")=="Cavern Safe Zone Line")
assert(meadowRunner:GetAttribute("GuardianExitLine")=="Safe Zone Line")
assert(math.abs(caveHumanoid.WalkSpeed-10.88)<0.0001)
advance(0.6)
assert(math.abs(caveGuardian.Position.Z+108-16.8*0.6)<0.0001)
assert(math.abs(guardian.Position.Z-91+15*0.6)<0.0001)
caveRoot.Position=v(0,3,-54)
advance(0.3)
assert(not caveRunner:GetAttribute("GuardianChasing") and caveRunner:GetAttribute("CarryingEgg"))
assert(meadowRunner:GetAttribute("GuardianChasing") and caveGuardian.Position.Z<-55)
meadowRoot.Position=v(0,3,30)
caveRoot.Position=caveNest.Position
caveNest.prompt:fire(caveRunner)
assert(caveEgg~=oldCave and caveEgg:GetAttribute("EggName")=="Obsidian Egg" and wild==oldMeadow)
assert(profiles[15].Incubations["1"].eggKind=="Obsidian" and profiles[15].Incubations["1"].hatchAt==clock+60)
print("PASS independent raids, distinct chase speeds, separate exits, and Cavern respawn")

advance(0.3)
caveRoot.Position=v(0,3,-87)
local secondCave=caveEgg
secondCave.prompt:fire(caveRunner)
caveRoot.Position=caveGuardian.Position
advance(0.6)
assert(caveRunner:GetAttribute("GuardianCaughtAt")==clock and not caveRunner:GetAttribute("CarryingEgg"))
assert(caveEgg~=secondCave and caveEgg:GetAttribute("EggName")=="Obsidian Egg")
assert(wild==oldMeadow and meadowRunner:GetAttribute("CarryingEgg"))
meadowRoot.Position=meadowNest.Position
meadowNest.prompt:fire(meadowRunner)
advance(60)
assert(caveRunner:GetAttribute("HatchAwardTotal")==100 and caveRunner:GetAttribute("CashPerMinute")==4)
assert(displayedChicks[caveNest].Name=="Obsidian Chick")
print("PASS Cavern catch returns only its own egg and Obsidian eggs hatch for the advertised reward")

assert(e2:GetAttribute("MeadowChicks")==1 and e2:GetAttribute("SpeckledChicks")==1 and e2:GetAttribute("ObsidianChicks")==0)
assert(caveRunner:GetAttribute("ObsidianChicks")==1 and caveRunner:GetAttribute("MeadowChicks")==0)
caveRoot.Position=caveNest.Position
advance(0.3)
caveNest.prompt:fire(caveRunner)
advance(0.3)
assert(caveRunner:GetAttribute("StoredChickCount")==1 and caveRunner:GetAttribute("ObsidianChicks")==1)
players.PlayerRemoving:fire(caveRunner)
local returningCaveCollector=join(15)
assert(returningCaveCollector:GetAttribute("StoredChickCount")==1 and returningCaveCollector:GetAttribute("ObsidianChicks")==1)
assert(returningCaveCollector:GetAttribute("MeadowChicks")==0 and returningCaveCollector:GetAttribute("SpeckledChicks")==0)
print("PASS codex counts remain distinct and follow stored and rejoined collections")
