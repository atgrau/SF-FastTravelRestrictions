ScriptName FastTravelRestrictions Extends ReferenceAlias

; Fast travel available only when player is in space and in the pilot seat.
; FTR_GPO_ModEnabled:      enable/disable the mod.
; FTR_GPO_FarTravel:       disable/enable intra-system travel (default on = disabled).
; FTR_GPO_RequirePilotSeat:  require pilot seat to fast travel.
; FTR_GPO_RequireGravDrive:  cruise mode requires grav drive.

;-- Variables ---------------------------------------
inputEnableLayer LocalSystemTravel
Bool bModEnabled = False
Bool bPlayerInShipPilotSeat = False
Bool bGravJumpPending = False
SpaceshipReference lastShipRef = None

;-- Properties --------------------------------------
ReferenceAlias Property PlayerShip Auto Const mandatory
Message Property WelcomeMsg Auto Const
Message Property NeedToBeInOrbitMsg Auto Const
Message Property ModEnabledMsg Auto Const
Message Property ModDisabledMsg Auto Const
Message Property ModUninstalledMsg Auto Const
Message Property IntraSystemDisabledMsg Auto Const
Message Property IntraSystemEnabledMsg Auto Const
Message Property PilotSeatRequiredMsg Auto Const
Message Property PilotSeatNotRequiredMsg Auto Const
Message Property GravDriveRequiredMsg Auto Const
Message Property GravDriveNotRequiredMsg Auto Const
ImageSpaceModifier Property Pitch_Black_Imod Auto Const
LocationRefType Property Ship_PilotSeat_RefType Auto
GameplayOption Property FTR_GPO_ModEnabled Auto Const
GameplayOption Property FTR_GPO_FarTravel Auto Const
GameplayOption Property FTR_GPO_RequirePilotSeat Auto Const
GameplayOption Property FTR_GPO_RequireGravDrive Auto Const

;-- Events ---------------------------------------

Event OnAliasInit()
  Self.RegisterForGameplayOptionChangedEvent()
  Self.RegisterForMenuOpenCloseEvent("FaderMenu")
  WelcomeMsg.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
EndEvent

Event OnAliasShutdown()
  Self.UnregisterForRemoteEvent(PlayerShip, "OnLocationChange")
  Self.UnregisterShipEvents()
  Self.UnregisterForGameplayOptionChangedEvent()
  Self.UnregisterForAllMenuOpenCloseEvents()
  Self.CancelTimer(1)
  Self.ResetTravelRestrictions()
  bModEnabled = False
  ModUninstalledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndEvent

; FaderMenu closes when the game finishes loading — reliable init point.
Event OnMenuOpenCloseEvent(String asMenuName, Bool abOpening)
  If asMenuName == "FaderMenu" && !abOpening
    If FTR_GPO_ModEnabled == None || FTR_GPO_ModEnabled.GetValue() == 1.0
      If !bModEnabled
        Self.EnableMod()
      EndIf
    Else
      If bModEnabled
        Self.DisableMod()
      EndIf
    EndIf
  EndIf
EndEvent

Event OnGameplayOptionChanged(GameplayOption[] aChangedOptions)
  Int i = 0
  While i < aChangedOptions.Length
    If FTR_GPO_ModEnabled != None && aChangedOptions[i] == FTR_GPO_ModEnabled
      If FTR_GPO_ModEnabled.GetValue() == 1.0
        If !bModEnabled
          Self.EnableMod()
        EndIf
      Else
        Self.DisableMod()
      EndIf
    ElseIf FTR_GPO_FarTravel != None && aChangedOptions[i] == FTR_GPO_FarTravel && bModEnabled
      If FTR_GPO_FarTravel.GetValue() == 1.0
        IntraSystemDisabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      Else
        IntraSystemEnabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      EndIf
      Self.UpdateTravelRestrictions()
    ElseIf FTR_GPO_RequirePilotSeat != None && aChangedOptions[i] == FTR_GPO_RequirePilotSeat && bModEnabled
      If FTR_GPO_RequirePilotSeat.GetValue() == 1.0
        PilotSeatRequiredMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      Else
        PilotSeatNotRequiredMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      EndIf
      Self.UpdateTravelRestrictions()
    ElseIf FTR_GPO_RequireGravDrive != None && aChangedOptions[i] == FTR_GPO_RequireGravDrive && bModEnabled
      If FTR_GPO_RequireGravDrive.GetValue() == 1.0
        GravDriveRequiredMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      Else
        GravDriveNotRequiredMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      EndIf
      Self.UpdateTravelRestrictions()
    EndIf
    i += 1
  EndWhile
EndEvent

Event OnTimer(Int aiTimerID)
  If aiTimerID == 1
    Self.RegisterShipEvents()
    Self.UpdateTravelRestrictions()
    Self.StartTimer(1.0, 1)
  EndIf
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
  Self.UpdateTravelRestrictions()
EndEvent

Event OnSit(ObjectReference akFurniture)
  If akFurniture.HasRefType(Ship_PilotSeat_RefType)
    bPlayerInShipPilotSeat = True
    Self.UpdateTravelRestrictions()
  EndIf
