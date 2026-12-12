Scriptname REQ_RetroActiveFixes extends REQ_CoreScript
{this script applies one-time changes after an update to fix bugs from prior versions}

GlobalVariable Property AlcoholLevelStorage Auto

Enchantment Property HarbingerCuirass Auto
Enchantment Property HarbingerHelmet Auto
Enchantment Property HarbingerGauntlets Auto
Enchantment Property HarbingerBoots Auto

Faction Property KynesPeaceFaction Auto

Spell Property OutOfCombatRegeneration Auto

Spell Property MassEffect Auto

Perk[] Property AttackSpeedReapply Auto

REQ_FollowerRegistration Property FollowerControl Auto
ReferenceAlias Property Follower1 Auto
ReferenceAlias Property Follower2 Auto
ReferenceAlias Property Follower3 Auto
ReferenceAlias Property Follower4 Auto
ReferenceAlias Property LockpickMinion Auto
ReferenceAlias Property LockpickTarget Auto
ReferenceAlias Property LockpickWorker Auto
ReferenceAlias Property CrimeTrigger Auto

Function initScript(Int currentVersion, Int nevVersion)
	If currentVersion > 0
		If currentVersion <= 60000 && nevVersion >= 60001
			Apply_6_0_0_to_6_0_1_fixes()
		EndIf
		If currentVersion <= 60001 && nevVersion >= 60002
			Apply_6_0_1_to_6_0_2_fixes()
		EndIf
		If currentVersion <= 60002 && nevVersion >= 60003
			Apply_6_0_2_to_6_0_3_fixes()
		EndIf
	EndIf
EndFunction

Function shutdownScript(Int currentVersion, Int nevVersion)
EndFunction

Function Apply_6_0_0_to_6_0_1_fixes()
	AlcoholLevelStorage.SetValue(0.0)

	Player.RemoveSpell(OutOfCombatRegeneration)
	
	Player.RemoveSpell(MassEffect)
	Player.AddSpell(MassEffect, False)
	Player.ForceActorValue("IgnoreCrippledLimbs", 0.0)
EndFunction

Function Apply_6_0_1_to_6_0_2_fixes()
	HarbingerCuirass.SetPlayerKnows(False)
	HarbingerHelmet.SetPlayerKnows(False)
	HarbingerGauntlets.SetPlayerKnows(False)
	HarbingerBoots.SetPlayerKnows(False)

	Int i = 0
	While i < AttackSpeedReapply.Length
		If Player.HasPerk(AttackSpeedReapply[i])
			Player.RemovePerk(AttackSpeedReapply[i])
			Player.AddPerk(AttackSpeedReapply[i])
		EndIf
		i += 1
	EndWhile

	Player.RemoveFromFaction(KynesPeaceFaction)
EndFunction

Function Apply_6_0_2_to_6_0_3_fixes()
	Follower1.Clear()
	Follower2.Clear()
	Follower3.Clear()
	Follower4.Clear()
	FollowerControl.lockpickMinion = LockpickMinion
	FollowerControl.lockpickTarget = LockpickTarget
	FollowerControl.lockpickWorker = LockpickWorker
	FollowerControl.crimeTrigger = CrimeTrigger
EndFunction
