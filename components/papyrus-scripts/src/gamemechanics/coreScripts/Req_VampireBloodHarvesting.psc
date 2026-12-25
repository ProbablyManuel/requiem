Scriptname Req_VampireBloodHarvesting extends REQ_CoreScript
{automatically bottle blood from fallen creatures, or consume it, if no bottle is at hand}

Potion Property DroppedBlood  Auto  
SPELL Property DroppedBloodSpell  Auto  
MiscObject Property BloodConserver  Auto  
Potion Property bloodPotion  Auto  

Function initScript(Int currentVersion, Int newVersion)
	AddInventoryEventFilter(DroppedBlood)
EndFunction

Function shutdownScript(Int currentVersion, Int newVersion)
	RemoveInventoryEventFilter(DroppedBlood)
EndFunction

Event OnItemAdded(Form akBaseItem, int aiItemCount, ObjectReference akItemReference, ObjectReference akSourceContainer)
	If ( akBaseItem == DroppedBlood )
		Int bottles = Player.GetItemCount(BloodConserver)
		Player.RemoveItem(DroppedBlood, aiItemCount)
		If ( bottles >= aiItemCount )
			Player.RemoveItem(BloodConserver, aiItemCount)
			Player.AddItem(BloodPotion, aiItemCount)
		Else
			If ( bottles > 0 )
				Player.RemoveItem(BloodConserver, aiItemCount - bottles)
				Player.AddItem(BloodPotion, aiItemCount - bottles)
			EndIf
			DroppedBloodSpell.Cast(Player, Player)
		EndIf
	EndIf
EndEvent
