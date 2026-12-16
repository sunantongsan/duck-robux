local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local StoreService=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Rules=require(ReplicatedStorage:WaitForChild("Rules"))
local remote=ReplicatedStorage:WaitForChild("DuckCommand")
local sessions={}
local loading={}
local store
if not RunService:IsStudio() and game.GameId~=0 then
    store=StoreService:GetDataStore("NovaDuckBase_v1")
end
Players.CharacterAutoLoads=false
local serverId=HttpService:GenerateGUID(false)
local function send(p,s,message,ack)
    if p.Parent==Players then remote:FireClient(p,s.base,s.raid or false,message or "",os.time(),ack) end
end
local function persist(p,s,release)
    if not store then return true end
    while s.writing do task.wait() end
    s.writing=true
    local snapshot=HttpService:JSONDecode(HttpService:JSONEncode(s.base))
    local ok,saved=pcall(function()
        return store:UpdateAsync(tostring(p.UserId),function(old)
            if not old or old.owner~=serverId then return nil end
            return {base=snapshot,owner=release and "" or serverId,untilTime=os.time()+120}
        end)
    end)
    s.writing=false
    if ok and saved then s.lastSave=os.time() return true end
    return false
end
local function open(p)
    if loading[p] or sessions[p] then return end
    loading[p]=true
    local now=os.time()
    local base=Rules.new(now)
    if store then
        local ok,envelope=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old)
                if old and old.owner~="" and old.owner~=serverId and old.untilTime>now then return nil end
                return {base=old and old.base or base,owner=serverId,untilTime=now+120}
            end)
        end)
        if not ok or not envelope then
            loading[p]=nil
            p:Kick("เปิดข้อมูลฐานไม่ได้ กรุณาเข้าใหม่อีกครั้ง")
            return
        end
        base=envelope.base
    end
    Rules.collect(base,now)
    local s={base=base,lastSave=now,lastCommand=os.clock(),commandBudget=5}
    loading[p]=nil
    if p.Parent~=Players then persist(p,s,true) return end
    sessions[p]=s
    send(p,s)
end
local function close(p)
    local s=sessions[p]
    if not s then return end
    sessions[p]=nil
    s.closing=true
    for attempt=1,3 do
        if persist(p,s,true) then return end
        task.wait(attempt)
    end
    warn("Could not release base save",p.UserId)
end
Players.PlayerAdded:Connect(open)
Players.PlayerRemoving:Connect(close)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(open,p) end
game:BindToClose(function()
    local left=0
    for p in pairs(sessions) do
        left=left+1
        task.spawn(function() close(p) left=left-1 end)
    end
    while left>0 do task.wait() end
end)
local function index(i)
    return type(i)=="number" and i>=1 and i<=100 and i%1==0
end
remote.OnServerEvent:Connect(function(p,action,a,b,c,ack)
    local s=sessions[p]
    if not s or s.closing or type(action)~="string" then return end
    local clock=os.clock()
    s.commandBudget=math.min(5,s.commandBudget+(clock-s.lastCommand)*8)
    s.lastCommand=clock
    if type(ack)~="number" then ack=nil end
    if s.commandBudget<1 then
        if clock>=(s.nextBusyNotice or 0) then
            s.nextBusyNotice=clock+.3
            send(p,s,"แตะเร็วเกินไป ลองอีกครั้ง",ack)
        end
        return
    end
    s.commandBudget=s.commandBudget-1
    local now=os.time()
    Rules.collect(s.base,now)
    local ok,message
    if action=="sync" then
        send(p,s,nil,ack)
        return
    elseif s.raid then
        if action=="focus" and index(a) then Rules.focus(s.raid,a) end
        if action=="deploy" then Rules.deploy(s.raid,a,b,now) end
        if action=="retreat" then s.raid.waiting=false s.raid.ends=now end
    elseif action=="guideDemo" and Rules.lesson(s.base)=="demo" then
        s.base.guideDemoSeen=true
    elseif action=="guideTrain" then
        Rules.recruit(s.base)
    elseif action=="replayGuide" then
        Rules.replayGuide(s.base)
    elseif action=="skipGuide" then
        Rules.endGuide(s.base)
    elseif action=="build" and type(a)=="string" then
        ok,message=Rules.build(s.base,a,b,c)
    elseif action=="move" and index(a) then
        ok,message=Rules.move(s.base,a,b,c)
    elseif action=="upgrade" and index(a) then
        ok,message=Rules.upgrade(s.base,a)
    elseif action=="troop" then
        ok,message=Rules.upTroop(s.base)
    elseif action=="raid" then
        s.raid,message=Rules.start(s.base,now)
    end
    send(p,s,message,ack)
end)
task.spawn(function()
    while true do
        task.wait(1)
        local now=os.time()
        for p,s in pairs(sessions) do
            Rules.collect(s.base,now)
            local message=""
            if s.raid and Rules.step(s.raid,now) then
                local stars=s.raid.stars
                local gems=Rules.finish(s.base,s.raid)
                if stars>0 then Rules.endGuide(s.base) end
                message=string.format("จบศึก  ★ %d/5   •   +%d เพชร",stars,gems)
                s.raid=nil
            end
            if s.raid or message~="" or now<=s.base.readyAt+1 or now>=(s.nextHomeSync or 0) then
                send(p,s,message)
                s.nextHomeSync=now+5
            end
            if store and not s.writing and now-s.lastSave>=35 and now>=(s.retryAt or 0) then
                s.retryAt=now+8
                task.spawn(function()
                    if not persist(p,s,false) and not s.closing and os.time()-s.lastSave>=95 then
                        p:Kick("การเชื่อมต่อข้อมูลฐานขาดหาย กรุณาเข้าใหม่")
                    end
                end)
            end
        end
    end
end)
