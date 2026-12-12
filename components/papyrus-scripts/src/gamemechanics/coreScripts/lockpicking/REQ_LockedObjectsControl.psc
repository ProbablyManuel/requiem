Scriptname REQ_LockedObjectsControl extends REQ_CoreScript
{provide centralized data and the lockpicking logic for interactions with locked doors and containers}

Function initScript(Int currentVersion, Int nevVersion)
EndFunction

Function shutdownScript(Int currentVersion, Int nevVersion)
    UnregisterForAllMenus()  ; Remove in Requiem 7.0.0
EndFunction

; called by the Activate entry points of the perk RFTI_Player_Lockpicking, which
; check the lock difficulty and whether the player has lockpicks
Function PickLock(ObjectReference target, Bool playerHasLockpicks, Int lockDifficulty)

    Int requiredExpertise = lockDifficulty * 2 - 1
    Int optimalExpertise = lockDifficulty * 2

    ; let's see how this lock fares against mighty Dovahkiin and his minions
    Int expertisePlayer = GetExpertise(Player)

    ; find the follower with the highest expertise
    Actor bestMinion = None
    Int expertiseBestMinion = 0
    Actor[] followers = followerControl.GetCurrentFollowers()
    Int i = 0
    While i < followers.Length
        If followers[i] != None
            Int expertise = GetExpertise(followers[i])
            If expertiseBestMinion < expertise || bestMinion == None
                expertiseBestMinion = expertise
                bestMinion = followers[i]
            EndIf
        EndIf
        i += 1
    EndWhile
    followerControl.SetLockpickMinion(bestMinion)

    Int nLockpicks = GetFollowerLockpickUsage(expertiseBestMinion >= optimalExpertise, lockDifficulty)

    Bool followerPicks = False
    If expertisePlayer >= requiredExpertise
        followerPicks = ShowOptionsPossibleForPlayer(expertiseBestMinion, bestMinion, requiredExpertise, nLockpicks)
    Else
        followerPicks = ShowOptionsImpossibleForPlayer(playerHasLockpicks, expertisePlayer, expertiseBestMinion, bestMinion, requiredExpertise, nLockpicks)
    EndIf

    ProcessPlayerChoice(followerPicks, nLockpicks, target, playerHasLockpicks)

EndFunction

; obtain the highest lockpick expertise of this actor
Int Function GetExpertise(Actor subject)
    Int expertise = subject.GetActorValue("lockpickingmod") As Int
    If expertise == 0 && subject.HasKeyword(LockpickUnperked)
        expertise = 1
    EndIf
    return expertise
EndFunction

;get the number of lockpicks the follower would need to spend
Int Function GetFollowerLockpickUsage(Bool isEasyTarget, Int lockDifficulty)
    Int base = 0
    Int scale = 0
    If isEasyTarget
        base = REQ_GV_Lockpick_NumLockPicks_OptBase.GetValue() As Int
        scale = REQ_GV_Lockpick_NumLockPicks_OptScale.GetValue() As Int
    Else
        base = REQ_GV_Lockpick_NumLockPicks_MinBase.GetValue() As Int
        scale = REQ_GV_Lockpick_NumLockPicks_MinScale.GetValue() As Int
    EndIf

    Return base + scale * lockDifficulty
EndFunction

;let the follower open the lock
Function MinionOpensLock(ObjectReference target, Int nLockpicks)
    ; only the lockpicking packages need the crime gold, so it is determined
    ; after the player's decision to not delay the message
    followerControl.lockpickCrimeGold = GetCrimeGold(target, Player.GetActorBase())
    followerControl.SetLockpickTarget(target)
    nLockPicksToUse = nLockPicks
    followerControl.StartLockpicking()
EndFunction

Int Function GetTrespassCrimeGold()
    ; unfortunately I have no clue how to get the crime value associated with
    ; trespassing for a specific crime faction, but Requiem anyway uses the
    ; same bounties in all holds, so this works fine unless someone adds
    ; a faction with non-standard steal or trespass bounties
    Float crimeValue = Game.GetGameSettingInt("iCrimeGoldTrespass") as Float
    crimeValue = crimeValue / Game.GetGameSettingFloat("fCrimeGoldSteal")
    Return Math.ceiling(crimeValue)
EndFunction

