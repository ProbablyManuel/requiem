;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 10
Scriptname PRKF_RFTI_Player_Lockpicking_0B0BCC58 Extends Perk Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 1, False) ; Novice, player lacks lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_1
Function Fragment_1(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 1, True) ; Novice, player has lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_2
Function Fragment_2(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 2, False) ; Apprentice, player lacks lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_3
Function Fragment_3(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 2, True) ; Apprentice, player has lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_4
Function Fragment_4(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 3, False) ; Adept, player lacks lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_5
Function Fragment_5(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 3, True) ; Adept, player has lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_6
Function Fragment_6(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 4, False) ; Expert, player lacks lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_7
Function Fragment_7(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 4, True) ; Expert, player has lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_8
Function Fragment_8(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 5, False) ; Master, player lacks lockpicks
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_9
Function Fragment_9(ObjectReference akTargetRef, Actor akActor)
;BEGIN CODE
    ExamineLock(akTargetRef, akActor, 5, True) ; Master, player has lockpicks
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment

; The Activate entry points of this perk run in addition to the normal
; activation of locked doors and containers. Their conditions check the lock
; class and whether the player has lockpicks. The entry points for players with
; lockpicks only apply if the player lacks the required expertise; otherwise
; the lockpicking menu simply opens normally.

REQ_LockedObjectsControl Property lockedObjectsControl Auto

; guards against showing two messages if the player activates the lock again
; before the first message is shown
Bool playerIsActivating = False

Function ExamineLock(ObjectReference akTargetRef, Actor akActor, Int lockDifficulty, Bool playerHasLockpicks)
    If playerIsActivating
        Return
    EndIf
    playerIsActivating = True
    If !akTargetRef.IsActivationBlocked() && !HasKey(akTargetRef, akActor)
        lockedObjectsControl.PickLock(akTargetRef, playerHasLockpicks, lockDifficulty)
    EndIf
    playerIsActivating = False
EndFunction

Bool Function HasKey(ObjectReference akTargetRef, Actor akActor)
    Key lockKey = akTargetRef.GetKey()
    Return lockKey != None && akActor.GetItemCount(lockKey) > 0
EndFunction
