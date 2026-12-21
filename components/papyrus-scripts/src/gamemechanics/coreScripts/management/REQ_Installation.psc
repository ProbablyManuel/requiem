Scriptname REQ_Installation extends Quest
{helper script which installs Requiem upon game start}

REQ_SetupValidation Property validator Auto

GlobalVariable Property VersionSavegame Auto

REQ_VersionController Property coreScripts Auto

GlobalVariable Property PerkPoints Auto
{perk points the player receives when Requiem is installed}

DLC1_QF_Patch1_6_UpdateQuest_0100097F Property NewGameCheck Auto
{Requiem modifies this script to set a new property IsNewGame to True. Since the script only runs when starting a new game, the absence of this variable implies Requiem was installed on an existing savegame.}

Event OnInit()
    If VersionSavegame.Value == -1
        Float timeout = 30.0
        While !NewGameCheck.IsStopped() && timeout > 0.0
            Utility.Wait(0.5)
            timeout -= 0.5
        EndWhile
        If NewGameCheck.IsNewGame
            VersionSavegame.SetValue(0)
        Else
            VersionSavegame.SetValue(-2)
        EndIf
        ; install outside of OnInit, so the quest finishes initializing without waiting for the installation
        RegisterForSingleUpdate(1.0)
    EndIf
EndEvent

Event OnUpdate()
    UnregisterForUpdate()  ; Remove in Requiem 7.0.0
    Install()
EndEvent

Function Install()
    Game.AddPerkPoints(PerkPoints.GetValueInt())

    coreScripts.upgradeVersion()
    setStage(10)
EndFunction