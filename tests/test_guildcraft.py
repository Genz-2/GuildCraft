"""Lua 5.1 behavior checks. Test dependency: lupa (not needed by the addon)."""
from pathlib import Path
import sys
import unittest
import json
import subprocess
from functools import lru_cache

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parents[2] / '.guildcraft-test-runtime'))
from lupa.lua51 import LuaRuntime

MOCK = r'''
clock=0; epoch=1800000000; player='Alice'; guild='Test Guild'; linked=false; combat=false
activeLink=nil; linkedOwner=nil; openedLinks={}; closeCount=0
sent={}; prints={}; frames={}; whispers={}; chatlinks={}; completeRoster=true
local methods={}
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:GetScript(k) return self.scripts[k] end
function methods:RegisterEvent(e)
 assert(e~='GET_ITEM_INFO_RECEIVED','This event does not exist in original 3.3.5')
 self.events[e]=true
end
function methods:SetSize(w,h) self.width=w; self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width or 500 end
function methods:GetHeight() return self.height or 500 end
function methods:GetParent() return self.parent end
function methods:SetParent(parent) self.parent=parent end
function methods:GetFrameLevel() return 1 end
function methods:GetEffectiveScale() return 1 end
function methods:GetCenter() return 100,100 end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() self.point=nil end
function methods:SetText(t) self.textValue=tostring(t or '') end
function methods:GetText() return self.textValue or '' end
function methods:SetChecked(value) self.checked=value and true or false end
function methods:GetChecked() return self.checked end
function methods:SetMinMaxValues(low,high) self.minimum,self.maximum=low,high end
function methods:SetValueStep(step) self.step=step end
function methods:SetValue(value)
 value=math.max(self.minimum or value,math.min(self.maximum or value,value))
 local old=self.value; self.value=value
 if old~=value and self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end
end
function methods:GetValue() return self.value or 0 end
function methods:Enable() self.disabled=false end
function methods:Disable() self.disabled=true end
function methods:Show() local old=self.shown; self.shown=true; if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:SetTexture(t) self.texture=t end
function methods:GetStringHeight() return math.max(12,math.ceil(#self:GetText()/60)*12) end
function methods:SetVerticalScroll(n) self.scroll=n end
function methods:SetScrollChild(c) self.child=c end
function methods:SetOwner(o) self.owner=o end
function methods:IsOwned(o) return self.owner==o end
function methods:SetHyperlink(l) self.link=l end
function methods:AddLine(t) self.lines=self.lines or {}; self.lines[#self.lines+1]=t end
function methods:ClearLines() self.lines={} end
local function noOp() end
for _,name in ipairs({'SetBackdrop','SetBackdropColor','SetBackdropBorderColor','SetFont','SetFontObject','SetTextColor',
 'SetJustifyH','SetTexCoord','SetAlpha','SetScale','SetFrameStrata','SetClampedToScreen','EnableMouse','EnableMouseWheel',
 'SetMovable','RegisterForDrag','StartMoving','StopMovingOrSizing','SetTextInsets','SetAutoFocus','SetMaxLetters',
 'ClearFocus','SetFocus','HighlightText','SetWordWrap','SetNonSpaceWrap','SetFrameLevel','RegisterForClicks','SetJustifyV','SetOrientation'}) do methods[name]=noOp end
function CreateFrame(kind,name,parent,template)
 local f=setmetatable({kind=kind,name=name,parent=parent,template=template,scripts={},events={},shown=true},{__index=methods})
 frames[#frames+1]=f; if name then _G[name]=f end; return f
end
function methods:CreateFontString() return CreateFrame('FontString',nil,self) end
function methods:CreateTexture() return CreateFrame('Texture',nil,self) end
function methods:SetHighlightTexture(t) self.highlight=self:CreateTexture(); self.highlight:SetTexture(t) end
function methods:GetHighlightTexture() return self.highlight end
function methods:SetThumbTexture(t) self.thumb=self:CreateTexture(); self.thumb:SetTexture(t) end
function methods:GetThumbTexture() return self.thumb end
UIParent=CreateFrame('Frame'); UIParent:SetSize(1920,1080)
Minimap=CreateFrame('Frame','Minimap',UIParent); Minimap:SetSize(140,140)
function GetCursorPosition() return 180,100 end
function GetMouseFocus() return mouseFocus end
function IsMouseButtonDown() return mouseDown end
function MouseIsOver(frame) return mouseOver==frame end
GameTooltip=CreateFrame('GameTooltip')
GameFontHighlightSmall={}; UISpecialFrames={}; SlashCmdList={}; RAID_CLASS_COLORS={MAGE={r=.4,g=.7,b=1}}
DEFAULT_CHAT_FRAME={AddMessage=function(_,t) prints[#prints+1]=t end}
function UnitName() return player end
function GetRealmName() return 'Epoch' end
function GetGuildInfo() return guild end
function GuildRoster() end
function GetTime() return clock end
function time() return epoch end
function date(format,t) return os.date(format,t) end
roster={{'Alice',true},{'Bob',true},{'Carol',true},{'Dave',true},{'Eve',true},{'Offline',false}}
function GetNumGuildMembers() return #roster end
function GetGuildRosterInfo(i) local r=roster[i]; return r[1],nil,nil,nil,nil,nil,nil,nil,r[2],nil,'MAGE' end
function GetGuildRosterShowOffline() return completeRoster end
function SetGuildRosterShowOffline(v) completeRoster=v end
function SendAddonMessage(p,m,c,t) sent[#sent+1]={p,m,c,t} end
function ChatFrame_SendTell(who) whispers[#whispers+1]=who end
function ChatEdit_InsertLink(link) chatlinks[#chatlinks+1]=link end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function InCombatLockdown() return combat end
repeatCount=1; casting=false; channeling=false
function GetTradeskillRepeatCount() return repeatCount end
function UnitCastingInfo() return casting and 'Crafting' or nil end
function UnitChannelInfo() return channeling and 'Channeling' or nil end
function GetTradeSkillListLink() return activeLink end
function hooksecurefunc(target, name, callback)
 if type(target)=='string' then callback,name,target=name,target,_G end
 local original=target[name]
 target[name]=function(...) local result={original(...)}; callback(...); return unpack(result) end
end
function SetItemRef(raw)
 if raw:match('^trade:') then
  openedLinks[#openedLinks+1]=raw; activeLink=raw; linked=true
  local guid=raw:match('^trade:%d+:%d+:%d+:([^:]+):')
  linkedOwner=({['D4']='Dave',['E5']='Eve'})[guid]
  GuildCraft.tradeOpen=true
 end
end
function CloseTradeSkill() closeCount=closeCount+1; linked=false; activeLink=nil; GuildCraft.tradeOpen=false end
filterName=''; slotFilter=0; classFilter=0; minLevel=0; maxLevel=0; makeable=nil
function GetTradeSkillItemNameFilter() return filterName end
function SetTradeSkillItemNameFilter(v) filterName=v end
function GetTradeSkillItemLevelFilter() return minLevel,maxLevel end
function SetTradeSkillItemLevelFilter(a,b) minLevel=a; maxLevel=b end
function GetTradeSkillInvSlots() return 'Chest' end
function GetTradeSkillSubClasses() return 'Potions' end
function GetTradeSkillInvSlotFilter(i) return i==slotFilter end
function GetTradeSkillSubClassFilter(i) return i==classFilter end
function SetTradeSkillInvSlotFilter(i) slotFilter=i end
function SetTradeSkillSubClassFilter(i) classFilter=i end
function TradeSkillOnlyShowMakeable(v) makeable=v end
function ExpandTradeSkillSubClass() expanded=true end
function GetItemInfo(id) if id and id>0 then return 'Item '..id,'|cffffffff|Hitem:'..id..'|h[Item '..id..']|h|r',1 end end
function GetItemCount(id) return 7 end
function GetItemQualityColor(q) return 1,1,1 end
function GetSpellInfo(id) if id==2259 then return 'Alchemy',nil,'alchemy-icon' elseif id==7411 then return 'Enchanting',nil,'enchant-icon' elseif id==2575 then return 'Mining' elseif id==2656 then return 'Smelting' end end
skillLines={{'Professions',true,true,0},{'Alchemy',false,true,300}}
function GetNumSkillLines() return #skillLines end
function GetSkillLineInfo(i) return unpack(skillLines[i]) end
recipes={
 {name='Potions',kind='header'},
 {name='Custom Potion % ~ ^',kind='optimal',spell=900001,item=900002,reagents={{id=765,name='Silverleaf',count=2}}},
 {name='Lesser Potion',kind='easy',spell=2330,item=118,reagents={{id=2447,name='Peacebloom',count=1}}}
}
profession='Alchemy'
function IsTradeSkillLinked() return linked,linkedOwner end
function GetTradeSkillLine() return profession,300,300 end
function GetNumTradeSkills() return #recipes end
function GetTradeSkillInfo(i) return recipes[i].name,recipes[i].kind,1,expanded end
function GetTradeSkillRecipeLink(i) local r=recipes[i]; return r.spell and ('|Henchant:'..r.spell..'|h['..r.name..']|h') end
function GetTradeSkillItemLink(i) local r=recipes[i]; return r.item and ('item:'..r.item) end
function GetTradeSkillNumMade() return 1,2 end
function GetTradeSkillIcon() return 'Interface\\Icons\\INV_Potion_01' end
function GetTradeSkillDescription() return 'A custom recipe, including % ~ ^ characters.' end
function GetTradeSkillNumReagents(i) return #(recipes[i].reagents or {}) end
function GetTradeSkillReagentInfo(i,j) local r=recipes[i].reagents[j]; if uncached then return nil end; return r.name,'icon',r.count,7 end
function GetTradeSkillReagentItemLink(i,j) if uncached then return nil end; return 'item:'..recipes[i].reagents[j].id end
'''


CODEX_FIXTURE = r'''
-- Synthetic integration fixtures, not data copied from TMPZ-LootCodex.
codexLoads=0
LootCodex={EnsureData=function() codexLoads=codexLoads+1; return true end}
LootCodexData={items={},enum={subclass={'Potions','Metal'}}}
local function Item(id,name,flags)
    LootCodexData.items[id]={name,1,1,1,1,1,0,'INV_Misc_QuestionMark',{},'',flags or 0}
end
Item(118,'Synthetic Known Brew'); Item(900002,'Synthetic Known Tonic')
Item(500101,'Synthetic Missing Potion'); Item(500102,'Synthetic Hidden Potion',2)
Item(600101,'Synthetic Steel'); Item(700101,'Synthetic Mining Product')
Item(800101,'Synthetic Recipe Scroll'); Item(500001,'Synthetic Leaf')
LootCodexSources={craft={
    [118]={{'Alchemy',1,0,'500001:1'}},
    [900002]={{'Alchemy',1,0,'500001:1'}},
    [500101]={{'Alchemy',200,800101,'500001:2'},{'Alchemy',150,800101,'500001:2'}},
    [500102]={{'Alchemy',1,0,''}},
    [600101]={{'Blacksmithing',100,0,'500001:1'}},
    [700101]={{'Mining',1,0,''}},
},enchant={{600201,'Synthetic Ward','A synthetic effect',100,0,'500001:3',125,150}}}
function PrepareCatalogue()
    GuildCraft:EnsureRecipeCatalogue()
    for i=1,1000 do
        clock=clock+.1; GuildCraft:CatalogueTick(clock)
        if not GuildCraft.catalogueJob then break end
    end
    assert(GuildCraft.recipeCatalogue, GuildCraft.catalogueError)
end
'''

ITEMREF_FIXTURE = r'''
-- FrameXML's SetItemRef shows ItemRefTooltip before SetHyperlink handles the link.
ItemRefTooltip=CreateFrame('GameTooltip','ItemRefTooltip'); ItemRefTooltip:Hide()
local open=SetItemRef
function SetItemRef(raw,...)
    ItemRefTooltip:Show(); ItemRefTooltip:SetHyperlink(raw)
    open(raw,...)
end
'''


@lru_cache(maxsize=None)
def legacy_source(name, tag='v0.5.3'):
    return subprocess.check_output(['git', '-C', str(ROOT), 'show', tag + ':' + name]).decode('utf-8-sig')


def client(name='Alice', scan=False, before_login=None, legacy=False, auto_links=False):
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.execute(MOCK)
    runtime.globals().player = name
    read = (lambda name: legacy_source(name, legacy if isinstance(legacy, str) else 'v0.5.3')) if legacy else lambda name: (ROOT / name).read_text(encoding='utf-8')
    for source in read('GuildCraft.toc').splitlines():
        if source.endswith('.lua'):
            runtime.execute(read(source), name=source)
    if before_login:
        runtime.execute(before_login)
    runtime.execute('GuildCraft:Initialize(); GuildCraft:UpdateRoster()')
    if auto_links:
        runtime.execute('GuildCraft.db.autoLinks=true')
    if scan:
        runtime.execute('GuildCraft.tradeOpen=true; GuildCraft:Scan()')
    return runtime


def network(clients, steps=140, start=0, drop=None):
    packets = []
    for tick in range(start, start + steps):
        for lua in clients.values():
            lua.globals().clock = tick * 0.5
        for who, lua in clients.items():
            lua.execute('GuildCraft:SyncTick(clock,0.5)')
            sent = lua.globals().sent
            for i in range(1, len(sent) + 1):
                row = sent[i]
                prefix, message, channel, target = row[1], row[2], row[3], row[4]
                assert len(prefix.encode()) + len(message.encode()) <= 254
                assert '\n' not in message and '\x00' not in message
                packets.append((who, message))
                for recipient, receiver in clients.items():
                    if recipient == who or (channel == 'WHISPER' and target != recipient):
                        continue
                    if drop and drop(who, recipient, message):
                        continue
                    receiver.globals().GuildCraft.Receive(receiver.globals().GuildCraft, prefix, message, channel, who)
            lua.execute('sent={}')
    return packets


def relog(lua, before_login=None):
    """Reload code while preserving SavedVariables, as a later login does."""
    for line in (ROOT / 'GuildCraft.toc').read_text(encoding='utf-8').splitlines():
        if line.endswith('.lua'):
            lua.execute((ROOT / line).read_text(encoding='utf-8'), name=line)
    if before_login:
        lua.execute(before_login)
    lua.execute('GuildCraft:Initialize(); GuildCraft:UpdateRoster()')