EndEvent

Event OnGetUp(ObjectReference akFurniture)
  bPlayerInShipPilotSeat = False
  Self.UpdateTravelRestrictions()
EndEvent

Event ReferenceAlias.OnLocationChange(ReferenceAlias akSender, Location akOldLoc, Location akNewLoc)
  Self.UpdateTravelRestrictions()
EndEvent

Event SpaceshipReference.OnShipSystemPowerChange(SpaceshipReference akSender, ActorValue akSystem, Bool abAddPower, Bool abDamagedRelated)
  Self.UpdateTravelRestrictions()
EndEvent

; Star map shortcuts skip state 1 (animation): 0 -> 2.
; Manual grav drive fires all states: 0 -> 1 -> 2.
; States: 0=Initiated, 1=AnimStarted, 2=Completed, 3=Failed
Event SpaceshipReference.OnShipGravJump(SpaceshipReference akSender, Location aDestination, Int aState)
  If aState == 0
    bGravJumpPending = True
  ElseIf aState == 1
    bGravJumpPending = False
    Self.UpdateTravelRestrictions()
  ElseIf aState == 2
    If bGravJumpPending
      bGravJumpPending = False
      Pitch_Black_Imod.Apply(1.0)
      NeedToBeInOrbitMsg.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
      Game.GetPlayer().Kill(None)
    EndIf
  ElseIf aState == 3
    bGravJumpPending = False
    Self.UpdateTravelRestrictions()
  EndIf
EndEvent

;-- Functions ---------------------------------------

Function RegisterShipEvents()
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip != lastShipRef
    If lastShipRef != None
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipGravJump")
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipSystemPowerChange")
    EndIf
    If currentShip != None
      Self.RegisterForRemoteEvent(currentShip, "OnShipGravJump")
      Self.RegisterForRemoteEvent(currentShip, "OnShipSystemPowerChange")
    EndIf
    lastShipRef = currentShip
  EndIf
EndFunction

Function UnregisterShipEvents()
  If lastShipRef != None
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipGravJump")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipSystemPowerChange")
    lastShipRef = None
  EndIf
EndFunction

Function EnableMod()
  Self.ResetTravelRestrictions()
  LocalSystemTravel = inputEnableLayer.Create()
  Self.RegisterForRemoteEvent(PlayerShip, "OnLocationChange")
  Self.RegisterShipEvents()
  ObjectReference sittingOn = Game.GetPlayer().GetFurnitureUsing()
  If sittingOn != None && sittingOn.HasRefType(Ship_PilotSeat_RefType)
    bPlayerInShipPilotSeat = True
  EndIf
  ModEnabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
  Self.StartTimer(1.0, 1)
  bModEnabled = True
  Self.UpdateTravelRestrictions()
EndFunction

Function DisableMod()
  Self.UnregisterForRemoteEvent(PlayerShip, "OnLocationChange")
  Self.UnregisterShipEvents()
  Self.CancelTimer(1)
  Self.ResetTravelRestrictions()
  bModEnabled = False
  bGravJumpPending = False
  ModDisabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndFunction

Function UpdateTravelRestrictions()
  If !bModEnabled
    Return
  EndIf
  Bool bIsInSpace = PlayerShip.GetShipRef().IsInSpace()
  Bool bFarTravelEnabled
  If FTR_GPO_FarTravel == None
    bFarTravelEnabled = False
  Else
    bFarTravelEnabled = FTR_GPO_FarTravel.GetValue() != 1.0
  EndIf
  Bool bRequirePilotSeat
  If FTR_GPO_RequirePilotSeat == None
    bRequirePilotSeat = True
  Else
    bRequirePilotSeat = FTR_GPO_RequirePilotSeat.GetValue() == 1.0
  EndIf
  LocalSystemTravel.EnableFastTravel(bIsInSpace && (!bRequirePilotSeat || bPlayerInShipPilotSeat))
  ; Far travel bypassed in early game (cruise not yet unlocked)
  LocalSystemTravel.EnableFarTravel(bFarTravelEnabled)
  Bool bRequireGravDrive
  If FTR_GPO_RequireGravDrive == None
    bRequireGravDrive = False
  Else
    bRequireGravDrive = FTR_GPO_RequireGravDrive.GetValue() == 1.0
  EndIf
  Bool bGravDrivePowered = !bRequireGravDrive || PlayerShip.GetShipRef().GetPartPower(3, 0) >= 1
  LocalSystemTravel.EnableCruiseMode(bGravDrivePowered)
  LocalSystemTravel.EnableGravJump(True)
  LocalSystemTravel.SetCruiseModeRequiresFarTravel(False)
EndFunction

Function ResetTravelRestrictions()
  If LocalSystemTravel != None
    LocalSystemTravel.EnableFastTravel(True)
    LocalSystemTravel.EnableFarTravel(True)
    LocalSystemTravel.EnableCruiseMode(True)
    LocalSystemTravel.EnableGravJump(True)
    LocalSystemTravel.SetCruiseModeRequiresFarTravel(True)
    LocalSystemTravel.Delete()
    LocalSystemTravel = None
  EndIf
EndFunction
