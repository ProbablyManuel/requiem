Scriptname REQ_LockpickControl Extends ObjectReference
{attached to all doors and containers by the Reqtificator, prevents followers
from opening locks via command mode and allows unlocking objects by magic}

REQ_LockedObjectsControl Property dataStorage Auto

; used to ensure that the player only gets Alteration XP once for unlocking an
; object in case it becomes locked again (e.g. NPC homes)
Bool alreadyUnlocked = False

Event OnLoad()
    UpdateStatus()
EndEvent

Event OnLockStateChanged()
    ; this seems to trigger only for one side of load doors, but followers
    ; anyway refuse using load doors when the player orders them to do so,
    ; thus the perhaps not correct favorstate of this object doesn't matter
    UpdateStatus()
EndEvent

Event OnHit(ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked)
    ; if we get hit by a magic unlocking pseudo projectile (these are invisible
    ; and mimic touch-range spells) unlock the object if the spell is
    ; sufficiently powerful
    If (!IsLocked())
        Return
    EndIf
    Int lockDifficulty = GetLockDifficulty()
    If (lockDifficulty == 1 && datastorage.unlocking_level1.HasForm(akProjectile))
        MagicUnlock(akAggressor, lockDifficulty)
    ElseIf (lockDifficulty == 2 && datastorage.unlocking_level2.HasForm(akProjectile))
        MagicUnlock(akAggressor, lockDifficulty)
    ElseIf (lockDifficulty == 3 && datastorage.unlocking_level3.HasForm(akProjectile))
        MagicUnlock(akAggressor, lockDifficulty)
    ElseIf (lockDifficulty == 4 && datastorage.unlocking_level4.HasForm(akProjectile))
        MagicUnlock(akAggressor, lockDifficulty)
    ElseIf (lockDifficulty == 5 && datastorage.unlocking_level5.HasForm(akProjectile))
        MagicUnlock(akAggressor, lockDifficulty)
    ElseIf (lockDifficulty >= 1 && datastorage.unlocking_level1.HasForm(akProjectile))
        ; trigger crime and noise alarms anyway to punish would-be intruders
        MagicCrimeAlarm(akAggressor)
    EndIf
EndEvent

; unlock the container by magical means and send a steal alarm if appropriate
Function MagicUnlock(ObjectReference castsource, Int lockDifficulty)
    datastorage.unlockShader.Play(Self, 2.0)
    Actor caster = castsource as Actor
    MagicCrimeAlarm(castsource)
    Utility.Wait(1.0)
    If (caster == Game.GetPlayer() && !alreadyUnlocked)
        Game.AdvanceSkill("Alteration", GetSkillUsageReward(lockDifficulty))
        alreadyUnlocked = True
    EndIf
    Lock(False)
    dataStorage.unlocking.play(Self)
    SetOpen(True)
EndFunction

Function MagicCrimeAlarm(ObjectReference castsource)
    Actor caster = castsource as Actor
    If (caster)
        ActorBase base = caster.GetActorBase()
        Int crimeGold = dataStorage.GetCrimeGold(Self, base)
        If (CrimeGold > 0)
            ObjectReference alarm = datastorage.crimeTrigger.GetReference()
            alarm.MoveTo(caster)
            alarm.GetBaseObject().SetGoldValue(crimeGold)
            alarm.SendStealAlarm(caster)
        EndIf
        CreateDetectionEvent(caster, 100)
    EndIf
EndFunction

Function UpdateStatus()
    SetNoFavorAllowed(IsLocked())
EndFunction

; determine the complexity (1=novice, 2=apprentice, ...) of this lock, 6 means
; that lock needs a key to be unlocked, must only be called on locked objects
Int Function GetLockDifficulty()
    Int locklevel = GetLockLevel()
    If (locklevel <= 1)
        Return 1
    ElseIf (locklevel <= 25)
        Return 2
    ElseIf (locklevel <= 50)
        Return 3
    ElseIf (locklevel <= 75)
        Return 4
    ElseIf (locklevel <= 100)
        Return 5
    Else
        Return 6
    EndIf
EndFunction

;get the skill usage reward for this lock complexity class
Float Function GetSkillUsageReward(Int lockDifficulty)
    If (lockDifficulty == 1)
        Return Game.GetGameSettingFloat("fSkillUsageLockPickVeryEasy")
    ElseIf (lockDifficulty == 2)
        Return Game.GetGameSettingFloat("fSkillUsageLockPickEasy")
    ElseIf (lockDifficulty == 3)
        Return Game.GetGameSettingFloat("fSkillUsageLockPickAverage")
    ElseIf (lockDifficulty == 4)
        Return Game.GetGameSettingFloat("fSkillUsageLockPickHard")
    ElseIf (lockDifficulty == 5)
        Return Game.GetGameSettingFloat("fSkillUsageLockPickVeryHard")
    Else
        Return 0
    EndIf
EndFunction
