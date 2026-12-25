Scriptname REQ_AutoUpdater extends ReferenceAlias
{auto-update routine for Requiem core scripts}

ReferenceAlias[] Property CoreScriptAliases Auto
{a list of all aliases hosting core scripts managed by this Update-Manager (one core script per quest)}

Bool Function initScripts(Int currentVersion, Int newVersion)
    If !validateCoreScripts()
        return false
    EndIf

    Bool started = true
    Int i = 0
    While i < CoreScriptAliases.Length
        If !CoreScriptAliases[i].GetOwningQuest().Start()
            Debug.Trace("[REQ] ERROR: Quest of core script failed to start: " + CoreScriptAliases[i])
            started = false
        EndIf
        i += 1
    EndWhile
    If !started
        return false
    EndIf

    ; the quests are already reset at this point, and the calls wait until OnInit of the core script has finished
    i = 0
    While i < CoreScriptAliases.Length
        Debug.Trace("[REQ] Initializing core script " + CoreScriptAliases[i])
        (CoreScriptAliases[i] as REQ_CoreScript).initScript(currentVersion, newVersion)
        i += 1
    EndWhile
    Debug.Trace("[REQ] Initialized all core scripts")
    return true
EndFunction

Bool Function shutdownScripts(Int currentVersion, Int newVersion)
    If !validateCoreScripts()
        return false
    EndIf

    Int i = 0
    While i < CoreScriptAliases.Length
        ; core scripts added by the new version are not running yet
        If CoreScriptAliases[i].GetOwningQuest().IsRunning()
            Debug.Trace("[REQ] Shutting down core script " + CoreScriptAliases[i])
            (CoreScriptAliases[i] as REQ_CoreScript).shutdownScript(currentVersion, newVersion)
        EndIf
        i += 1
    EndWhile

    i = 0
    While i < CoreScriptAliases.Length
        CoreScriptAliases[i].GetOwningQuest().Stop()
        i += 1
    EndWhile
    Debug.Trace("[REQ] Shut down all core scripts")
    return true
EndFunction

; Calling a function on None only logs an error, so missing core scripts must be detected explicitly.
Bool Function validateCoreScripts()
    If CoreScriptAliases.Length == 0
        Debug.Trace("[REQ] ERROR: The list of core scripts is empty!")
        return false
    EndIf

    Bool valid = true
    Int i = 0
    While i < CoreScriptAliases.Length
        If (CoreScriptAliases[i] as REQ_CoreScript) == None
            Debug.Trace("[REQ] ERROR: Core script " + i + " is missing: " + CoreScriptAliases[i])
            valid = false
        EndIf
        i += 1
    EndWhile
    return valid
EndFunction

Event OnPlayerLoadGame()
    (GetOwningQuest() as REQ_VersionController).checkSetup()
	(GetOwningQuest() as REQ_VersionController).triggerUpdateIfNeeded()
EndEvent
