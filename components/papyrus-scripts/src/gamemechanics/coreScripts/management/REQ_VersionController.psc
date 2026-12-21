Scriptname REQ_VersionController extends Quest
{script state manager for Requiem's core scripts}

REQ_SetupValidation Property validator Auto

GlobalVariable Property VersionSavegame Auto
GlobalVariable Property VersionPlugin Auto
GlobalVariable Property VersionSkyProcPatch Auto

Message Property UpdateFailed Auto

ReferenceAlias Property AutoUpdater Auto
{ref alias with AutoUpdater script attached}

Function triggerUpdateIfNeeded()
    If ( VersionSavegame.GetValue() != VersionPlugin.GetValue() )
        GoToState("Updating")
        If (AutoUpdater as REQ_AutoUpdater).shutdownScripts(VersionSavegame.getValueInt(), VersionPlugin.getValueInt())
            upgradeVersion()
        Else
            UpdateFailed.show()
            Game.QuitToMainMenu()
        EndIf
    EndIf
EndFunction

Function checkSetup()
    If (!validator.validateSetup(VersionPlugin.getValueInt(), VersionSkyProcPatch.getValueInt()))
        Utility.Wait(1)
        Game.QuitToMainMenu()
    EndIf
EndFunction

Function upgradeVersion()
    If (!validator.checkVersionCompatibility(VersionPlugin.getValueInt(), VersionSavegame.getValueInt()) \
            || !validator.validateSetup(VersionPlugin.getValueInt(), VersionSkyProcPatch.getValueInt()))
        Utility.Wait(1)
        Game.QuitToMainMenu()
    EndIf
	Self.Stop()
	Utility.Wait(1)
	Self.Start()
	Utility.Wait(1)
	If (AutoUpdater as REQ_AutoUpdater).initScripts(VersionSavegame.getValueInt(), VersionPlugin.getValueInt())
        versionSavegame.setValueInt(versionPlugin.getValueInt())
        GoToState("")
    Else
        UpdateFailed.show()
        Game.QuitToMainMenu()
    EndIf
EndFunction

; Starting the quest resets the script into this state. This covers the installation, which calls upgradeVersion directly,
; and the restart within upgradeVersion.
Auto State Updating
    Function triggerUpdateIfNeeded()
    EndFunction
EndState
