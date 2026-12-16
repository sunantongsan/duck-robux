local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local StoreService=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Rules=require(ReplicatedStorage:WaitForChild("Rules"))
local Battle=require(ReplicatedStorage:WaitForChild("Battle"))
local remote=ReplicatedStorage:WaitForChild("DuckCommand")
local sessions={}
local loading={}
local store,legacyStore,baseIndex
if not RunService:IsStudio() and game.GameId~=0 then
    baseIndex=StoreService:GetOrderedDataStore("NovaDuckRaidBases_v1")
    legacyStore=StoreService:GetDataStore("NovaDuckBase_v1")
    store=StoreService:GetDataStore("NovaDuckBase_v2")
end
Players.CharacterAutoLoads=false
local serverId=HttpService:GenerateGUID(false)
local function send(p,s,message,ack,ok)
    if p.Parent~=Players then return end
    local r=s.raid
    local public=r and {stage=r.stage,opponent=r.opponent,scouting=r.scouting,targets=r.targets,units=r.units,cats=r.cats,shots=r.shots,time=r.time,started=r.started,stars=r.stars,pct=r.pct}
    remote:FireClient(p,s.base,public or false,message or "",os.time(),ack,ok)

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
    if ok and saved then
        s.lastSave=os.time()
        if baseIndex and not s.indexed then
            s.indexed=true
            task.spawn(function()
                local indexed=pcall(function() baseIndex:SetAsync(tostring(p.UserId),os.time()) end)
                if not indexed then s.indexed=nil end
            end)
        end
        return true
    end
    return false
end
local function open(p)
    if loading[p] or sessions[p] then return end
    loading[p]=true
    local now=os.time()
    local base=Rules.new(now)
    if store then
        -- Older public servers still know the 6x6 schema. Keep their writes separate.
        local key=tostring(p.UserId)
        local readable,existing=pcall(function() return store:GetAsync(key) end)
        if readable and not existing then
            local legacy
            readable,legacy=pcall(function() return legacyStore:GetAsync(key) end)
            if readable and legacy and legacy.base then
                if legacy.owner and legacy.owner~="" and (legacy.untilTime or 0)>now then
                    loading[p]=nil
                    p:Kick("ฐานเดิมกำลังบันทึก กรุณาเข้าเกมอีกครั้ง")
                    return
                end
                base=Rules.migrate(legacy.base,now)
            end
        end
        if not readable then
            loading[p]=nil
            p:Kick("โหลดฐานเดิมไม่ได้ กรุณาเข้าเกมอีกครั้ง")
            return
        end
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
    base=Rules.migrate(base,now)
    base.baseName=p.DisplayName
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
local function findOpponent(p,s)
    if s.searching then return end
    if os.clock()<(s.nextSearch or 0) then return end
    s.searching=true
    s.nextSearch=os.clock()+3
    local options={}
    for player,session in pairs(sessions) do
        if player~=p then table.insert(options,{id=player.UserId,name=player.DisplayName,base=session.base}) end
    end
    if #options==0 and baseIndex then
        local ok,pages=pcall(function() return baseIndex:GetSortedAsync(false,30) end)
        if ok then
            for _,entry in ipairs(pages:GetCurrentPage()) do
                local id=tonumber(entry.key)
                if id and id~=p.UserId then table.insert(options,{id=id}) end
            end
        end
    end
    local result
    if #options>0 then
        s.searchNumber=(s.searchNumber or 0)+1
        local opt=options[(s.searchNumber-1)%#options+1]
        local base=opt.base
        if not base then
            local ok,value=pcall(function() return store:GetAsync(tostring(opt.id)) end)
            if ok and value and value.base and value.base.version==2 then base=value.base end
        end
        if base then
            local name=opt.name or base.baseName or "ฐานเป็ด"
            result={id=opt.id,name=name,buildings=base.buildings,honey=base.honey,veggie=base.veggie,syrup=base.syrup}
        end
    end
    s.searching=false
    if sessions[p]~=s or (s.raid and not s.raid.scouting) then return end
    if result then s.raid=Battle.start(s.base,1,result) end
    send(p,s,result and "" or "ยังไม่พบฐานผู้เล่นอื่น ลองบุกฐานแมวก่อนได้")
end
local function index(i)
    return type(i)=="number" and i>=1 and i<=512 and i%1==0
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
    elseif action=="scout" and (not s.raid or s.raid.scouting) then
        task.spawn(findOpponent,p,s)
    elseif s.raid then
        if action=="attackPlayer" and s.raid.scouting then
            if Rules.housing(s.base)>0 then s.raid.scouting=nil else message="ฝึกเป็ดก่อนเริ่มบุก" end
        end
        if action=="deploy" and type(a)=="string" then ok,message=Battle.deploy(s.base,s.raid,a,b,c) end
        if action=="retreat" then message=Battle.finish(s.base,s.raid) s.raid=nil end
    elseif action=="skipGuide" then s.base.guideDone=true
    elseif action=="replayGuide" then s.base.guideDone=false s.base.trained=false
    elseif action=="build" and type(a)=="string" then ok,message=Rules.build(s.base,a,b,c,now)
    elseif action=="move" and index(a) then ok,message=Rules.move(s.base,a,b,c)
    elseif action=="upgrade" and index(a) then ok,message=Rules.upgrade(s.base,a,now)
    elseif action=="train" and type(a)=="string" then ok,message=Rules.train(s.base,a)
    elseif action=="raid" then s.raid,message=Battle.start(s.base,a) ok=s.raid~=nil
    end
    send(p,s,message,ack,ok)
end)
task.spawn(function()
    while true do
        local dt=task.wait(.15)
        local now=os.time()
        for p,s in pairs(sessions) do
            if now>s.base.lastTick then Rules.collect(s.base,now) end
            local message=""
            if s.raid and Battle.step(s.base,s.raid,math.min(dt,.5)) then
                message=Battle.finish(s.base,s.raid)
                s.raid=nil
            end
            if message~="" or os.clock()>=(s.nextSync or 0) then
                send(p,s,message)
                if s.raid then s.raid.shots={} end
                s.nextSync=os.clock()+(s.raid and .30 or 1)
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