class GuildCraftTests(unittest.TestCase):
    def test_all_recipes_search_keeps_professions_and_filters_separate(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local prof=g:Copy(g.character.professions['2259'])
        prof.name='Enchanting'
        g:PublishProfession('Bob','7411',prof,'link',{observedAt=epoch})
        g:PublishProfession('Stranger','7411',prof,'link',{observedAt=epoch})
        local _,list=g:GetCatalogue('all','',false,false); assert(#list==4)
        assert(list[1].key~=list[2].key,'recipe IDs in different professions must stay separate')
        _,list=g:GetCatalogue('all','Enchanting Lesser Bob',false,false)
        assert(#list==1 and list[1].profKey=='7411' and not g:KnowsEntry(list[1]))
        _,list=g:GetCatalogue('all','Lesser Alice',false,false)
        assert(#list==1 and g:KnowsEntry(list[1]))
        g.roster.Bob.online=false
        _,list=g:GetCatalogue('all','',true,false); assert(#list==2)
        _,list=g:GetCatalogue('all','',false,true); assert(#list==2)
        g:Toggle(); g.window.allButton.scripts.OnClick()
        assert(not g.showSummary and g.selectedProf=='all' and #g.recipeList==4)
        assert(g.window.professionTitle:GetText()=='All recipes')
        g.query='Enchanting Lesser'; g:RefreshUI(); assert(#g.recipeList==1)
        g:SelectProfession('2259'); assert(#g.recipeList==0,'profession scope must still work')
        assert(not LootCodex and not g.recipeCatalogue,'global search must work without the optional addon')
        ''')

    def test_missing_catalogue_views_use_scanned_knowledge_and_never_publish_catalogue(self):
        lua = client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('PrepareCatalogue()')
        lua.execute('''
        local g=GuildCraft; local before=g:Encode(g.character.professions['2259']); local count=g:Count(g.records)
        local _,mine=g:GetBrowseCatalogue('all','',true,true,'missingMe')
        assert(#mine==1 and mine[1].recipe.itemID==500101,'only scanned own professions are eligible')
        assert(mine[1].recipe.requiredSkill==150 and #mine[1].recipe.reagents==1)
        local _,guild=g:GetBrowseCatalogue('all','',false,false,'missingGuild')
        assert(#guild==3,'unknown crafts and enchants are missing; hidden and unsupported catalogue items are excluded')
        local prof={name='Alchemy',rank=200,maxRank=300,scanned=epoch,recipes={
            s50001={name='Synthetic Missing Potion',spellID=50001,itemID=500101,category='Potions',reagents={}}
        }}
        g:PublishProfession('Bob','2259',prof,'link',{observedAt=epoch})
        _,mine=g:GetBrowseCatalogue('2259','Bob',false,false,'missingMe')
        assert(#mine==1 and #mine[1].crafters==1 and mine[1].crafters[1].name=='Bob')
        g:SetMemberHidden('Bob',true)
        _,guild=g:GetBrowseCatalogue('2259','',true,true,'missingGuild')
        assert(#guild==0,'hiding or offline filtering must not make known guild recipes appear missing')
        g.verifiedMembers.Bob=nil
        _,guild=g:GetBrowseCatalogue('2259','',false,false,'missingGuild'); assert(#guild==1)
        local _,notScanned,note=g:GetBrowseCatalogue('2018','',false,false,'missingMe')
        assert(#notScanned==0 and note:find('Open your own profession',1,true))
        g:Toggle(); g:SelectProfession('all'); g:SetRecipeView('missingMe')
        assert(g.window.mine.disabled and g.window.online.disabled and #g.recipeList==1)
        assert(g.window.detail.description:GetText():find('TMPZ-LootCodex by Thempz',1,true))
        g:SetRecipeView('missingGuild'); assert(#g.recipeList==3)
        assert(g.window.detail.materialNote:GetText()~='')
        g:SetRecipeView('known'); assert(not g.window.mine.disabled and not g.window.online.disabled)
        assert(g:Encode(g.character.professions['2259'])==before)
        assert(g:Count(g.records)==count+1 and not g.db.recipeCatalogue and not g.store.recipeCatalogue)
        assert(LootCodexSources.craft[500101][1][2]==200,'provider data must stay unchanged')
        ''')

    def test_missing_catalogue_unavailable_and_combat_do_not_break_browsing(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; g:Toggle(); g:SelectProfession('all'); g:SetRecipeView('missingMe')
        assert(g.recipeView=='missingMe' and g.window.cataloguePanel:IsShown())
        assert(g.window.cataloguePanel.status:GetText():find('TMPZ',1,true))
        g.window.knownTab.scripts.OnClick()
        assert(g.recipeView=='known' and #g.recipeList==2 and not g.window.cataloguePanel:IsShown())
        ''')
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft; combat=true; g:SetRecipeView('missingGuild')
        clock=1; g:CatalogueTick(clock); g:RefreshUI()
        assert(g.recipeView=='missingGuild' and codexLoads==0 and g.window.cataloguePanel:IsShown())
        assert(g.window.cataloguePanel.status:GetText():find('combat',1,true))
        combat=false; LootCodexData=nil; LoadAddOn=function() error('unavailable provider') end
        g:CatalogueTick(clock); g:RefreshUI(); assert(g.catalogueError and not g.catalogueJob)
        g:SetRecipeView('known'); assert(#g.recipeList==2 and not g.window.allButton.disabled)
        ''')
        lua.execute(CODEX_FIXTURE)
        lua.execute("GuildCraft:SetRecipeView('missingGuild'); PrepareCatalogue(); GuildCraft:RefreshUI(); assert(not GuildCraft.window.cataloguePanel:IsShown())")

    def test_catalogue_staged_loading_tabs_summary_and_retry(self):
        lua = client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        for id=1000001,1000100 do
            LootCodexSources.craft[id]={{'Alchemy',100,0,''}}
            LootCodexData.items[id]={'Synthetic '..id,1,1,1,1,1,0,'icon',{},'',0}
        end
        local g=GuildCraft; g:Toggle(); local w=g.window
        assert(g.showSummary and w.knownTab.selection:IsShown())
        w.missingTab.scripts.OnClick()
        assert(g.showSummary and g.recipeView=='missingGuild' and codexLoads==0)
        assert(w.cataloguePanel:IsShown() and w.allButton.disabled)
        clock=.2; g.events.scripts.OnUpdate(g.events,.2)
        assert(codexLoads==0 and not g.recipeCatalogue and g.catalogueJob.phase=='build','loaded raw data does not require LootCodex search indexes')
        clock=.4; g.events.scripts.OnUpdate(g.events,.2)
        assert(not g.recipeCatalogue and w.cataloguePanel.status:GetText():find('%%'))
        PrepareCatalogue(); g:RefreshUI()
        assert(not w.cataloguePanel:IsShown() and not w.allButton.disabled and codexLoads==0)
        assert(w.summaryPanel.title:GetText()=='Missing for guild')
        assert(w.summaryPanel.totals:GetText():find('103 not recorded',1,true))
        w.missingMe.scripts.OnClick()
        assert(w.summaryPanel.title:GetText()=='Missing for me')
        assert(w.summaryPanel.totals:GetText():find('101 not recorded',1,true))
        w.allButton.scripts.OnClick(); assert(#g.recipeList==101)
        w.knownTab.scripts.OnClick(); assert(#g.recipeList==2)
        w.missingTab.scripts.OnClick(); assert(g.recipeView=='missingMe' and #g.recipeList==101)
        for _, row in ipairs(w.profRows) do assert(-row.point[3]+row.height<466,'profession buttons fit above Characters') end
        ''')

    def test_specializations_detect_refresh_clear_and_keep_recipe_wire_unchanged(self):
        lua=client(scan=True,before_login="knownSpecs={[10660]=true}; IsSpellKnown=function(id) return knownSpecs[id] end")
        lua.execute('''
        local g=GuildCraft
        local wire=g:RecordWire(g:RecordID('Alice','2259','Alice'))
        assert(g:ProfessionLabel('Alice','2108',{name='Leatherworking'})=='Leatherworking (Tribal)')
        knownSpecs={[10658]=true,[9787]=true,[17041]=true,[20222]=true,[28675]=true,[26798]=true}
        g.events.scripts.OnEvent(g.events,'SPELLS_CHANGED');clock=2;g:SpecializationTick(clock)
        assert(g:ProfessionLabel('Alice','2108',{name='Leatherworking'})=='Leatherworking (Elemental)')
        assert(g:ProfessionLabel('Alice','2018',{name='Blacksmithing'})=='Blacksmithing (Master Axesmith)')
        assert(g:ProfessionLabel('Alice','4036',{name='Engineering'})=='Engineering (Goblin)')
        assert(g:ProfessionLabel('Alice','2259',{name='Alchemy'})=='Alchemy (Potion)')
        assert(g:ProfessionLabel('Alice','3908',{name='Tailoring'})=='Tailoring (Mooncloth)')
        assert(g:ProfessionLabel('Alice','7411',{name='Enchanting'})=='Enchanting')
        local report=g:SpecializationReport('Alice');local controls=#g.controls
        g:RefreshOwnSpecializations();assert(g:SpecializationReport('Alice')==report and #g.controls==controls)
        assert(g:RecordWire(g:RecordID('Alice','2259','Alice'))==wire,'specialization changes do not retransmit profession recipes')
        IsSpellKnown=function() error('temporarily unavailable') end
        g:RefreshOwnSpecializations();assert(g:SpecializationReport('Alice')==report)
        IsSpellKnown=function() return false end;g:RefreshOwnSpecializations()
        assert(g:SpecializationReport('Alice').data=='' and g:SpecializationReport('Alice').stamp>report.stamp)
        assert(g:ProfessionLabel('Alice','2108',{name='Leatherworking'})=='Leatherworking')
        assert(g:RecordWire(g:RecordID('Alice','2259','Alice'))==wire)
        -- 3.3.5 spellbook fallback, without assigning the local player's spec to linked owners.
        IsSpellKnown=nil
        GetNumSpellTabs=function() return 1 end
        GetSpellTabInfo=function() return 'General',nil,0,1 end
        local original=GetSpellInfo
        GetSpellInfo=function(id) if id==10660 then return 'Tribal Leatherworking' end;return original(id) end
        GetSpellName=function() return 'Tribal Leatherworking' end
        g:RefreshOwnSpecializations();assert(g:ProfessionSpecialization('Alice','2108')=='Tribal')
        assert(not g:SpecializationReport('Dave'))
        ''')

    def test_specialization_labels_search_character_crafters_personal_views_and_export(self):
        lua=client(scan=True,before_login="IsSpellKnown=function(id) return id==10660 end")
        lua.execute('''
        local g=GuildCraft;local prof=g:Copy(g.character.professions['2259']);prof.name='Leatherworking'
        g.character.professions['2108']=prof
        g:PublishProfession('Alice','2108',prof,'self')
        local wire=g:Encode(prof)
        local chars=g:GetCharacterList('tribal')
        assert(#chars==1 and chars[1].professions:find('Leatherworking (Tribal)',1,true))
        local _,list=g:GetCatalogue('2108','tribal',false,false)
        assert(#list==2 and list[1].crafters[1].professionLabel=='Leatherworking (Tribal)')
        g:Toggle();g:SelectProfession('2108')
        local d=g.window.detail
        assert(d.crafterRows[1].profession:GetText()=='Leatherworking (Tribal)')
        assert(d.crafterRows[1].height==58 and d.crafterRows[1].meta.height==11)
        d.crafterRows[1].scripts.OnEnter(d.crafterRows[1])
        assert(table.concat(GameTooltip.lines,' '):find('Leatherworking (Tribal)',1,true))
        g.mineOnly=true;g:RefreshUI()
        assert(g.window.professionTitle:GetText()=='Leatherworking (Tribal)')
        g.mineOnly=false;g:RefreshUI();assert(g.window.professionTitle:GetText()=='Leatherworking','guild category must not inherit one member specialization')
        local snapshot=GuildCraftAPI.GetSnapshot();local found
        for _,p in ipairs(snapshot.members[1].professions) do if p.key=='2108' then found=p end end
        assert(found.name=='Leatherworking' and found.displayName=='Leatherworking (Tribal)' and found.specialization=='Tribal')
        assert(g:Encode(prof)==wire)
        g:PublishProfession('Bob','2108',prof,'link',{observedAt=epoch})
        g:StoreSpecializations('Bob',epoch,'10658',g:Hash('10658'))
        chars=g:GetCharacterList('elemental');assert(#chars==1 and chars[1].name=='Bob')
        g.verifiedMembers.Bob=nil;g:MemberState('Bob').inactive=true
        chars=g:GetCharacterList('elemental');assert(#chars==1,'archived character details retain their last reported spec')
        assert(not g:SpecializationReport('Bob'),'unverified archived reports must not be relayed')
        ''')

    def test_specialization_sync_offline_relay_clear_guild_scope_and_legacy_recipes(self):
        alice=client(scan=True,before_login="IsSpellKnown=function(id) return id==10660 end")
        bob=client('Bob')
        network({'Alice':alice,'Bob':bob},steps=180)
        bob.execute("assert(GuildCraft:ProfessionSpecialization('Alice','2108')=='Tribal')")
        carol=client('Carol')
        network({'Bob':bob,'Carol':carol},steps=180,start=200)
        carol.execute("assert(GuildCraft:ProfessionSpecialization('Alice','2108')=='Tribal')")
        alice.execute('IsSpellKnown=function() return false end;epoch=epoch+10;GuildCraft:RefreshOwnSpecializations()')
        network({'Alice':alice,'Bob':bob},steps=120,start=400)
        network({'Bob':bob,'Carol':carol},steps=350,start=550)
        carol.execute('''
        local g=GuildCraft;assert(g:SpecializationReport('Alice') and g:SpecializationReport('Alice').data=='')
        assert(not g:ProfessionSpecialization('Alice','2108'))
        g:AnnounceSpecializations();guild='Another Guild';g:UpdateContext();g:UpdateRoster()
        assert(not g.specializationIDs and not g:SpecializationReport('Alice'))
        guild='Test Guild';g:UpdateContext();g:UpdateRoster();assert(g:SpecializationReport('Alice').data=='')
        ''')
        old=client('Bob',scan=True,legacy='v0.10.0')
        alice.execute('epoch=epoch+10;IsSpellKnown=function(id) return id==10660 end;GuildCraft:RefreshOwnSpecializations()')
        network({'Alice':alice,'Bob':old},steps=300,start=950)
        old.execute("assert(GuildCraft.members.Alice.professions['2259'].name=='Alchemy' and not GuildCraft.store.specializations)")
        alice.execute("assert(GuildCraft.members.Bob.professions['2259'])")

    def test_specialization_packets_validation_and_manifest_bounds(self):
        lua=client()
        lua.execute('''
        local g=GuildCraft
        local function Receive(owner,stamp,data,who,channel,hash)
            g:Receive(g.prefix,g:Fields('SP',1,owner,stamp,data,hash or g:Hash(data)),channel or 'GUILD',who or owner)
        end
        Receive('Bob',epoch,'10660','Stranger');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch,'10660','Carol');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch+301,'10660');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch,'999999');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch,'10660,10660');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch,'10660',nil,nil,'1');assert(not g:SpecializationReport('Bob'))
        Receive('Bob',epoch,'10660');assert(g:ProfessionSpecialization('Bob','2108')=='Tribal')
        Receive('Bob',epoch-1,'10658');assert(g:ProfessionSpecialization('Bob','2108')=='Tribal')
        Receive('Bob',epoch+1,'10658','Carol','WHISPER');assert(g:ProfessionSpecialization('Bob','2108')=='Elemental')
        for i=1,40 do
            local name='Crafter'..i;g.verifiedMembers[name]=true
            g:StoreSpecializations(name,epoch,'10660',g:Hash('10660'))
        end
        g:AnnounceSpecializations();local count,packets=0,0
        while g.specializationIDs do
            local p=g:SpecializationManifestPacket()
            if p then
                assert(#p[1]+#g.prefix<=254)
                local f=g:ReadFields(p[1]);count=count+(#f-2)/3;packets=packets+1
            end
        end
        assert(count==41 and packets>1)
        ''')

    def test_recipe_sources_optional_and_known_missing_use_teaching_items_only(self):
        lua=client(scan=True)
        lua.execute('''
        local g=GuildCraft;g:Toggle();g:SelectProfession('2259')
        assert(g.window.detail.sources:GetText():find('Install TMPZ-LootCodex',1,true))
        assert(g.window.detail.materialTitle:IsShown() and g.window.detail.crafterTitle:IsShown())
        assert(not g.recipeSourceJob and not g.catalogueJob)
        ''')
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft;local calls={}
        local drop={kind='B',name='Synthetic Dragon',zone='Synthetic Cavern',chance=12.5}
        LootCodex.GetSources=function(id)
            assert(id==800101,'only the recipe item may be queried, never its crafted output')
            calls[#calls+1]=id
            return {drop,{kind='V',name='Synthetic Vendor',zone='Synthetic Village'},
                {kind='Q',name='Synthetic Quest',zone='Synthetic Hills',stock=true}}
        end
        LootCodex.DescribeSource=function(source)
            local prefix=source.kind=='V' and 'Vendor: ' or source.kind=='Q' and 'Quest: ' or ''
            return prefix..source.name..' / '..source.zone..(source.chance and ' / 12.5%' or '')..(source.stock and '*' or '')
        end
        function ShowSources(entry)
            g.selectedRecipe=entry.key;g:RefreshDetail(entry)
            for i=1,100 do clock=clock+.1;g:RecipeSourcesTick(clock);if not g.recipeSourceJob then break end end
            assert(not g.recipeSourceJob);g:RefreshDetail(entry)
        end
        local prof={name='Alchemy',rank=200,maxRank=300,scanned=epoch,recipes={
            s50001={name='Synthetic Missing Potion',spellID=50001,itemID=500101,category='Potions',reagents={}}
        }}
        g:PublishProfession('Bob','2259',prof,'link',{observedAt=epoch})
        local before=g:Encode(g.members.Bob.professions['2259']);local controls=#g.controls
        local _,known=g:GetCatalogue('2259','Synthetic Missing',false,false)
        assert(#known==1 and not known[1].recipe.recipeItemID)
        ShowSources(known[1])
        local body=g.window.detail.sources:GetText()
        assert(body:find('Drop: Synthetic Dragon',1,true) and body:find('Synthetic Cavern',1,true))
        assert(body:find('Vendor: Synthetic Vendor',1,true) and body:find('Quest: Synthetic Quest',1,true))
        assert(body:find('12.5%',1,true) and body:find('Epoch may differ',1,true))
        assert(g.window.detail.recipeButton.link:find('item:800101',1,true))
        assert(#calls==1 and not g.recipeCatalogue and codexLoads==0,'Known source lookup does not load the full catalogue')
        PrepareCatalogue();g:SetRecipeView('missingMe')
        local _,mine=g:GetBrowseCatalogue('2259','Synthetic Missing',false,false,'missingMe')
        assert(#mine==1 and mine[1].recipe==known[1].recipe,'personal missing may use a guild crafter recipe without catalogue metadata')
        ShowSources(mine[1]);assert(g.window.detail.sources:GetText()==body and #calls==1)
        assert(g:Encode(g.members.Bob.professions['2259'])==before and #g.controls==controls)
        assert(drop.name=='Synthetic Dragon' and drop.chance==12.5 and not drop.guildcraft)
        assert(g.window.detail.sourceCredit:GetText()=='Sources: TMPZ-LootCodex by Thempz')
        local d=g.window.detail
        assert(-d.materialTitle.point[3]>-d.sources.point[3]+d.sources:GetStringHeight())
        assert(d.crafterTitle:IsShown() and #d.crafterRows>0)
        ''')

    def test_recipe_sources_grouped_variants_enchants_trainers_and_unknowns(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft;local calls={}
        LootCodexSources.craft[500101]={{'Alchemy',100,800101,''},{'Alchemy',100,800102,''},
            {'Alchemy',100,800101,''},{'Tailoring',100,800103,''}}
        LootCodexSources.enchant={{600201,'Synthetic Ward','Effect',100,800104,''}}
        LootCodex.GetSources=function(id) calls[#calls+1]=id;return {{kind='U',name='Source '..id,zone='Zone',chance=1}} end
        -- The formatter is optional; the local fallback retains source kind/location/chance.
        local entry={profKey='2259',recipe={name='Output',itemID=500101,spellID=1}}
        local result=g:BuildRecipeSources(entry,function() end)
        assert(#calls==2 and calls[1]==800101 and calls[2]==800102)
        assert(result.text:find('Alternative recipe items',1,true) and result.text:find('Source 800102',1,true))
        assert(result.text:find('Zone',1,true) and result.text:find('1.00%',1,true))
        entry={profKey='7411',recipe={name='Enchant',spellID=600201,itemID=0}}
        result=g:BuildRecipeSources(entry,function() end)
        assert(calls[3]==800104 and result.recipeItemID==800104,'enchant spell IDs resolve to their formula item')
        entry={profKey='2259',recipe={name='Brew',itemID=118,spellID=2330}}
        result=g:BuildRecipeSources(entry,function() end)
        assert(not result.recipeItemID and result.text:find('not recorded',1,true))
        assert(not result.text:find('Trainer:',1,true),'zero recipe item is not proof of trainer availability')
        LootCodex.TrainerReq=function(prof,item) assert(prof=='Alchemy' and item==118);return 125 end
        result=g:BuildRecipeSources(entry,function() end)
        assert(result.text:find('Trainer: Alchemy (skill 125;',1,true) and #calls==3)
        LootCodex.TrainerReq=nil
        entry.recipe.itemID=999999;result=g:BuildRecipeSources(entry,function() end)
        assert(result.text:find('not recorded',1,true) and #calls==3)
        LootCodex.GetSources=function() return {} end
        entry.recipe.recipeItemID=800101;result=g:BuildRecipeSources(entry,function() end)
        assert(result.text:find('No source recorded for this recipe item',1,true))
        LootCodex.GetSources=function() error('provider unavailable') end
        result=g:BuildRecipeSources(entry,function() end)
        assert(result.text:find('Source lookup is currently unavailable',1,true))
        ''')

    def test_recipe_source_jobs_are_selected_only_batched_cached_and_refreshable(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft;local calls,formatted=0,0;local version='First'
        LootCodex.GetSources=function(id)
            assert(id==800101);calls=calls+1
            local list={};for i=1,100 do list[i]={kind='U',name=version..i,zone='Zone'} end;return list
        end
        LootCodex.DescribeSource=function(source) formatted=formatted+1;return source.name end
        local entry={key='synthetic',profKey='2259',recipe={name='Output',itemID=500101,spellID=1},crafters={}}
        g:Toggle();g:SelectProfession('2259');g:RefreshDetail(entry)
        assert(g.window.detail.sources:GetText()=='Loading recipe sources...' and calls==0)
        clock=.1;g:RecipeSourcesTick(clock);assert(calls==1 and formatted==32 and g.recipeSourceJob)
        g.window:Hide();for i=1,10 do clock=clock+.1;g:RecipeSourcesTick(clock) end
        assert(formatted==32,'hidden windows do no source work')
        g.window:Show();g:RefreshDetail(entry)
        while g.recipeSourceJob do
            local before=formatted;clock=clock+.1;g:RecipeSourcesTick(clock)
            assert(formatted-before<=32)
        end
        g:RefreshDetail(entry);local body=g.window.detail.sources:GetText()
        assert(body:find('First100',1,true) and calls==2,'reselected lookup replaces the abandoned selection')
        for i=1,50 do g:RefreshDetail(entry);clock=clock+.1;g:RecipeSourcesTick(clock) end
        assert(calls==2 and not g.catalogueJob,'repeat refreshes reuse sources without loading the catalogue')
        version='Updated';clock=clock+31;g:RecipeSourcesTick(clock)
        assert(g.recipeSourceJob);g:RefreshDetail(entry);assert(g.window.detail.sources:GetText()==body,'keep ready information during refresh')
        while g.recipeSourceJob do clock=clock+.1;g:RecipeSourcesTick(clock) end
        g:RefreshDetail(entry);assert(g.window.detail.sources:GetText():find('Updated100',1,true))
        assert(calls==3 and #openedLinks==0,'source lookup never opens a profession')
        g:RefreshDetail(nil);assert(not g.recipeSourceEntry and not g.recipeSourceJob and not g.window.detail.sources:IsShown())
        ''')

    def test_missing_uses_raw_provider_data_after_visible_loading_state(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft; local data=LootCodexData; LootCodexData=nil
        local learned={'Learned recipe output',1,1,1,'Consumable','Flasks',0,'icon',{},'',0}
        LootCodexLog={items={[500101]=learned}}
        local loads=0
        LootCodex.EnsureData=function() error('full provider search indexes must not be built') end
        LoadAddOn=function(name)
            assert(name=='TMPZ-LootCodex_Data')
            assert(g.window.cataloguePanel:IsShown() and g.window.missingProgress:IsShown())
            assert(g.window.cataloguePanel.status:GetText():find('Loading',1,true))
            loads=loads+1; LootCodexData=data; return true
        end
        g:Toggle(); g:SetRecipeView('missingGuild')
        assert(loads==0 and g.window.cataloguePanel:IsShown(),'show status before loading any addon data')
        clock=.1;g:CatalogueTick(clock);assert(loads==0)
        PrepareCatalogue();g:RefreshUI()
        assert(loads==1 and not g.window.cataloguePanel:IsShown())
        assert(g.window.missingStatus:GetText():find('Ready',1,true) and not g.window.missingProgress:IsShown())
        g:SetRecipeView('known');g:SetRecipeView('missingGuild');assert(loads==1)
        assert(LootCodexData==data and codexLoads==0)
        local r=g.recipeCatalogue.entries['2259:i500101'].recipe
        assert(r.name=='Learned recipe output' and r.category=='Flasks')
        assert(LootCodexLog.items[500101]==learned and learned[6]=='Flasks')
        assert(data.items[500101][1]=='Synthetic Missing Potion' and #data.enum.subclass==2,'provider tables and learned data stay unchanged')
        ''')

    def test_large_missing_comparison_is_incremental_cached_and_context_safe(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft
        for id=1000001,1001500 do
            LootCodexSources.craft[id]={{'Alchemy',100,0,''}}
            LootCodexData.items[id]={'Synthetic '..id,1,1,1,1,1,0,'icon',{},'',0}
        end
        PrepareCatalogue()
        for i=1,50 do
            local name='Crafter'..i
            local prof={name='Alchemy',rank=300,maxRank=300,scanned=epoch,recipes={}}
            for j=1,300 do prof.recipes['s'..j]={name='Recipe '..j,itemID=1000000+j,spellID=j,category='Potions',reagents={}} end
            g.members[name]={professions={['2259']=prof}};g.verifiedMembers[name]=true
        end
        local builds=0;local build=g.BuildMissingComparison
        g.BuildMissingComparison=function(self,...) builds=builds+1;return build(self,...) end
        g:Toggle();g:SelectProfession('all');g:SetRecipeView('missingGuild')
        local w=g.window;local job=g.missingComparisonJob
        assert(job and job.checked<=256 and w.cataloguePanel:IsShown())
        assert(w.missingStatus:GetText():find('Checking',1,true))
        assert(w.missingProgress:IsShown() and w.cataloguePanel.progress:IsShown())
        g:BuildMissingReport();assert(not g:MissingReport(),'pending comparison must never announce an empty report')
        local ticks=0
        while g.missingComparisonJob do
            local before=job.checked;g:MissingComparisonTick();ticks=ticks+1
            assert(job.checked-before<=256,'bounded work per frame')
            assert(ticks<1000)
        end
        g:RefreshUI();assert(#g.recipeList==1203 and not w.cataloguePanel:IsShown())
        assert(builds==1 and ticks>1)
        local cache=g.missingComparison
        local _,list=g:GetBrowseCatalogue('all','',false,false,'missingGuild')
        local rows=g:RecipeDisplayList(list)
        local oldCatalogue=g.GetCatalogue
        g.GetCatalogue=function() error('missing must not rebuild the complete known catalogue') end
        for i=1,20 do
            g:ScrollRecipes(3);g:RefreshStatus()
            assert(g:GetMissingComparison(g.recipeCatalogue)==cache)
        end
        assert(builds==1 and g:RecipeDisplayList(list)==rows,'scrolling reuses comparison and sorted rows')
        g:GetBrowseCatalogue('all','synthetic',false,false,'missingGuild')
        g:SetRecipeView('missingMe');assert(builds==1 and #g.recipeList==1501)
        g.db.recipeSort='name';assert(g:RecipeDisplayList(list)~=rows)
        rows=g:RecipeDisplayList(list);g.db.groupRecipes=false;assert(g:RecipeDisplayList(list)~=rows)
        g:BuildMissingReport();assert(g:MissingReport().count==1203)
        local report=g:MissingReport()
        g.verifiedMembers.Crafter1=nil
        local _,_,_,_,pending=g:GetBrowseCatalogue('all','',false,false,'missingGuild')
        assert(pending and g.missingComparisonJob and builds==2)
        g:BuildMissingReport();assert(g:MissingReport()==report)
        g.GetCatalogue=oldCatalogue
        guild='Other Guild';g:UpdateContext();g:UpdateRoster()
        assert(not g.missingComparison and not g.missingComparisonJob and not g:MissingReport())
        for i=1,20 do g:MissingComparisonTick() end
        assert(not g:MissingReport(),'cancelled guild work must never publish to the new guild')
        ''')

    def test_missing_sync_progress_does_not_rebuild_ready_lists(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft;PrepareCatalogue();g:Toggle();g:SetRecipeView('missingGuild')
        local w=g.window;local cache=g.missingComparison
        local old=g.BuildMissingComparison;g.BuildMissingComparison=function() error('status must not compare again') end
        local data=string.rep('x',540)
        g:Receive(g.prefix,g:Fields('MB',1,'123',epoch,'Bob',#data,3,3,'100-0'),'GUILD','Bob')
        g:RefreshUI();g.dirty=false
        g:Receive(g.prefix,g:Fields('MD','100-0',1,data:sub(1,180)),'GUILD','Bob')
        assert(not g.dirty,'intermediate network chunks only update progress, not the whole UI')
        g:RefreshStatus()
        assert(w.missingStatus:GetText():find('33%%') and w.missingProgress:IsShown())
        assert(not w.cataloguePanel:IsShown() and g.missingComparison==cache,'ready list stays usable during sync')
        g.missingIncoming=nil;g.missingOutgoing={next=3,parts=4};g:RefreshStatus()
        assert(w.missingStatus:GetText():find('Sharing',1,true) and w.missingStatus:GetText():find('50%%'))
        g.missingOutgoing=nil;g.incoming={a={count=1,parts=4}};g:RefreshStatus()
        assert(w.missingStatus:GetText():find('Receiving guild recipes',1,true) and w.missingStatus:GetText():find('25%%'))
        g.incoming={};g.missingRequested=clock;g:RefreshStatus()
        assert(w.missingStatus:GetText():find('Waiting',1,true))
        clock=clock+101;g:RefreshStatus();assert(w.missingStatus:GetText():find('Ready',1,true))
        assert(not w.missingProgress:IsShown())
        g:SetRecipeView('known');assert(not w.missingStatus:IsShown())
        g.BuildMissingComparison=old
        ''')

    def test_shared_missing_names_load_in_batches_and_complete_cache_is_reused(self):
        lua=client()
        lua.execute('''
        local g=GuildCraft;local ids={}
        for i=1,1000 do ids[#ids+1]='2259:i'..(500000+i) end
        local data=table.concat(ids,',')
        g.store.missingReport={author='Bob',stamp=epoch,hash=g:Hash(data),data=data,count=1000}
        local calls=0;local info=GetItemInfo
        GetItemInfo=function(id) calls=calls+1;return info(id) end
        g:Toggle();g:SetRecipeView('missingGuild')
        assert(g.sharedCatalogueJob and calls==128 and g.window.cataloguePanel:IsShown())
        while g.sharedCatalogueJob do
            local before=calls;g:SharedCatalogueTick();assert(calls-before<=128)
        end
        g:RefreshUI()
        while g.missingComparisonJob do g:MissingComparisonTick() end
        g:RefreshUI();assert(#g.recipeList==1000 and not g.window.cataloguePanel:IsShown())
        local cache=g.sharedMissingCache;local comparison=g.missingComparison;local before=calls
        for i=1,10 do clock=clock+30;g:MissingTick(clock);g:SharedNameTick(clock);g:RefreshUI() end
        assert(g.sharedMissingCache==cache and g.missingComparison==comparison and calls==before)
        -- Resolving an initially uncached item updates names and search, without
        -- re-fetching every already resolved entry or changing saved IDs.
        local original=data
        g.sharedMissingCache=nil;g.missingComparison=nil
        GetItemInfo=function(id) if id==500001 then return nil end;return info(id) end
        g:RefreshUI();while g.sharedCatalogueJob do g:SharedCatalogueTick() end
        g:RefreshUI();while g.missingComparisonJob do g:MissingComparisonTick() end
        g:RefreshUI();assert(#g.sharedMissingCache.unresolved==1)
        GetItemInfo=function(id) calls=calls+1;if id==500001 then return 'Newly cached item' end;return info(id) end
        before=calls;g:SharedNameTick(clock);assert(calls-before==1)
        g:RefreshUI();while g.missingComparisonJob do g:MissingComparisonTick() end
        local _,list=g:GetBrowseCatalogue('all','Newly cached',false,false,'missingGuild')
        assert(#list==1 and #g.sharedMissingCache.unresolved==0 and g.store.missingReport.data==original)
        ''')

    def test_shared_missing_report_without_codex_relays_and_keeps_known_recipes_separate(self):
        alice, bob = client(scan=True), client('Bob')
        alice.execute(CODEX_FIXTURE)
        alice.execute('PrepareCatalogue(); GuildCraft:BuildMissingReport(); assert(GuildCraft.store.missingReport.count==3)')
        network({'Alice':alice,'Bob':bob}, steps=260)
        bob.execute('''
        local g=GuildCraft; assert(g:MissingReport() and g:MissingReport().author=='Alice')
        assert(not LootCodex and not g.recipeCatalogue)
        g:Toggle(); g:SetRecipeView('missingGuild'); g:SelectProfession('all')
        assert(#g.recipeList==3 and not g.window.cataloguePanel:IsShown())
        assert(g.window.catalogueSource:GetText():find('Alice',1,true))
        for _, r in ipairs(g.recipeList) do assert(r.recipe.sharedMissing and #r.crafters==0) end
        local _, known=g:GetCatalogue('all','',false,false); assert(#known==2)
        local before=g:Count(g.records)
        local snapshot=GuildCraftAPI.GetSnapshot()
        assert(not snapshot.missingReport and g:Count(g.records)==before)
        assert(g.store.missingReport.data:match('^[%d,:is]+$'),'only IDs, not provider text or materials, are shared')
        g:SetRecipeView('missingMe'); assert(g.window.cataloguePanel:IsShown())
        g:SetRecipeView('missingGuild')
        local prof={name='Alchemy',rank=200,maxRank=300,scanned=epoch,recipes={
            s50001={name='Newly known',spellID=50001,itemID=500101,minMade=1,maxMade=1,reagents={}}
        }}
        g.character.professions['2259']=prof
        g:PublishProfession('Bob','2259',prof,'self',{observedAt=epoch})
        g:RefreshUI(); assert(#g.recipeList==2,'local knowledge removes entries from a shared missing list')
        ''')
        relog(bob)
        carol=client('Carol')
        network({'Bob':bob,'Carol':carol}, steps=260, start=270)
        carol.execute('''
        local g=GuildCraft; assert(g:MissingReport().author=='Alice')
        local _,list=g:GetBrowseCatalogue('all','',false,false,'missingGuild'); assert(#list==2)
        guild='Other Guild'; g:UpdateContext(); g:UpdateRoster()
        assert(not g:MissingReport() and not g.missingIncoming and not g.missingOutgoing)
        local _,other=g:GetBrowseCatalogue('all','',false,false,'missingGuild'); assert(#other==0)
        ''')

    def test_missing_report_transfer_is_atomic_validated_and_empty_reports_replace_old(self):
        lua=client()
        lua.execute('''
        local g=GuildCraft
        local function Receive(message,who,channel) g:Receive(g.prefix,message,channel or 'GUILD',who or 'Bob') end
        local data='2259:i500101,7411:s600201'; local hash=g:Hash(data)
        Receive(g:Fields('MB',1,hash,epoch,'Bob',#data,2,1,'1-0'),'Stranger')
        assert(not g.missingIncoming)
        Receive(g:Fields('MB',1,hash,epoch,'Bob',#data,2,1,'1-0'))
        assert(g.missingIncoming and not g:MissingReport())
        Receive(g:Fields('MD','1-0',1,data),'Carol'); assert(not g:MissingReport())
        Receive(g:Fields('MD','1-0',1,data)); assert(g:MissingReport().count==2)
        Receive(g:Fields('MB',1,'123',epoch+1,'Bob',3,1,1,'2-0'))
        Receive(g:Fields('MD','2-0',1,'bad')); assert(g:MissingReport().count==2)
        assert(not g:DecodeMissingIDs('2259:i0',1))
        assert(not g:DecodeMissingIDs('9999:i1',1))
        assert(not g:DecodeMissingIDs('2259:i1,2259:i1',2))
        Receive(g:Fields('MB',1,g:Hash(''),epoch+2,'Bob',0,0,1,'3-0'))
        Receive(g:Fields('MD','3-0',1,'')); assert(g:MissingReport().count==0)
        g:Toggle(); g:SetRecipeView('missingGuild')
        assert(not g.window.cataloguePanel:IsShown() and g.window.summaryPanel.totals:GetText():find('0 not recorded',1,true))
        g.verifiedMembers.Bob=nil; g:RefreshUI(); assert(g.window.cataloguePanel:IsShown())
        ''')

    def test_070_ignores_missing_reports_and_keeps_recipe_sync(self):
        alice, bob = client(scan=True), client('Bob',scan=True,legacy='v0.7.0')
        alice.execute(CODEX_FIXTURE)
        alice.execute('PrepareCatalogue(); GuildCraft:BuildMissingReport()')
        network({'Alice':alice,'Bob':bob},steps=200)
        for lua in (alice,bob):
            lua.execute("assert(GuildCraft.members.Alice.professions['2259'] and GuildCraft.members.Bob.professions['2259'])")
        bob.execute('assert(not GuildCraft.store.missingReport)')

    def test_unchanged_missing_reports_do_not_rebuild_or_transfer_on_a_timer(self):
        lua=client(scan=True)
        lua.execute(CODEX_FIXTURE)
        lua.execute('''
        local g=GuildCraft; PrepareCatalogue(); g:BuildMissingReport()
        local report=g:MissingReport(); local stamp=report.stamp
        local oldBrowse=g.GetBrowseCatalogue; local comparisons=0
        g.GetBrowseCatalogue=function(self,...) comparisons=comparisons+1; return oldBrowse(self,...) end
        g.controls={}; epoch=epoch+3600
        for i=1,130 do clock=clock+30; g:MissingTick(clock) end
        assert(comparisons==0 and #g.controls==0 and g:MissingReport().stamp==stamp,'idle clients do not recalculate or republish missing IDs')
        g:BuildMissingReport()
        assert(#g.controls==0 and g:MissingReport().stamp==stamp,'an unchanged comparison retains its revision')
        g:Receive(g.prefix,g:Fields('MH',1,report.hash,epoch,'Bob',#report.data,report.count),'GUILD','Bob')
        assert(#g.controls==0 and g:MissingReport().author=='Bob','old clients changing only the date do not cause another payload request')
        local prof={name='Alchemy',rank=200,maxRank=300,scanned=epoch,recipes={
            s50001={name='Newly known',spellID=50001,itemID=500101,minMade=1,maxMade=1,reagents={}}
        }}
        g:PublishProfession('Carol','2259',prof,'link',{observedAt=epoch})
        clock=clock+31; g:MissingTick(clock)
        assert(g:MissingReport().count==2 and #g.controls==1,'new knowledge still produces an updated missing list')
        comparisons=0; g.controls={}; g:UpdateRoster(); clock=clock+31; g:MissingTick(clock)
        assert(comparisons==0 and #g.controls==0,'unchanged roster notifications do not redo comparisons')
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft; local loads=codexLoads
        for i=1,10 do clock=clock+30; g:MissingTick(clock); g:CatalogueTick(clock) end
        assert(not g.recipeCatalogue and not g.catalogueJob and codexLoads==loads,'cached reports must not force a full catalogue load at login')
        g:SetRecipeView('missingGuild'); PrepareCatalogue(); assert(g.recipeCatalogue)
        ''')

    def test_061_and_080_still_exchange_recipes_with_quieter_build(self):
        for tag in ('v0.6.1','v0.8.0','v0.9.0','v0.9.1'):
            with self.subTest(version=tag):
                alice,bob=client(scan=True),client('Bob',scan=True,legacy=tag)
                alice.execute(CODEX_FIXTURE)
                alice.execute('PrepareCatalogue(); GuildCraft:BuildMissingReport()')
                network({'Alice':alice,'Bob':bob},steps=260)
                for lua in (alice,bob):
                    lua.execute("assert(GuildCraft.members.Alice.professions['2259'] and GuildCraft.members.Bob.professions['2259'])")
                if tag=='v0.8.0': bob.execute('assert(GuildCraft:MissingReport())')

    def test_large_shared_missing_transfer_recovers_dropped_packet_and_cancels_on_guild_change(self):
        alice,bob=client(),client('Bob')
        alice.execute('''
        local g=GuildCraft; local ids={}
        for id=1000001,1000200 do ids[#ids+1]='2259:i'..id end
        local data=table.concat(ids,',')
        g.store.missingReport={author='Alice',stamp=epoch,hash=g:Hash(data),data=data,count=200}
        ''')
        lost=[]
        def drop(who, recipient, message):
            if who=='Alice' and recipient=='Bob' and message.startswith('MD~') and not lost:
                lost.append(message)
                return True
            return False
        network({'Alice':alice,'Bob':bob},steps=180,drop=drop)
        self.assertTrue(lost)
        bob.execute('assert(not GuildCraft:MissingReport(),"incomplete data must not replace a report")')
        network({'Alice':alice,'Bob':bob},steps=850,start=180)
        bob.execute('assert(GuildCraft:MissingReport().count==200)')
        alice.execute('''
        local g=GuildCraft; local r=g:MissingReport()
        g.missingSentAt=nil; g:Receive(g.prefix,g:Fields('MW',1,r.hash),'WHISPER','Bob')
        assert(g.missingOutgoing)
        guild='Other Guild'; g:UpdateContext(); g:UpdateRoster(); sent={}
        assert(not g.missingOutgoing and not g:MissingReport())
        for i=1,80 do clock=clock+.5; g:SyncTick(clock,.5) end
        for _,p in ipairs(sent) do assert(not p[2]:match('^M[HBD]~'),'old guild reports must not leak') end
        ''')

    def test_client_versions_are_direct_guild_scoped_and_cached(self):
        lua = client(scan=True, before_login="GuildCraft.version='0.6.1'")
        lua.execute('''
        local g=GuildCraft
        g:PublishProfession('Bob','2259',g:Copy(g.character.professions['2259']),'link',{observedAt=epoch})
        g:Receive(g.prefix,g:Fields('V',1,'0.8.0','Relayed release'),'GUILD','Bob')
        assert(not g:ClientVersionInfo('Bob'),'a release relay does not identify the installed version')
        g:ToggleCharacters(); local row
        for _,r in ipairs(g.charactersWindow.rows) do if r.entry and r.entry.name=='Bob' then row=r end end
        assert(row.version:GetText()=='Version unknown')
        g:Receive(g.prefix,g:Fields('I',1,'0.6.2-test.1'),'GUILD','Bob')
        g:RefreshCharacters(); assert(row.version:GetText()=='v0.6.2-test.1')
        local version,cached=g:ClientVersionInfo('Bob'); assert(version=='0.6.2-test.1' and not cached)
        assert(g.db.latestRelease.version=='0.8.0','client identity must not modify update notices')
        g:Receive(g.prefix,g:Fields('I',1,'0.6.1'),'GUILD','Bob')
        assert(g:ClientVersionInfo('Bob')=='0.6.1','a downgrade must replace the last report')
        g:Receive(g.prefix,g:Fields('I',1,'0.9.0'),'WHISPER','Bob')
        g:Receive(g.prefix,g:Fields('I',1,'|cffff0000Fake'),'GUILD','Bob')
        g:Receive(g.prefix,g:Fields('I',1,'0.6.2-test.01'),'GUILD','Bob')
        assert(g:ClientVersionInfo('Bob')=='0.6.1')
        guild='Another Guild'; g:UpdateContext(); assert(not g:ClientVersionInfo('Bob'))
        guild='Test Guild'; g:UpdateContext(); g:UpdateRoster()
        version,cached=g:ClientVersionInfo('Bob'); assert(version=='0.6.1' and cached)
        assert(g:ClientVersionInfo(player)==g.version)
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft; local version,cached=g:ClientVersionInfo('Bob')
        assert(version=='0.6.1' and cached)
        g:ToggleCharacters()
        for _,row in ipairs(g.charactersWindow.rows) do
            if row.entry and row.entry.name=='Bob' then assert(row.version:GetText()=='v0.6.1 (cached)') end
        end
        ''')

    def test_unmodified_060_ignores_client_identity_and_still_syncs(self):
        old = client('Alice', scan=True, legacy='v0.6.0')
        new = client('Bob', scan=True)
        packets = network({'Alice': old, 'Bob': new})
        self.assertTrue(any(who == 'Bob' and message.startswith('I~') for who, message in packets))
        old.execute("assert(GuildCraft.members.Bob.professions['2259'].recipes.s2330)")
        new.execute("assert(GuildCraft.members.Alice.professions['2259'].recipes.s2330 and not GuildCraft:ClientVersionInfo('Alice'))")

    def test_unmodified_053_exchanges_recipes_with_new_build_in_both_directions(self):
        old = client('Alice', scan=True, legacy=True)
        new = client('Bob', scan=True, before_login="GuildCraft.version='0.6.0'")
        old.execute("assert(GuildCraft.version=='0.5.3')")
        new.execute("GuildCraft.character.professions['2259'].recipes.s2330.name='From new client'; GuildCraft:PublishProfession(player,'2259',GuildCraft.character.professions['2259'],'self')")
        packets = network({'Alice': old, 'Bob': new})
        self.assertTrue(any(message.startswith('V~') for _, message in packets))
        old.execute("assert(GuildCraft.members.Bob.professions['2259'].recipes.s2330.name=='From new client')")
        new.execute("assert(GuildCraft.members.Alice.professions['2259'].recipes.s2330.category=='Potions')")
        old.execute("GuildCraft:ResetMine()")
        network({'Alice': old, 'Bob': new}, start=140)
        new.execute("assert(not GuildCraft.members.Alice or not GuildCraft.members.Alice.professions['2259'])")

    def test_test_build_never_advertises_updates_but_keeps_recipe_sync(self):
        live = client('Alice', scan=True, before_login="GuildCraft.version='0.6.0'")
        preview = client('Bob', scan=True, before_login="GuildCraft.version='9.0.0-test.1'")
        preview.execute("GuildCraft.db.latestRelease={version='9.0.0',notes='Cached release'}")
        packets = network({'Alice': live, 'Bob': preview})
        self.assertFalse(any(who == 'Bob' and message.startswith('V~') for who, message in packets))
        for lua in (live, preview):
            lua.execute("GuildCraft:VersionTick(1000); assert(not GuildCraft:AvailableUpdate())")
        live.execute("assert(GuildCraft.members.Bob.professions['2259'].recipes.s2330)")
        preview.execute("assert(GuildCraft.members.Alice.professions['2259'].recipes.s2330)")
        live.execute("assert(GuildCraft:ClientVersionInfo('Bob')=='9.0.0-test.1')")
        preview.execute("assert(GuildCraft:ClientVersionInfo('Alice')=='0.6.0')")

    def test_release_notice_once_per_version_per_login_and_numeric_comparison(self):
        lua = client(before_login="GuildCraft.version='0.6.9'")
        lua.execute('''
        local g=GuildCraft; prints={}
        g:Receive(g.prefix,g:Fields('V',1,'0.6.10','New sorting and categories.'),'GUILD','Bob')
        g:VersionTick(3); assert(#prints==1 and g:AvailableUpdate().version=='0.6.10')
        for i=1,5 do
            g:Receive(g.prefix,g:Fields('V',1,'0.6.10','New sorting and categories.'),'GUILD','Bob')
            g:VersionTick(30+i)
        end
        assert(#prints==1,'repeated broadcasts must stay quiet')
        for _,bad in ipairs({'0.6.11-test.1','0.06.11','9999.1.1','1.2','1.2.3.4'}) do
            g:Receive(g.prefix,g:Fields('V',1,bad,'Invalid'),'GUILD','Bob')
        end
        g:Receive(g.prefix,g:Fields('V',1,'0.7.0','Injected |Hlink'),'GUILD','Bob')
        g:Receive(g.prefix,g:Fields('V',1,'0.7.0','Private notice'),'WHISPER','Bob')
        assert(g:AvailableUpdate().version=='0.6.10')
        ''')
        relog(lua, before_login="GuildCraft.version='0.6.9'; prints={}")
        lua.execute("GuildCraft:VersionTick(100); assert(#prints==2 and prints[2]:find('0.6.10',1,true))")

    def test_category_headers_collapse_and_skill_sort_unknown_last(self):
        lua = client(before_login="GuildCraftDB={recipeSort='name',groupRecipes=false,browseDefaultsVersion=1}")
        lua.execute('''
        local g=GuildCraft; g.selectedProf='2259'
        assert(g.db.groupRecipes and g.db.recipeSort=='skillDesc','apply new defaults on upgrade')
        local list={
          {key='unknown',recipe={name='Alpha',category='Potions',spellID=999999}},
          {key='high',recipe={name='Elixir',category='Potions',spellID=17573}},
          {key='low',recipe={name='Potion',category='Potions',spellID=2330}},
          {key='other',recipe={name='Other',category='',spellID=0}}
        }
        local defaults=g:RecipeDisplayList(list)
        assert(defaults[3].isHeader and defaults[4].key=='high' and defaults[5].key=='low')
        g.db.groupRecipes=false; g.db.recipeSort='skillAsc'
        local rows=g:RecipeDisplayList(list)
        assert(rows[1].key=='low' and rows[2].key=='high' and rows[3].key=='unknown' and rows[4].key=='other')
        g.db.recipeSort='skillDesc'; rows=g:RecipeDisplayList(list)
        assert(rows[1].key=='high' and rows[2].key=='low' and rows[3].key=='unknown')
        g.db.groupRecipes=true; rows=g:RecipeDisplayList(list)
        assert(rows[1].isHeader and rows[1].category=='Other')
        assert(rows[3].isHeader and rows[3].category=='Potions' and rows[3].count==3)
        g.db.collapsedRecipes[rows[3].key]=true; rows=g:RecipeDisplayList(list)
        assert(#rows==3 and rows[3].collapsed)
        assert(list[1].key=='unknown','view sorting must not mutate record order or wire data')
        g.db.groupRecipes=false; g:SetRecipeSort('name','desc')
        rows=g:RecipeDisplayList(list)
        assert(rows[1].key=='low' and rows[4].key=='unknown','descending names must reverse alphabetical order')
        g:SetRecipeSort(nil,'asc'); rows=g:RecipeDisplayList(list)
        assert(rows[1].key=='unknown' and rows[4].key=='low')
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft; g:Toggle()
        assert(g.db.recipeSort=='name' and g.db.groupRecipes==false,'later choices must survive login')
        g:SetRecipeSort('skill')
        ''')
        relog(lua)
        lua.execute('''
        assert(GuildCraft.db.recipeSort=='skillAsc' and GuildCraft.db.groupRecipes==false)
        ''')

    def test_recipe_options_popup_choices_and_dismissal(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; g:Toggle(); g:SelectProfession('2259')
        local w=g.window; local p=w.recipeOptions
        assert(not p:IsShown())
        w.optionsButton.scripts.OnClick(); assert(p:IsShown())
        assert(p.categories.check:GetChecked() and p.skill.check:GetChecked() and p.desc.check:GetChecked())
        assert(not p.name.check:GetChecked() and not p.asc.check:GetChecked())
        p.name.scripts.OnClick()
        assert(p.name.check:GetChecked() and not p.skill.check:GetChecked() and g.db.recipeSort=='nameDesc')
        p.name.scripts.OnClick(); assert(p.name.check:GetChecked(),'selected sort type cannot be unchecked')
        p.asc.scripts.OnClick()
        assert(p.asc.check:GetChecked() and not p.desc.check:GetChecked() and g.db.recipeSort=='name')
        p.skill.scripts.OnClick(); assert(g.db.recipeSort=='skillAsc')
        p.categories.scripts.OnClick(); assert(not p.categories.check:GetChecked())
        mouseDown=true; mouseOver=p; p.scripts.OnUpdate(p); assert(p:IsShown())
        mouseOver=UIParent; p.scripts.OnUpdate(p); assert(not p:IsShown())
        mouseDown=false; w.optionsButton.scripts.OnClick(); assert(p:IsShown())
        w.optionsButton.scripts.OnClick(); assert(not p:IsShown())
        w.optionsButton.scripts.OnClick(); g.showSummary=true; g:RefreshUI(); assert(not p:IsShown())
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft; g:Toggle(); g:SelectProfession('2259')
        local p=g.window.recipeOptions
        assert(not p.categories.check:GetChecked() and p.skill.check:GetChecked() and p.asc.check:GetChecked())
        assert(g.db.browseDefaultsVersion==2,'defaults must only be applied once for this version')
        ''')

    def test_stationary_mouse_tooltip_follows_scrolling_sorting_and_hidden_rows(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local prof=g.character.professions['2259']
        local prototype=g:Copy(prof.recipes.s2330); prof.recipes={}
        for i=1,20 do
            local r=g:Copy(prototype); r.name=string.format('Recipe %02d',i); r.itemID=1000+i
            r.spellID=i==1 and 2330 or 17573; prof.recipes['r'..i]=r
        end
        g.db.groupRecipes=false; g.db.recipeSort='name'; g:Toggle(); g:SelectProfession('2259')
        local row=g.window.recipeRows[1]; mouseFocus=row; row.scripts.OnEnter(row)
        local original=GameTooltip.link
        g:ScrollRecipes(3)
        assert(GameTooltip.link~=original and GameTooltip.link:find('item:1004',1,true))
        g.db.recipeSort='skillDesc'; g.recipeOffset=0; g:RefreshUI()
        assert(GameTooltip.link:find('item:1002',1,true),'sorting must refresh without another OnEnter')
        g.query='absent'; g:RefreshUI(); assert(not GameTooltip:IsShown() and not g.hoverRecipeRow)
        g.query=''; g.db.groupRecipes=true; g:RefreshUI()
        mouseFocus=g.window.recipeRows[1]; g:RefreshRecipeHover(true)
        assert(GameTooltip.lines[1]=='Potions','a category heading must replace the old item tooltip')
        g.showSummary=true; g:RefreshUI(); assert(not GameTooltip:IsShown())
        ''')

    def test_version_footer_copy_link_and_filter_labels(self):
        lua = client(scan=True, before_login="GuildCraft.version='0.6.0'")
        lua.execute('''
        local g=GuildCraft; g:Toggle()
        assert(g.window.recipeOptions.categories.check:GetChecked())
        assert(g.window.recipeOptions.skill.check:GetChecked() and g.window.recipeOptions.desc.check:GetChecked())
        assert(g.window.online.text:GetText()=='Hide offline')
        assert(g.window.mine.text:GetText()=='Show my recipes')
        g.window.online.scripts.OnClick(); assert(g.onlineOnly)
        g.window.mine.scripts.OnClick(); assert(g.mineOnly)
        g:Receive(g.prefix,g:Fields('V',1,'0.6.1','Improved browsing.'),'GUILD','Bob')
        g:RefreshStatus(); assert(g.window.versionButton.text:GetText():find('Update available',1,true))
        g.window.versionButton.scripts.OnEnter(g.window.versionButton)
        assert(GameTooltip.lines[3]=='Improved browsing.')
        g.window.versionButton.scripts.OnClick()
        assert(g.updateWindow:IsShown() and g.updateWindow.link:GetText()=='https://github.com/Genz-2/GuildCraft/releases/latest')
        ''')

    def test_auto_queue_uses_original_links_when_link_api_returns_invalid_local_data(self):
        lua = client(auto_links=True, before_login="skillLines={}")
        lua.execute('''
        local g=GuildCraft; local oldSpell=GetSpellInfo
        function GetSpellInfo(id)
            if id==3908 or id==3909 then return 'Tailoring',nil,'tailoring-icon' end
            return oldSpell(id)
        end
        function GetTradeSkillLine() return 'Tailoring',145,150 end
        -- Exact invalid prefix reported by a character with no professions.
        function GetTradeSkillListLink() return 'trade:3909:1268:0:9710:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA' end
        TradeSkillFrame=CreateFrame('Frame'); TradeSkillFrame:Hide()
        local open=SetItemRef
        function SetItemRef(...) open(...); TradeSkillFrame:Show() end
        local dave='trade:3909:145:150:D4:BBBB'
        local eve='trade:3909:145:150:E5:CCCC'
        g:CaptureChat('|H'..dave..'|h[Tailoring]|h','Bob',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xB0')
        epoch=epoch+1
        g:CaptureChat('|H'..eve..'|h[Tailoring]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        for t=1,10 do clock=t; g.events.scripts.OnUpdate(nil,1) end
        assert(#openedLinks==2 and closeCount==2 and not TradeSkillFrame:IsShown())
        assert(g:CaptureQueueCounts()==0 and not g.importJob)
        assert(not next(g.character.professions) and not g.members.Bob,'no own professions or forwarder attribution')
        for _,owner in ipairs({'Dave','Eve'}) do
            local p=g.members[owner].professions['3908']
            assert(g:Count(p.recipes)==2 and p.rank==145 and p.maxRank==150)
            local record=g.records[g:RecordID(owner,'3908',g.player)]
            assert(record.link==(owner=='Dave' and dave or eve),'keep the original replayable link')
            assert(g:DecodeRecord(g:EncodeRecord(record)),'observation remains relayable')
        end
        ''')

    def test_manual_link_and_verified_view_scan_without_local_link_api(self):
        for api in ("return nil", "return 'trade:2259:300:300:B0:ZZZZ'", "error('must not query local link while linked')"):
            with self.subTest(api=api):
                lua = client(before_login="skillLines={}")
                lua.execute("function GetTradeSkillListLink() " + api + " end")
                lua.execute('''
                local g=GuildCraft; g.db.autoLinks=false
                SetItemRef('trade:2259:300:300:D4:BBBB')
                g.events.scripts.OnEvent(nil,'TRADE_SKILL_SHOW')
                clock=1; g.events.scripts.OnUpdate(nil,1)
                assert(g:Count(g.members.Dave.professions['2259'].recipes)==2)
                assert(g.records[g:RecordID('Dave','2259',g.player)].link=='trade:2259:300:300:D4:BBBB')
                assert(not next(g.character.professions) and closeCount==0,'manual view stays open')
                -- A view opened directly by another UI has no tracked original link.
                g.events.scripts.OnEvent(nil,'TRADE_SKILL_CLOSE')
                linked=true; linkedOwner='Eve'
                g.events.scripts.OnEvent(nil,'TRADE_SKILL_SHOW')
                clock=2; g.events.scripts.OnUpdate(nil,1)
                assert(g:Count(g.members.Eve.professions['2259'].recipes)==2)
                assert(g.records[g:RecordID('Eve','2259',g.player)].link=='')
                linkedOwner='Outsider'; g:Scan()
                assert(not g.members.Outsider,'a valid API owner must still belong to this guild')
                ''')

    def test_clicking_another_link_from_same_crafter_preserves_manual_window(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft
        function GetTradeSkillListLink() return nil end
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        clock=1; g:CaptureTick(clock); clock=2; g:CaptureTick(clock)
        assert(g.importJob and g.importJob.prepared)
        SetItemRef('trade:2259:300:300:D4:BBBB')
        clock=3; g.events.scripts.OnUpdate(nil,1)
        assert(not g.importJob and closeCount==0 and g.tradeOpen,'a new click is not the automatic view')
        assert(g.records[g:RecordID('Dave','2259',g.player)].link=='trade:2259:300:300:D4:BBBB')
        guild='Second Guild'; g:UpdateContext(); g:UpdateRoster()
        assert(not g.openedTradeLink and not g.members.Dave,'tracked links and recipes stay guild-scoped')
        ''')

    def test_higher_rank_links_resolve_to_all_eight_supported_professions(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft; local oldSpell=GetSpellInfo
        local professions={
            {2259,11611,'Alchemy'}, {2018,9785,'Blacksmithing'}, {7411,13920,'Enchanting'},
            {4036,12656,'Engineering'}, {2108,10662,'Leatherworking'}, {3908,12180,'Tailoring'},
            {2550,18260,'Cooking'}, {3273,10846,'First Aid'}
        }
        function GetSpellInfo(id)
            for _,p in ipairs(professions) do if id==p[1] or id==p[2] then return p[3],nil,'profession-icon' end end
            if id==2842 then return 'Poisons' end
            return oldSpell(id)
        end
        for i,p in ipairs(professions) do
            profession=p[3]; clock=i*10
            local raw='trade:'..p[2]..':300:300:D4:AAAA'
            g:CaptureChat('|H'..raw..'|h['..profession..']|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
            local entry=g.store.inbox[g:LinkID(raw)]
            assert(entry,'higher-rank link must reach the queue: '..profession)
            assert(g:CaptureQueueCounts()==1)
            for t=i*10,i*10+3 do clock=t; g:CaptureTick(clock) end
            assert(entry.state=='scanned' and g:CaptureQueueCounts()==0)
            assert(g:Count(g.members.Dave.professions[tostring(p[1])].recipes)==2)
            assert(not g.members.Dave.professions[tostring(p[2])],'store under canonical base profession')
        end
        g:CaptureChat('|Htrade:2842:300:300:D4:AAAA|h[Poisons]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        assert(g:Count(g.store.inbox)==8,'Poisons remains excluded')
        local old=GetSpellInfo
        function GetSpellInfo(id) if id==7411 or id==13920 then return 'Verzauberkunst',nil,'icon' end; return old(id) end
        assert(g:LinkedProfession(g:ParseTradeLink('trade:13920:300:300:D4:BBBB'))=='7411','localized names resolve too')
        ''')

    def test_artisan_link_cleans_automatic_itemref_tooltip_without_own_professions(self):
        for level in (1,80):
            with self.subTest(level=level):
                lua=client(auto_links=True, before_login="skillLines={}; profession='Enchanting'")
                lua.execute(ITEMREF_FIXTURE)
                lua.globals().level=level
                lua.execute('''
                local g=GuildCraft; local oldSpell=GetSpellInfo
                function UnitLevel() return level end
                function GetSpellInfo(id) if id==13920 then return 'Enchanting','Artisan','icon' end; return oldSpell(id) end
                function GetTradeSkillListLink() return 'trade:13920:1268:0:9710:AAAA' end
                local raw='trade:13920:300:300:D4:AAAA'
                g:CaptureChat('|H'..raw..'|h[Enchanting]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
                clock=1; g:CaptureTick(clock)
                assert(g.importJob and g.importJob.entry.raw==raw,'retain the original Artisan trade link')
                assert(not ItemRefTooltip:IsShown(),'automatic rank tooltips must not remain visible')
                for t=2,8 do clock=t; g:CaptureTick(clock) end
                assert(g:CaptureQueueCounts()==0 and #openedLinks==1 and not ItemRefTooltip:IsShown())
                assert(g.members.Dave.professions['7411'] and not g.members.Dave.professions['13920'])
                assert(not next(g.character.professions),'viewing Artisan links does not need or grant a profession')
                ''')

    def test_capture_tooltip_cleanup_preserves_existing_and_new_manual_links(self):
        lua=client(auto_links=True)
        lua.execute(ITEMREF_FIXTURE)
        lua.execute('''
        local g=GuildCraft
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        SetItemRef('item:118'); clock=1; g:CaptureTick(clock)
        assert(not g.importJob and ItemRefTooltip:IsShown() and ItemRefTooltip.link=='item:118')
        ItemRefTooltip:Hide()
        for t=2,5 do clock=t; g:CaptureTick(clock) end
        assert(g.importJob and not ItemRefTooltip:IsShown())
        SetItemRef('item:858'); clock=6; g:CaptureTick(clock)
        assert(not g.importJob and ItemRefTooltip:IsShown() and ItemRefTooltip.link=='item:858','a user item link is not owned by the scanner')
        ItemRefTooltip:Hide(); clock=40; g:CaptureTick(clock); assert(g.importJob)
        SetItemRef('trade:2259:300:300:E5:BBBB'); local closed=closeCount
        clock=41; g:CaptureTick(clock)
        assert(not g.importJob and ItemRefTooltip:IsShown() and closeCount==closed,'manual profession links keep their tooltip and view')
        ''')

    def test_failed_trade_open_clears_only_the_automatic_rank_tooltip(self):
        lua=client(auto_links=True)
        lua.execute('''
        ItemRefTooltip=CreateFrame('GameTooltip','ItemRefTooltip'); ItemRefTooltip:Hide()
        function SetItemRef(raw) ItemRefTooltip:Show(); ItemRefTooltip:SetHyperlink(raw); error('trade link cannot be opened') end
        local g=GuildCraft
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        clock=1; g:CaptureTick(clock)
        assert(not g.importJob and not ItemRefTooltip:IsShown() and closeCount==0)
        ''')

    def test_two_characters_in_different_guilds_collect_and_retain_separate_directories(self):
        lua = client(auto_links=True, scan=True)
        lua.execute('''
        GuildCraft:PublishProfession('Dave','2259',GuildCraft:Copy(GuildCraft.character.professions['2259']),'link',{observedAt=epoch})
        player='Bob'; guild='Other Guild'; roster={{'Bob',true},{'Eve',true}}
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft
        assert(not g.members.Alice and not g.members.Dave and not next(g.character.professions))
        local professions=g:GetCatalogue(); assert(not next(professions),'new guild begins empty, not copied from another guild')
        g.events.scripts.OnEvent(nil,'TRADE_SKILL_SHOW'); clock=1; g.events.scripts.OnUpdate(nil,1)
        assert(g.character.professions['2259'] and g:GetCatalogue()['2259'])
        g.events.scripts.OnEvent(nil,'TRADE_SKILL_CLOSE')
        local old=GetSpellInfo
        function GetSpellInfo(id) if id==13920 then return 'Enchanting',nil,'icon' end; return old(id) end
        profession='Enchanting'
        g:CaptureChat('|Htrade:13920:300:300:E5:AAAA|h[Enchanting]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        for t=5,9 do clock=t; g:CaptureTick(clock) end
        assert(g.members.Eve and g:GetCatalogue()['7411'])
        player='Alice'; guild='Test Guild'; roster={{'Alice',true},{'Dave',true}}
        ''')
        relog(lua)
        lua.execute('''
        local g=GuildCraft
        assert(g.members.Alice and g.members.Dave and not g.members.Bob and not g.members.Eve)
        assert(g:Count(g.character.professions['2259'].recipes)==2)
        player='Bob'; guild='Other Guild'; roster={{'Bob',true},{'Eve',true}}
        ''')
        relog(lua)
        lua.execute("assert(GuildCraft.members.Bob and GuildCraft.members.Eve and not GuildCraft.members.Dave)")

    def test_periodic_auto_sync_recovers_dropped_login_announcements(self):
        alice, bob = client(scan=True), client('Bob')
        network({'Alice': alice, 'Bob': bob}, steps=140,
                drop=lambda sender, receiver, msg: msg == 'Q' or msg.startswith('H~'))
        bob.execute('assert(not GuildCraft.members.Alice)')
        messages_before = len(bob.globals().prints)
        packets = network({'Alice': alice, 'Bob': bob}, start=140, steps=680)
        bob.execute("assert(GuildCraft:Count(GuildCraft.members.Alice.professions['2259'].recipes)==2)")
        self.assertEqual(len(bob.globals().prints), messages_before, 'automatic sync stays quiet')
        self.assertLessEqual(sum(msg == 'Q' for _, msg in packets), 2, 'at most one scheduled check per client in this interval')

    def test_automatic_link_backoff_recovers_without_manual_retry(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft; local open=SetItemRef; local calls=0
        function SetItemRef(...)
            calls=calls+1
            if calls<=2 then error('temporary link failure') end
            open(...)
        end
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        for t=1,30 do clock=t; g:CaptureTick(clock) end
        assert(calls==1 and not g.manualCapture)
        local pending,waiting=g:CaptureQueueCounts(); assert(pending==1 and waiting==1)
        for t=31,150 do clock=t; g:CaptureTick(clock) end
        assert(calls==2,'failed links must back off instead of opening continuously')
        for t=151,160 do clock=t; g:CaptureTick(clock) end
        assert(calls==3 and g:CaptureQueueCounts()==0 and g.members.Dave)
        ''')

    def test_background_reading_waits_for_movement_windows_typing_and_quiet_time(self):
        cases = [
            ('speed=7', 'speed=0'),
            ('falling=true', 'falling=false'),
            ('taxi=true', 'taxi=false'),
            ('MerchantFrame=CreateFrame("Frame")', 'MerchantFrame:Hide()'),
            ('ContainerFrame1=CreateFrame("Frame")', 'ContainerFrame1:Hide()'),
            ('StaticPopup1=CreateFrame("Frame")', 'StaticPopup1:Hide()'),
            ('OtherPanel=CreateFrame("Frame"); UIPanelWindows={OtherPanel={}}', 'OtherPanel:Hide()'),
            ('keyboardFocus=CreateFrame("EditBox")', 'keyboardFocus=nil'),
            ('mouseDown=true', 'mouseDown=false'),
        ]
        for active, finished in cases:
            with self.subTest(activity=active):
                lua=client(auto_links=True)
                lua.execute('''
                function GetUnitSpeed() return speed or 0 end
                function IsFalling() return falling end
                function UnitOnTaxi() return taxi end
                function GetCurrentKeyBoardFocus() return keyboardFocus end
                local g=GuildCraft
                g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
                ''')
                lua.execute(active)
                lua.execute('''
                local g=GuildCraft
                for t=1,10 do clock=t; g:CaptureTick(clock); g:SyncTick(clock,1) end
                assert(#openedLinks==0 and not g.importJob)
                assert(#sent>0,'ordinary addon synchronization continues while reading is paused')
                ''')
                lua.execute(finished)
                lua.execute('''
                local g=GuildCraft
                clock=11; g:CaptureTick(clock); assert(#openedLinks==0,'brief stops must not immediately open a window')
                for t=12,20 do clock=t; g:CaptureTick(clock) end
                assert(#openedLinks==1 and g.members.Dave and g:CaptureQueueCounts()==0)
                assert(not g.window,'background reading does not require the GuildCraft window')
                ''')

    def test_movement_interrupts_only_the_addons_own_imported_view(self):
        lua=client(auto_links=True)
        lua.execute('''
        local g=GuildCraft; function GetUnitSpeed() return speed or 0 end
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        clock=1; g:CaptureTick(clock); assert(g.importJob)
        speed=7; clock=2; g:CaptureTick(clock)
        assert(not g.importJob and closeCount==1,'close an automatic view when the player starts moving')
        speed=0
        for t=3,40 do clock=t; g:CaptureTick(clock) end
        assert(g.members.Dave and #openedLinks==2)
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        clock=45; g:CaptureTick(clock); assert(g.importJob)
        SetItemRef('trade:2259:300:300:D4:BBBB'); local closed=closeCount
        speed=7; clock=46; g:CaptureTick(clock)
        assert(not g.importJob and closeCount==closed and g.tradeOpen,'a manually selected profession stays open')
        ''')

    def test_upgrade_disables_automatic_opening_but_later_explicit_choices_persist(self):
        lua = client(before_login="GuildCraftDB={autoLinks=true,automationVersion=1,characters={},guilds={}}")
        lua.execute('''
        local g=GuildCraft; assert(g.db.autoLinks==false and g.db.automationVersion==2)
        g.events.scripts.OnEvent(nil,'TRADE_SKILL_SHOW')
        clock=1; g.events.scripts.OnUpdate(nil,1)
        assert(g.character.professions['2259'],'own profession scans automatically from the game event')
        ''')
        relog(lua)
        lua.execute('assert(GuildCraft.db.autoLinks==false)')
        lua.execute("SlashCmdList.GUILDCRAFT('autolinks on'); assert(GuildCraft.db.autoLinks)")
        relog(lua)
        lua.execute("assert(GuildCraft.db.autoLinks==true); SlashCmdList.GUILDCRAFT('autolinks off')")
        relog(lua)
        lua.execute('assert(GuildCraft.db.autoLinks==false)')

    def test_default_shares_recipes_and_missing_lists_without_opening_saved_links(self):
        alice,bob=client(scan=True),client('Bob')
        alice.execute(CODEX_FIXTURE)
        alice.execute('''
        local g=GuildCraft; assert(g.db.autoLinks==false)
        PrepareCatalogue(); g:BuildMissingReport()
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        ''')
        network({'Alice':alice,'Bob':bob},steps=260)
        for lua in (alice,bob):
            lua.execute('''
            local g=GuildCraft
            assert(g.db.autoLinks==false and g:CaptureQueueCounts()==1)
            for i=1,2000 do clock=clock+1; g:CaptureTick(clock) end
            g:ImportNextLink()
            assert(#openedLinks==0 and closeCount==0 and not g.importJob,'receiving links or elapsed time must never open windows by default')
            g:Toggle(); g:SelectProfession('all')
            assert(not g.window.automationStatus)
            assert(g.window.status:GetText():find('1 unread profession links. Click Import',1,true))
            ''')
        bob.execute('''
        local g=GuildCraft
        assert(g:Count(g.members.Alice.professions['2259'].recipes)==2)
        assert(g:MissingReport() and g:MissingReport().count==3)
        assert(not next(g.character.professions),'a receiver does not need professions')
        g:SetRecipeView('missingGuild'); assert(#g.recipeList==3 and #openedLinks==0)
        local raw='trade:2259:300:300:D4:AAAA'
        SetItemRef(raw); g.events.scripts.OnEvent(nil,'TRADE_SKILL_SHOW')
        clock=clock+1; g.events.scripts.OnUpdate(nil,1)
        assert(g:Count(g.members.Dave.professions['2259'].recipes)==2)
        assert(g.store.inbox[g:LinkID(raw)].state=='scanned' and g:CaptureQueueCounts()==0)
        assert(#openedLinks==1 and closeCount==0 and g.tradeOpen,'a manually opened profession stays open')
        ''')
        relog(bob)
        bob.execute('assert(GuildCraft.db.autoLinks==false)')
        carol=client('Carol')
        network({'Bob':bob,'Carol':carol},steps=260,start=5000)
        carol.execute('''
        local g=GuildCraft
        assert(g.members.Alice and g.members.Dave and g:MissingReport())
        for i=1,100 do clock=clock+1; g:CaptureTick(clock) end
        assert(#openedLinks==0 and not g.db.autoLinks,'offline observations relay without opening profession links')
        ''')

    def test_idle_repeat_count_one_reads_automatically_with_guildcraft_open(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft; g:Toggle()
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        assert(GetTradeskillRepeatCount()==1 and not g:CaptureWaitReason())
        for t=1,12 do clock=t; g:CaptureTick(clock) end
        assert(#openedLinks==2 and g:CaptureQueueCounts()==0)
        assert(g.window:IsShown() and g.members.Dave and g.members.Eve)
        ''')

    def test_import_button_progress_queue_names_and_completion(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; g:Toggle()
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        epoch=epoch+1
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        g:RefreshStatus(); assert(g.window.importButton.text:GetText()=='Import (2)')
        local b=g.window.importButton
        assert(b.point[2]+b:GetWidth()+6==g.window.online.point[2],'toolbar stays aligned without overlap')
        b.scripts.OnEnter(b); assert(table.concat(GameTooltip.lines,' '):find('one at a time',1,true))
        combat=true; b.scripts.OnClick()
        local w=g.window.importPanel
        assert(w:IsShown() and #openedLinks==0 and g.manualCapture and not g.db.autoLinks)
        assert(w.summary:GetText():find('0 / 2',1,true) and w.state:GetText():find('combat',1,true))
        assert(w.rows[1].name:GetText()=='Dave - Alchemy' and w.rows[2].name:GetText()=='Eve - Alchemy')
        assert(w.activity:GetText()=='WAITING')
        local pass=g.captureProgress
        b.scripts.OnClick(); assert(g.captureProgress==pass,'reopening must not reset an active pass')
        w:Hide(); combat=false
        clock=1; g:CaptureTick(clock); b.scripts.OnClick()
        assert(g.captureProgress==pass and w.current:GetText():find('Dave',1,true))
        local p0=w.steps[1].bar.fill.point
        clock=1.2; w.scripts.OnUpdate(w,0.1)
        assert(w.steps[1].bar.fill.point[2]~=p0[2],'indeterminate loading has visible activity')
        clock=2; g:CaptureTick(clock); g:RefreshStatus()
        assert(w.steps[1].text:GetText()=='100% - done' and w.steps[2].text:GetText()=='100% - done')
        for t=3,12 do clock=t; g:CaptureTick(clock); g:RefreshStatus() end
        assert(not pass.running and not g.manualCapture and not g.importJob)
        assert(w.summary:GetText():find('100%',1,true) and w.summary:GetText():find('0 left',1,true))
        assert(w.counts:GetText():find('2 read',1,true) and w.rows[1].state:GetText()=='Read')
        assert(g.window.importButton.text:GetText()=='Import (0)' and not g.db.autoLinks)
        assert(w.steps[4].text:GetText()=='100% - done')
        assert(g.members.Dave and g.members.Eve,'progress preserves scanned ownership')
        w:Hide(); b.scripts.OnClick()
        assert(g.captureProgress==pass and w.counts:GetText():find('2 read',1,true),'an empty queue can reopen the completed results')
        ''')

    def test_import_progress_partial_data_failure_retry_and_context_isolation(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; g:Toggle()
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        local getReagent=GetTradeSkillReagentItemLink
        function GetTradeSkillReagentItemLink(i,j) if i==2 then return nil end return getReagent(i,j) end
        g:OpenImportProgress()
        local w=g.window.importPanel
        clock=1; g:CaptureTick(clock); clock=2; g:CaptureTick(clock); g:RefreshStatus()
        local item=g.importJob.progress
        assert(item.rows==2 and item.read==1)
        assert(w.steps[3].text:GetText():find('50%',1,true))
        assert(w.summary:GetText():find('0 / 1',1,true),'incomplete recipes must not count as a saved link')
        for t=3,20 do clock=t; g:CaptureTick(clock); g:RefreshStatus() end
        assert(not g.captureProgress.running and item.state=='failed' and g:CaptureQueueCounts()==1)
        assert(w.counts:GetText():find('1 unsuccessful',1,true) and w.state:GetText():find('unread',1,true))
        assert(w.steps[4].text:GetText():find('0%',1,true),'a failed read cannot claim to be saved')
        w.rows[1].scripts.OnEnter(w.rows[1]); assert(table.concat(GameTooltip.lines,' '):find('in time',1,true))
        GetTradeSkillReagentItemLink=getReagent
        g:OpenImportProgress()
        assert(g.captureProgress.items[item.id]~=item,'retry starts a fresh pass')
        for t=21,28 do clock=t; g:CaptureTick(clock); g:RefreshStatus() end
        assert(g:CaptureQueueCounts()==0 and w.summary:GetText():find('100%',1,true))
        guild='Another guild'; g:UpdateContext(); g:RefreshStatus()
        assert(not g.captureProgress and not g.importJob)
        assert(w.counts:GetText():find('0 read',1,true) and not w.rows[1]:IsShown())
        assert(not w.current:GetText():find('Dave',1,true),'the previous guild must never remain in the queue UI')
        ''')

    def test_import_progress_scrolls_all_links_and_handles_new_and_unknown_owners(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; g:Toggle(); combat=true
        for i=1,10 do
            epoch=epoch+1
            g:CaptureChat('|Htrade:2259:300:300:D4:AAA'..i..'|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        end
        g:OpenImportProgress(); local w=g.window.importPanel
        assert(#g.captureProgress.order==10 and w.maxOffset==4 and w.scrollbar:IsShown())
        w.rows[1].scripts.OnEnter(w.rows[1]); local previous=w.rows[1].item
        w.scrollbar:SetValue(4)
        assert(w.rows[1].item~=previous and w.range:GetText():find('5 - 10 of 10',1,true))
        assert(w.rows[6].item==g.captureProgress.order[10])
        epoch=epoch+1
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Dave')
        clock=1; g:CaptureTick(clock); g:RefreshStatus(); g:ScrollImportQueue(100)
        assert(#g.captureProgress.order==11 and w.maxOffset==5)
        assert(w.rows[6].name:GetText()=='Owner pending - Alchemy')
        w.rows[6].scripts.OnEnter(w.rows[6])
        assert(table.concat(GameTooltip.lines,' '):find('Shared by: Dave',1,true))
        local first=g.captureProgress.order[1]
        g.store.inbox[first.id].state='scanned'
        g:UpdateCaptureProgressQueue(); g:RefreshStatus()
        assert(first.state=='done' and w.summary:GetText():find('1 / 11',1,true))
        assert(#openedLinks==0 and not g.db.autoLinks)
        for i=1,10 do g.store.inbox[g.captureProgress.order[i].id].state='scanned' end
        combat=false
        for t=2,10 do clock=t; g:CaptureTick(clock); g:RefreshStatus() end
        local forwarded=g.captureProgress.order[11]
        assert(forwarded.owner=='Eve' and forwarded.postedBy=='Dave' and forwarded.state=='done')
        assert(w.rows[6].name:GetText()=='Eve - Alchemy','owner replaces the placeholder only after identification')
        g:CaptureChat('|Htrade:2259:300:300:D4:BBBB|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        clock=11; g:OpenImportProgress(); assert(g.importJob)
        g:CaptureChat('|Htrade:2259:300:300:E5:BBBB|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        clock=11.1; g:CaptureTick(clock); g:RefreshStatus()
        assert(#g.captureProgress.order==2,'new arrivals appear while the current link is still loading')
        assert(g:CaptureQueueCounts()==2)
        guild='Elsewhere'; g:UpdateContext(); g:RefreshStatus()
        assert(not g.importJob and not g.captureProgress and not g.manualCapture)
        assert(not w.rows[1]:IsShown(),'switching guild mid-read clears the live queue')
        ''')

    def test_real_busy_states_report_correct_reason_and_resume(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        combat=true; g:ImportNextLink(true)
        assert(prints[#prints]:find('combat',1,true) and not prints[#prints]:find('window',1,true))
        combat=false; casting=true; assert(g:CaptureWaitReason():find('cast',1,true))
        g:CaptureTick(2); assert(#openedLinks==0)
        casting=false; channeling=true; assert(g:CaptureWaitReason():find('cast',1,true))
        channeling=false; repeatCount=3; assert(g:CaptureWaitReason():find('queue',1,true))
        repeatCount=1; function IsShiftKeyDown() return true end
        assert(g:CaptureWaitReason():find('Shift',1,true))
        function IsShiftKeyDown() return false end
        for t=5,9 do clock=t; g:CaptureTick(clock) end
        assert(#openedLinks==1 and g:CaptureQueueCounts()==0)
        ''')

    def test_hidden_frame_cached_link_does_not_block_and_real_window_is_protected(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft
        TradeSkillFrame=CreateFrame('Frame'); TradeSkillFrame:Hide()
        linked=true; activeLink='trade:2259:300:300:D4:AAAA'; g.tradeOpen=true
        assert(not g:ProfessionWindowOpen(),'cached linked API data is not an open window')
        TradeSkillFrame:Show(); linked=false
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        g:ImportNextLink(true); assert(#openedLinks==0 and TradeSkillFrame:IsShown())
        assert(prints[#prints]:find('WoW',1,true) and prints[#prints]:find('GuildCraft can stay open',1,true))
        TradeSkillFrame:Hide()
        for t=5,10 do clock=t; g:CaptureTick(clock) end
        assert(#openedLinks==1 and g:CaptureQueueCounts()==0)
        ''')

    def test_combat_pause_does_not_expire_an_active_link_and_empty_queue_is_not_busy(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft
        combat=true; g:ImportNextLink(true)
        assert(prints[#prints]:find('No eligible',1,true),'an empty queue should not ask you to close a window')
        combat=false
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        clock=1; g:CaptureTick(clock); assert(g.importJob)
        combat=true; clock=2; g:CaptureTick(clock)
        clock=50; g:CaptureTick(clock); assert(g.importJob)
        combat=false; clock=51; g:CaptureTick(clock); clock=52; g:CaptureTick(clock)
        assert(not g.importJob and g:CaptureQueueCounts()==0)
        SlashCmdList.GUILDCRAFT('status'); assert(prints[#prints]:find('0 unread links',1,true))
        ''')

    def test_minimap_navigation_help_and_no_outgoing_messages(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local b=g.minimapButton
        assert(b and not g.window and not g.helpWindow)
        b.scripts.OnClick(b,'LeftButton'); assert(g.window:IsShown())
        b.scripts.OnClick(b,'LeftButton'); assert(not g.window:IsShown())
        b.scripts.OnClick(b,'RightButton'); assert(g.helpWindow:IsShown())
        assert(not g.window:IsShown(),'guide can open independently')
        for i,tab in ipairs(g.helpWindow.tabs) do
            tab.scripts.OnClick(tab)
            assert(g.helpWindow.page==i and g.helpWindow.scroll.scroll==0)
            assert(g.helpWindow.sections[1].body:GetText()~='')
        end
        assert(g.helpWindow.sections[2].body:GetText():find('/gc sync',1,true))
        b.scripts.OnClick(b,'RightButton'); assert(not g.helpWindow:IsShown())
        SlashCmdList.GUILDCRAFT('help'); assert(g.helpWindow:IsShown())
        g.helpWindow:Hide(); SlashCmdList.GUILDCRAFT('?'); assert(g.helpWindow:IsShown())
        g.helpWindow:Hide(); g.window.helpButton.scripts.OnClick(); assert(g.helpWindow:IsShown())
        assert(#sent==0 and #whispers==0 and #chatlinks==0,'navigation must not communicate')
        ''')

    def test_minimap_drag_persists_and_respects_button_collectors(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; local b=g.minimapButton
        b.scripts.OnDragStart(b); assert(b.scripts.OnUpdate)
        b.scripts.OnUpdate(b); b.scripts.OnDragStop(b)
        assert(not b.scripts.OnUpdate and g.db.minimapAngle==0)
        assert(b.point[4]==75 and b.point[5]==0)
        function GetMinimapShape() return 'SQUARE' end
        g.db.minimapAngle=45; g:PositionMinimapButton()
        assert(math.abs(b.point[4]-75)<0.001 and math.abs(b.point[5]-75)<0.001)
        b:SetParent(CreateFrame('Frame')); b:SetPoint('CENTER',0,0)
        local placement=b.point
        g:PositionMinimapButton(); b.scripts.OnDragStart(b)
        assert(b.point==placement and not b.scripts.OnUpdate,'collector owns position and drag')
        ''')
        relog(lua)
        lua.execute('assert(GuildCraft.db.minimapAngle==45)')

    def test_scanner_merge_linked_uncached_and_stable_revision(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local p=g.character.professions['2259']
        assert(g:Count(p.recipes)==2 and p.recipes.s900001.itemID==900002)
        local revision=p.revision; epoch=epoch+90; g:Scan(); assert(p.revision==revision)
        recipes={recipes[3]}; g:Scan(); p=g.character.professions['2259']; assert(g:Count(p.recipes)==2,'filters must not remove recipes')
        recipes[1].name='Changed'; linked=true; g:Scan(); assert(p.recipes.s2330.name=='Lesser Potion')
        linked=false; uncached=true; g:Scan(); assert(p.recipes.s2330.name=='Lesser Potion')
        assert(g.scanAt~=nil,'uncached reagents should retry')
        ''')

    def test_format_roundtrip_and_reject_invalid(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local data=g:Encode(g.character.professions['2259']); local p=g:Decode(data)
        assert(p.recipes.s900001.name=='Custom Potion % ~ ^')
        assert(g:Encode(p)==data and p.recipes.s900001.reagents[1].count==2)
        assert(not g:Decode('P~Name~-1~300~0~icon'))
        assert(not g:Decode('P~Name~10~300~0~icon^R~key~Name~icon~Cat~nan~0~1~1~'))
        assert(not g:Decode('P~Name~10~300~0~icon^X~hello'))
        assert(not g:Decode('P~Name|Hbad~10~300~0~icon'))
        ''')

    def test_two_clients_sync_and_catalogue(self):
        alice, bob = client(scan=True), client('Bob')
        packets = network({'Alice': alice, 'Bob': bob})
        self.assertTrue(any(message.startswith('D~') for _, message in packets))
        bob.execute('''
        local g=GuildCraft; local p=g.members.Alice.professions['2259']; assert(g:Count(p.recipes)==2)
        local _,list=g:GetCatalogue('2259','custom alice',true,false)
        assert(#list==1 and list[1].crafters[1].name=='Alice')
        g.roster.Alice.online=false
        local _,offline=g:GetCatalogue('2259','',true,false); assert(#offline==0)
        local _,cached=g:GetCatalogue('2259','',false,false); assert(#cached==2)
        local _,mine=g:GetCatalogue('2259','',false,true); assert(#mine==0)
        ''')

    def test_interrupted_transfer_is_atomic_and_retry_works(self):
        alice, bob = client(scan=True), client('Bob')
        network({'Alice': alice, 'Bob': bob})
        alice.execute("recipes[2].name='Updated potion'; epoch=epoch+1; GuildCraft:Scan(); GuildCraft:QueueSnapshot('2259')")
        network({'Alice': alice, 'Bob': bob}, steps=80, start=140,
                drop=lambda sender, receiver, msg: sender == 'Alice' and msg.startswith('D~') and '~2~' in msg)
        bob.execute("assert(GuildCraft.members.Alice.professions['2259'].recipes.s900001.name=='Custom Potion % ~ ^')")
        alice.execute("clock=200; GuildCraft:QueueSnapshot('2259')")
        network({'Alice': alice, 'Bob': bob}, start=400)
        bob.execute("assert(GuildCraft.members.Alice.professions['2259'].recipes.s900001.name=='Updated potion')")

    def test_foreign_whispers_and_guild_isolation(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft
        g:Receive(g.prefix,'W~2259','WHISPER','Stranger'); assert(#g.transfers==0)
        g:Receive(g.prefix,'X','WHISPER','Bob'); assert(g.members.Alice)
        g:QueueSnapshot('2259'); assert(#g.transfers==1)
        guild='Another Guild'; g:UpdateContext(); assert(#g.transfers==0 and g:Count(g.members)==1)
        guild=nil; g:UpdateContext(); g:RequestSync(); assert(#g.controls==0)
        ''')

    def test_unlearned_profession_manifest_and_collapsed_skills(self):
        alice, bob = client(scan=True), client('Bob')
        network({'Alice': alice, 'Bob': bob})
        alice.execute('''
        skillLines={{'Professions',true,false,0},{'Defense',false,true,100}}
        GuildCraft:PruneProfessions(); assert(GuildCraft.character.professions['2259'])
        skillLines={{'Professions',true,true,0},{'Defense',false,true,100}}
        GuildCraft:PruneProfessions(); assert(not GuildCraft.character.professions['2259'])
        GuildCraft:Announce()
        ''')
        network({'Alice': alice, 'Bob': bob}, start=140)
        bob.execute("assert(not GuildCraft.members.Alice or not GuildCraft.members.Alice.professions['2259'])")

    def test_ui_empty_populated_and_interactions(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; g:Toggle(); assert(g.window:IsShown() and g.window.summaryPanel:IsShown())
        assert(g.window.summaryPanel.empty:IsShown() and not g.window.detailPanel:IsShown())
        g.tradeOpen=true; g:Scan(); g:RefreshUI()
        assert(not g.window.summaryPanel.empty:IsShown() and #g.window.summaryPanel.cards==1)
        local card=g.window.summaryPanel.cards[1]; card.scripts.OnClick(card)
        assert(not g.window.summaryPanel:IsShown() and g.window.detailPanel:IsShown())
        assert(not g.window.empty:IsShown()); assert(g.window.detail.output.recipe)
        assert(#g.window.detail.reagentRows>0 and #g.window.detail.crafterRows==1)
        g.query='does not exist'; g:RefreshUI(); assert(g.window.empty:IsShown() and g.window.detail.empty:IsShown())
        g.query=''; g:RefreshUI(); g:Toggle(); assert(not g.window:IsShown()); g:Toggle()
        assert(g.window:IsShown()); assert(#sent==0 and #whispers==0)
        local copy=g:Decode(g:Encode(g.character.professions['2259']))
        g.members.Bob={professions={['2259']=copy}}; g:RefreshUI()
        local d=g.window.detail
        for _,row in ipairs(d.crafterRows) do if row.crafter.name=='Bob' then row.scripts.OnClick(row) end end
        assert(#whispers==1 and whispers[1]=='Bob' and #sent==0)
        g.window.detailScroll:SetVerticalScroll(300)
        g.window.summaryButton.scripts.OnClick(g.window.summaryButton)
        assert(g.window.summaryPanel:IsShown() and not g.window.recipePanel:IsShown())
        local category=g.window.profRows[1]; category.scripts.OnClick(category)
        assert(not g.showSummary and g.window.detailScroll.scroll==0)
        ''')

    def test_departed_members_verified_archived_and_restored_without_data_loss(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft
        g:PublishProfession('Dave','2259',g:Copy(g.character.professions['2259']),'link',{observedAt=epoch})
        local id=g:RecordID('Dave','2259','Alice'); local saved=g.records[id]
        assert(g:IsMemberVisible('Dave'))
        table.remove(roster,4)
        completeRoster=false; g:UpdateRoster(); assert(not g:MemberState('Dave').inactive)
        completeRoster=true; clock=1; g:UpdateRoster()
        assert(not g:IsMemberVisible('Dave') and not g:MemberState('Dave').inactive)
        clock=2; g:UpdateRoster(); assert(not g:MemberState('Dave').inactive)
        clock=7; g:UpdateRoster(); assert(g:MemberState('Dave').inactive)
        assert(g.members.Dave and g.records[id]==saved,'archive must retain recipes and observations')
        g:ToggleMemberPin('Dave'); assert(not g:IsMemberVisible('Dave'))
        local _,list=g:GetCatalogue('2259','Dave',false,false); assert(#list==0)
        roster[#roster+1]={'Dave',false}; clock=10; g:UpdateRoster()
        assert(g:IsMemberVisible('Dave') and not g:MemberState('Dave').inactive)
        assert(g:MemberState('Dave').pinned and g.records[id]==saved)
        g:SetMemberHidden('Dave',true); g:UpdateRoster(); assert(not g:IsMemberVisible('Dave'))
        g:SetMemberHidden('Dave',false); assert(g:IsMemberVisible('Dave'))
        g:SetMemberHidden('Dave',true)
        ''')
        relog(lua)
        lua.execute("assert(GuildCraft:MemberState('Dave').pinned and not GuildCraft:IsMemberVisible('Dave') and GuildCraft.members.Dave)")

    def test_partial_roster_interrupts_verification_and_filter_restored(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; g.members.Stranger={professions={['2259']=g:Copy(g.character.professions['2259'])}}
        clock=1; g:UpdateRoster()
        completeRoster=false; clock=8; g:UpdateRoster()
        completeRoster=true; clock=16; g:UpdateRoster()
        assert(not g:MemberState('Stranger').inactive and not g:IsMemberVisible('Stranger'))
        completeRoster=false; g:VerifyGuildMembers(); assert(completeRoster)
        clock=42; g:MembershipTick(clock); assert(not completeRoster and not g.rosterVerification)
        assert(g.members.Stranger and not g:MemberState('Stranger').inactive)
        guild='Another Guild'; g:UpdateContext(); clock=45; g:MembershipTick(clock)
        assert(g.rosterVerification and completeRoster,'login/context change checks the full roster automatically')
        guild=nil; g:UpdateContext(); assert(not completeRoster and not g.rosterVerification)
        ''')

    def test_characters_confirmation_export_filter_and_guild_isolation(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft
        g:PublishProfession('Dave','2259',g:Copy(g.character.professions['2259']),'link',{observedAt=epoch})
        g:ToggleCharacters(); local w=g.charactersWindow
        local row
        for _,r in ipairs(w.rows) do if r.entry and r.entry.name=='Dave' then row=r end end
        assert(row and row.professions:GetText()=='Alchemy')
        row.hide.scripts.OnClick(); assert(w.pendingHide and g:IsMemberVisible('Dave'))
        w.cancel.scripts.OnClick(); assert(not w.pendingHide and g:IsMemberVisible('Dave'))
        row.hide.scripts.OnClick(); w.confirm.scripts.OnClick()
        assert(not g:IsMemberVisible('Dave') and g.members.Dave)
        for _,m in ipairs(GuildCraftAPI.GetSnapshot().members) do assert(m.name~='Dave') end
        row.hide.scripts.OnClick(); assert(g:IsMemberVisible('Dave'))
        row.hide.scripts.OnClick(); guild='Another Guild'; g:UpdateContext(); w.confirm.scripts.OnClick()
        assert(not g:MemberState('Dave').hidden,'pending confirmation cannot affect another guild')
        ''')

    def test_character_columns_sort_both_directions_numeric_versions_and_unknown_last(self):
        lua=client()
        lua.execute('''
        local g=GuildCraft; g.members={}; g.roster={}; g.verifiedMembers={}
        local function Add(name,key,profession,version,checked,status)
            g.members[name]={professions={[key]={name=profession,recipes={}}}}
            g.roster[name]={online=status==1}
            g.verifiedMembers[name]=status<=2 and true or nil
            local state=g:MemberState(name); state.checkedAt=checked
            state.inactive=status==4; state.hidden=status==5
            if version then g.store.clientVersions[name]={version=version,seenAt=epoch} end
        end
        Add('Anna','3908','Tailoring','0.9.9',200,1)
        Add('Berta','2259','Alchemy','0.10.0',100,2)
        Add('Clara','2018','Blacksmithing','0.10.0-test.2',300,3)
        Add('Dora','2259','Alchemy','0.10.0-test.10',400,4)
        Add('Elsa','4036','Engineering',nil,nil,5)
        local function Order(field,descending)
            g.db.characterSort=field; g.db.characterSortDescending=descending
            local names={}; local list,counts=g:GetCharacterList('')
            assert(counts.total==5 and counts.online==1 and counts.inactive==1 and counts.hidden==1)
            for _,e in ipairs(list) do names[#names+1]=e.name end
            return table.concat(names,',')
        end
        assert(Order('name',false)=='Anna,Berta,Clara,Dora,Elsa')
        assert(Order('name',true)=='Elsa,Dora,Clara,Berta,Anna')
        assert(Order('status',false)=='Anna,Berta,Clara,Dora,Elsa')
        assert(Order('status',true)=='Elsa,Dora,Clara,Berta,Anna')
        assert(Order('professions',false)=='Berta,Dora,Clara,Elsa,Anna')
        assert(Order('professions',true)=='Anna,Elsa,Clara,Berta,Dora')
        assert(Order('version',false)=='Anna,Clara,Dora,Berta,Elsa')
        assert(Order('version',true)=='Berta,Dora,Clara,Anna,Elsa')
        assert(Order('checked',false)=='Berta,Anna,Clara,Dora,Elsa')
        assert(Order('checked',true)=='Dora,Clara,Anna,Berta,Elsa')
        g:MemberState('Dora').pinned=true
        assert(Order('name',false)=='Dora,Anna,Berta,Clara,Elsa')
        g.db.characterPinsFirst=false
        assert(Order('name',false)=='Anna,Berta,Clara,Dora,Elsa')
        local list,counts=g:GetCharacterList('Alchemy'); assert(#list==2 and counts.total==5)
        g:ToggleCharacters(); local w=g.charactersWindow
        w.headers.version.scripts.OnClick(); assert(g.db.characterSort=='version' and not g.db.characterSortDescending)
        w.headers.version.scripts.OnClick(); assert(g.db.characterSortDescending and w.headers.version.arrow:GetText()=='v')
        ''')
        relog(lua)
        lua.execute("local f,d,p=GuildCraft:CharacterSortSettings(); assert(f=='version' and d and not p,'sort and pin grouping persist across reload')")

    def test_characters_scroll_search_hover_confirmation_and_row_reuse(self):
        lua=client(scan=True)
        lua.execute('''
        local g=GuildCraft; local prof=g.character.professions['2259']; local original=g:Encode(prof)
        local records=g:Count(g.records)
        for i=1,30 do
            local name=string.format('Crafter%02d',i)
            g.members[name]={professions={['2259']=g:Copy(prof)}}
            g.verifiedMembers[name]=true; g.roster[name]={online=true}
        end
        g:ToggleCharacters(); local w=g.charactersWindow
        assert(#w.rows==7 and w.maxOffset==24 and w.scrollbar:IsShown())
        local frameCount=#frames; local row=w.rows[1]
        mouseFocus=row; row.scripts.OnEnter(); assert(GameTooltip.lines[1]=='Alice')
        w.scripts.OnMouseWheel(w,-1)
        assert(w.offset==3 and w.scrollbar:GetValue()==3 and row.entry.name=='Crafter03')
        assert(GameTooltip.lines[1]=='Crafter03','hover follows the new row without moving the mouse')
        w.scrollbar:SetValue(100); assert(w.offset==24 and w.rows[7].entry.name=='Crafter30')
        w.scrollUp.scripts.OnClick(); assert(w.offset==23)
        w.scrollDown.scripts.OnClick(); assert(w.offset==24)
        row=w.rows[1]; local target=row.entry.name
        row.hide.scripts.OnClick(); assert(w.pendingHide.name==target)
        w.headers.name.scripts.OnClick(); assert(w.offset==0 and w.rows[1].entry.name=='Crafter30')
        assert(w.pendingHide.name==target,'sorting must not retarget confirmation')
        w.confirm.scripts.OnClick(); assert(g:MemberState(target).hidden and not g:MemberState('Crafter30').hidden)
        w.search:SetText('Crafter30'); w.search.scripts.OnTextChanged(w.search)
        assert(w.maxOffset==0 and w.offset==0 and not w.scrollbar:IsShown() and w.rows[1].entry.name=='Crafter30')
        assert(not w.rows[2]:IsShown())
        w.search:SetText('no match'); w.search.scripts.OnTextChanged(w.search)
        assert(not w.rows[1]:IsShown() and not GameTooltip:IsShown())
        w.search:SetText(''); w.search.scripts.OnTextChanged(w.search)
        for i=1,24 do w.scrollbar:SetValue(i) end
        assert(#frames==frameCount,'scrolling reuses seven rows instead of creating one frame per character')
        assert(g:Count(g.records)==records and g:Encode(prof)==original,'browsing never removes profession information')
        ''')

    def test_character_rows_retain_full_professions_membership_versions_and_dates(self):
        lua=client(scan=True)
        lua.execute(r'''
        local g=GuildCraft; local profs={}
        for key,name in pairs({['2259']='Alchemy',['2018']='Blacksmithing',['7411']='Enchanting',['4036']='Engineering',
            ['2108']='Leatherworking',['3908']='Tailoring',['2550']='Cooking',['3273']='First Aid'}) do
            profs[key]={name=name,recipes={}}
        end
        g.members.Bob={professions=profs}; local state=g:MemberState('Bob'); state.pinned=true; state.checkedAt=epoch
        g.store.clientVersions.Bob={version='0.8.2',seenAt=epoch-100}; g.sessionClientVersions.Bob=nil
        g:ToggleCharacters(); local w=g.charactersWindow; local row=w.rows[1]
        assert(row.entry.name=='Bob' and row.pinMarker:GetText()=='Pinned')
        assert(row.state:GetText()=='Guild member - online' and row.version:GetText()=='v0.8.2 (cached)')
        assert(row.checked:GetText():find(date('%d %b %Y',epoch),1,true))
        row.scripts.OnEnter(); local tooltip=table.concat(GameTooltip.lines,'\n')
        for _,p in pairs(profs) do
            assert(row.professions:GetText():find(p.name,1,true) and tooltip:find(p.name,1,true))
        end
        assert(tooltip:find('Roster check: '..date('%d %b %Y %H:%M',epoch),1,true))
        assert(tooltip:find('Reported: '..date('%d %b %Y %H:%M',epoch-100),1,true))
        for _,element in ipairs({row.name,row.state,row.professions,row.version,row.checked,row.pin,row.hide}) do
            local p=element.point; local x,y
            if type(p[2])=='number' then x,y=p[2],p[3] else x,y=p[4],p[5] end
            assert(x>=0 and x+element:GetWidth()<=row:GetWidth())
            assert(-y>=0 and -y+element:GetHeight()<=row:GetHeight())
        end
        w.pinsFirst.scripts.OnClick(); assert(g.db.characterPinsFirst==false)
        w.pinsFirst.scripts.OnClick(); assert(g.db.characterPinsFirst==true and w.rows[1].entry.name=='Bob')
        ''')

    def test_multiple_links_close_lingering_frame_and_clear_stale_busy_state(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft
        TradeSkillFrame=CreateFrame('Frame'); TradeSkillFrame:Hide()
        local open=SetItemRef
        function SetItemRef(...) open(...); TradeSkillFrame:Show() end
        function HideUIPanel(frame) frame:Hide() end
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        epoch=epoch+1
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        for t=1,7 do clock=t; g:CaptureTick(clock) end
        assert(g.members.Dave and g.members.Eve and closeCount==2)
        assert(not TradeSkillFrame:IsShown() and not g.importJob)
        for _,entry in pairs(g.store.inbox) do assert(entry.state=='scanned') end
        g.tradeOpen=true; assert(not g:ProfessionWindowOpen(),'late events cannot permanently block the queue')
        ''')

    def test_manual_link_queue_waits_and_drains_with_auto_disabled(self):
        lua = client()
        lua.execute('''
        local g=GuildCraft; g.db.autoLinks=false
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        combat=true; g:ImportNextLink(true); assert(g.manualCapture and #openedLinks==0)
        combat=false
        for t=1,12 do clock=t; g:CaptureTick(clock) end
        assert(closeCount==2 and not g.manualCapture and not g.importJob)
        ''')

    def test_failed_link_does_not_starve_later_links_and_unsupported_ignored(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft; local open=SetItemRef
        function SetItemRef(raw,...) if not raw:find(':D4:',1,true) then open(raw,...) end end
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        epoch=epoch+1
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        g:CaptureChat('|Htrade:2842:300:300:D4:AAAA|h[Poisons]|h','Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xD4')
        assert(g:Count(g.store.inbox)==2)
        for t=1,23 do clock=t; g:CaptureTick(clock) end
        assert(g.members.Eve and next(g.members.Eve.professions['2259'].recipes))
        assert(#openedLinks==1,'failed oldest link must yield to the next untried link')
        ''')

    def test_temporarily_empty_roster_keeps_offline_collection(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; g.members.Offline={professions={}}
        roster={}; g:UpdateRoster(); assert(g.members.Offline and g.roster.Alice)
        ''')

    def test_enchantment_without_output_item(self):
        alice, bob = client(), client('Bob')
        alice.execute('''
        profession='Enchanting'; skillLines={{'Enchanting',false,true,300}}
        recipes={{name='Enchant Chest',kind='optimal',spell=900100,reagents={{id=10940,name='Dust',count=2}}}}
        GuildCraft.tradeOpen=true; GuildCraft:Scan()
        ''')
        network({'Alice': alice, 'Bob': bob})
        bob.execute('''
        local g=GuildCraft; local p=g.members.Alice.professions['7411']
        assert(p.recipes.s900100.itemID==0 and p.recipes.s900100.spellID==900100)
        g:Toggle(); g:SelectProfession('7411'); assert(g.window.detail.output.link:find('enchant:900100',1,true))
        assert(g.window.detail.recipeButton.link:find('enchant:900100',1,true))
        ''')

    def test_auto_capture_without_addon_waits_and_restores_filters(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft
        local msg='Crafting! |cffffd000|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h|r'
        g:CaptureChat(msg,'Dave',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0x00000000000000D4')
        assert(g:Count(g.store.inbox)==1 and not g.character.professions['2259'])
        combat=true; g:CaptureTick(5); assert(#openedLinks==0)
        combat=false; g.tradeOpen=true; g:CaptureTick(10); assert(#openedLinks==0)
        g.tradeOpen=false; filterName='saved filter'; slotFilter=1; classFilter=1; minLevel=10; maxLevel=20
        clock=15; g:CaptureTick(clock); assert(#openedLinks==1 and g.importJob)
        clock=16; g:CaptureTick(clock); assert(filterName==nil and slotFilter==0)
        clock=17; g:CaptureTick(clock)
        assert(not g.importJob and closeCount==1)
        assert(filterName=='saved filter' and slotFilter==1 and classFilter==1 and minLevel==10 and maxLevel==20)
        assert(g:Count(g.members.Dave.professions['2259'].recipes)==2)
        assert(not g.character.professions['2259'],'linked skills must never become your own')
        local r=g.members.Dave.professions['2259'].recipes.s900001
        assert(r.source=='link' and r.observer=='Alice')
        ''')

    def test_forwarded_link_uses_owner_and_user_switch_is_not_closed(self):
        lua = client(auto_links=True)
        lua.execute('''
        local g=GuildCraft
        g:CaptureChat('|Htrade:2259:300:300:D4:AAAA|h[Alchemy]|h','Bob',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xB0')
        clock=5; g:CaptureTick(clock); clock=6; g:CaptureTick(clock); clock=7; g:CaptureTick(clock)
        assert(g.members.Dave and not g.members.Bob,'forwarder is not the crafter')
        g:CaptureChat('|Htrade:2259:300:300:E5:AAAA|h[Alchemy]|h','Eve',nil,nil,nil,nil,nil,nil,nil,nil,nil,'0xE5')
        clock=15; g:CaptureTick(clock); assert(g.importJob)
        activeLink='trade:2259:300:300:D4:BBBB'; linkedOwner='Dave'; g.tradeOpen=true
        clock=16; g:CaptureTick(clock)
        assert(not g.importJob and closeCount==1 and g.tradeOpen,'a manually selected window must stay open')
        assert(not g:ParseTradeLink('trade:2259:300:300:0:AAAA'))
        assert(not g:ParseTradeLink('trade:2259:999:300:D4:AAAA'))
        ''')

    def test_independent_observers_converge_then_relay_to_third_client(self):
        alice, bob, carol = client(scan=True), client('Bob', scan=True), client('Carol')
        alice.execute('''
        local g=GuildCraft; local p=g:Copy(g.character.professions['2259']); p.recipes.s2330=nil
        g:PublishProfession('Dave','2259',p,'link',{observedAt=epoch})
        ''')
        bob.execute('''
        local g=GuildCraft; local p=g:Copy(g.character.professions['2259']); p.recipes.s900001=nil
        g:PublishProfession('Dave','2259',p,'link',{observedAt=epoch+10})
        ''')
        network({'Alice': alice, 'Bob': bob}, steps=260)
        for lua in (alice, bob):
            lua.execute("assert(GuildCraft:Count(GuildCraft.members.Dave.professions['2259'].recipes)==2)")
        network({'Bob': bob, 'Carol': carol}, steps=360, start=260)
        carol.execute('''
        local p=GuildCraft.members.Dave.professions['2259']
        assert(GuildCraft:Count(p.recipes)==2)
        assert(p.recipes.s900001.observer=='Alice' and p.recipes.s2330.observer=='Bob')
        ''')
        packets = network({'Bob': bob, 'Carol': carol}, steps=180, start=620)
        self.assertFalse(any(message.startswith(('D~', 'B~', 'W~')) for _, message in packets),
                         'periodic manifests must not resend unchanged recipe collections')

    def test_later_complete_view_and_relayed_reset_block_stale_recipes(self):
        alice, bob = client(scan=True), client('Bob', scan=True)
        alice.execute('''
        local g=GuildCraft
        g:PublishProfession('Dave','2259',g.character.professions['2259'],'link',{observedAt=epoch})
        ''')
        bob.execute('''
        local g=GuildCraft; local p=g:Copy(g.character.professions['2259']); p.recipes.s900001=nil
        g:PublishProfession('Dave','2259',p,'link',{observedAt=epoch+10,complete=true})
        ''')
        network({'Alice': alice, 'Bob': bob}, steps=260)
        alice.execute("assert(GuildCraft:Count(GuildCraft.members.Dave.professions['2259'].recipes)==1)")
        dave = client('Dave')
        network({'Bob': bob, 'Dave': dave}, steps=260, start=260)
        dave.execute("epoch=epoch+50; GuildCraft:ResetMine()")
        network({'Bob': bob, 'Dave': dave}, steps=260, start=520)
        relog(alice)
        network({'Alice': alice, 'Bob': bob}, steps=260, start=780)
        for lua in (alice, bob):
            lua.execute("assert(not GuildCraft.members.Dave or not GuildCraft.members.Dave.professions['2259'])")

    def test_export_api_returns_copies_valid_json_and_is_opt_in(self):
        lua = client(scan=True)
        data = json.loads(lua.eval('GuildCraftAPI.GetJSON()'))
        self.assertEqual(data['schemaVersion'], 1)
        self.assertEqual(data['guild'], 'Test Guild')
        self.assertEqual(data['members'][0]['name'], 'Alice')
        self.assertEqual(len(data['members'][0]['professions'][0]['recipes']), 2)
        lua.execute('''
        assert(not GuildCraftExportJSON)
        local snapshot=GuildCraftAPI.GetSnapshot(); snapshot.members[1].professions[1].recipes[1].name='Changed'
        assert(GuildCraft.character.professions['2259'].recipes.s2330.name=='Lesser Potion')
        local count=0; local cb=function(event) count=count+1 end
        GuildCraftAPI.RegisterListener(cb); GuildCraft:Changed(); GuildCraft:ExportTick(5); assert(count==1)
        GuildCraftAPI.UnregisterListener(cb); GuildCraft:Changed(); GuildCraft:ExportTick(10); assert(count==1)
        GuildCraftAPI.EnableExport(true); assert(GuildCraftExportJSON)
        ''')
        exported = json.loads(lua.globals().GuildCraftExportJSON)
        self.assertEqual(exported['collector'], 'Alice')
        lua.execute("guild='Other Guild'; GuildCraft:UpdateContext(); GuildCraft:UpdateExport(true)")
        self.assertEqual(json.loads(lua.globals().GuildCraftExportJSON)['guild'], 'Other Guild')

    def test_partial_after_complete_keeps_old_recipe_dates(self):
        alice, bob = client(scan=True), client('Bob', scan=True)
        alice.execute('''
        local g=GuildCraft; local old=g:Copy(g.character.professions['2259'])
        old.recipes.s2330=nil
        g:PublishProfession('Dave','2259',old,'link',{observedAt=epoch,complete=true})
        local added=g:Copy(g.character.professions['2259']); added.recipes.s900001=nil
        g:PublishProfession('Dave','2259',added,'link',{observedAt=epoch+30})
        ''')
        bob.execute('''
        local g=GuildCraft; local current=g:Copy(g.character.professions['2259'])
        current.recipes.s900001=nil
        g:PublishProfession('Dave','2259',current,'link',{observedAt=epoch+20,complete=true})
        ''')
        network({'Alice': alice, 'Bob': bob}, steps=260)
        for lua in (alice, bob):
            lua.execute('''
            local p=GuildCraft.members.Dave.professions['2259']
            assert(not p.recipes.s900001,'an old recipe must not be made newer by a partial scan')
            assert(p.recipes.s2330 and p.recipes.s2330.observedAt==epoch+30)
            ''')

    def test_migration_of_previous_saved_directory(self):
        lua = client(before_login='''
        local p={name='Alchemy',rank=300,maxRank=300,scanned=epoch-100,icon='icon',recipes={
          s2330={name='Old potion',icon='icon',category='Potions',spellID=2330,itemID=118,
          minMade=1,maxMade=1,description='',reagents={}}}}
        GuildCraftDB={version=1,characters={},guilds={}}
        GuildCraftDB.guilds['Epoch'..string.char(31)..'Test Guild']={members={Dave={professions={['2259']=p}}}}
        ''')
        lua.execute('''
        local g=GuildCraft; assert(g.members.Dave.professions['2259'].recipes.s2330.name=='Old potion')
        assert(g.members.Dave.professions['2259'].recipes.s2330.source=='legacy')
        assert(g.store.members==nil and g.store.modelVersion==2)
        assert(g:LinkID('trade:2259:300:300:D4:AAAA')==g:LinkID('trade:2259:300:300:0x00000000000000d4:AAAA'))
        ''')
        relog(lua)
        lua.execute("assert(GuildCraft:Count(GuildCraft.records)==1 and GuildCraft.members.Dave)")

    def test_old_queued_link_cannot_erase_a_newer_observation(self):
        lua = client(scan=True)
        lua.execute('''
        local g=GuildCraft; local p=g:Copy(g.character.professions['2259'])
        g:PublishProfession('Dave','2259',p,'link',{observedAt=epoch+30})
        local earlier=g:Copy(p); earlier.recipes.s900001=nil
        g:PublishProfession('Dave','2259',earlier,'link',{observedAt=epoch,complete=true})
        assert(g:Count(g.members.Dave.professions['2259'].recipes)==2)
        assert(g.members.Dave.professions['2259'].recipes.s900001.observedAt==epoch+30)
        local newest=g:Copy(p); newest.recipes.s900001=nil
        g:PublishProfession('Dave','2259',newest,'link',{observedAt=epoch+50,complete=true})
        g:PublishProfession('Dave','2259',p,'link',{observedAt=epoch+10})
        assert(not g.members.Dave.professions['2259'].recipes.s900001)
        ''')


if __name__ == '__main__':
    unittest.main(verbosity=2)