; if the door/container belongs to another actor or a faction, only non
; law-abiding followers will do the task
Int Function GetCrimeGold(ObjectReference target, ActorBase intruder)
    ActorBase owner = target.GetActorOwner()
    If owner != None
        If owner == intruder
            Return 0
        EndIf
        followerControl.SetTargetOwner(owner, None)
        Return GetTrespassCrimeGold()
    EndIf
    Faction factionOwner = target.GetFactionOwner()
    If factionOwner != None
        followerControl.SetTargetOwner(None, factionOwner)
        Return GetTrespassCrimeGold()
    EndIf
    Cell parentCell = target.GetParentCell()
    ActorBase cellOwner = parentCell.GetActorOwner()
    If cellOwner != None && cellOwner != intruder
        followerControl.SetTargetOwner(cellOwner, None)
        Return GetTrespassCrimeGold()
    EndIf
    Faction cellFactionOwner = parentCell.GetFactionOwner()
    If cellFactionOwner != None
        followerControl.SetTargetOwner(None, cellFactionOwner)
        Return GetTrespassCrimeGold()
    EndIf
    Return 0
EndFunction

; the player can pick the lock but has no lockpicks, present him the available
; options, returns whether the follower should pick the lock
Bool Function ShowOptionsPossibleForPlayer(Int expertiseBestMinion, Actor bestMinion, Int requiredExpertise, Int nLockpicks)

    If bestMinion == None
        noLockpicks.Show()
        Return False
    ElseIf expertiseBestMinion < requiredExpertise
        noLockpicksTooComplexForFollower.Show()
        Return False
    EndIf

    If bestMinion.GetItemCount(lockpick) < nLockpicks
        noLockpicksFollowerLacksLockpicks.Show(nLockpicks)
        Return False
    EndIf
    Return noLockpicksFollowerCanPick.Show(nLockpicks) == 0

EndFunction

; the lock is impossible for the player, present him the available options,
; returns whether the follower should pick the lock
Bool Function ShowOptionsImpossibleForPlayer(Bool playerHasLockpicks, Int expertisePlayer, Int expertiseBestMinion, Actor bestMinion, Int requiredExpertise, Int nLockpicks)

    If bestMinion == None
        tooComplex.Show(requiredExpertise, expertisePlayer)
        Return False
    ElseIf expertiseBestMinion < requiredExpertise
        tooComplexWithFollower.Show(requiredExpertise)
        Return False
    EndIf

    If bestMinion.GetItemCount(lockpick) < nLockpicks
        tooComplexFollowerLacksLockpicks.Show(nLockpicks)
        Return False
    EndIf
    If playerHasLockpicks
        Utility.WaitMenuMode(0.3) ; an instant message box over the minigame feels abrupt
    EndIf
    Return tooComplexFollowerCanPick.Show(requiredExpertise, expertisePlayer, nLockpicks) == 0

EndFunction

Function ProcessPlayerChoice(Bool followerPicks, Int nLockpicks, ObjectReference target, Bool playerHasLockpicks)
    If followerPicks
        ; the activation opened the lockpicking menu if the player has lockpicks
        If playerHasLockpicks
            UI.InvokeString("Lockpicking Menu", "_global.skse.CloseMenu", "Lockpicking Menu")
        EndIf
        MinionOpensLock(target, nLockpicks)
    Else
        ; no lockpicking requested from minions, clear alias
        followerControl.ClearAliases()
    EndIf
EndFunction

; The properties below are also accessed by the REQ_LockpickControl script that
; is distributed by the Reqtificator to all doors and containers in the game.
; Storing the data here means we can avoid storing potentially changing
; properties on the persistent scripts attached to the object references, which
; simplifies future updates. The quest owning this alias can be restarted to
; refresh its properties, which can then be used on the objectrefs (with new
; script code) without having to flush the property values stored in the
; savegames.

GlobalVariable Property REQ_GV_Lockpick_NumLockPicks_MinBase Auto
GlobalVariable Property REQ_GV_Lockpick_NumLockPicks_MinScale Auto
GlobalVariable Property REQ_GV_Lockpick_NumLockPicks_OptBase Auto
GlobalVariable Property REQ_GV_Lockpick_NumLockPicks_OptScale Auto

Message Property tooComplex Auto
Message Property tooComplexWithFollower Auto
Message Property tooComplexFollowerLacksLockpicks Auto
Message Property tooComplexFollowerCanPick Auto

Message Property noLockpicks Auto
Message Property noLockpicksFollowerLacksLockpicks Auto
Message Property noLockpicksTooComplexForFollower Auto
Message Property noLockpicksFollowerCanPick Auto

Sound Property unlocking Auto
EffectShader Property unlockShader Auto

MiscObject Property lockpick Auto

Keyword Property LockpickUnperked Auto

FormList Property unlocking_level1 Auto
FormList Property unlocking_level2 Auto
FormList Property unlocking_level3 Auto
FormList Property unlocking_level4 Auto
FormList Property unlocking_level5 Auto

ReferenceAlias Property crimeTrigger Auto

REQ_FollowerRegistration Property followerControl Auto

Int Property nLockPicksToUse = 0 Auto Hidden
