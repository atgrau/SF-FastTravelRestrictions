ScriptName FastTravelRestrictions Extends ReferenceAlias

; Fast travel available only when player is in space and in the pilot seat.
; FTR_GPO_ModEnabled:      enable/disable the mod.
; FTR_GPO_FarTravel:       disable/enable intra-system travel (default on = disabled).
; FTR_GPO_DisableFastTravelOnFoot: disable/enable surface fast travel (default on = disabled).
; FTR_GPO_RequirePilotSeat:  require pilot seat to fast travel.
; FTR_GPO_RequireGravDrive:  cruise mode requires grav drive.

;-- Variables ---------------------------------------
inputEnableLayer LocalSystemTravel
Bool bModEnabled = False
Bool bPlayerInShipPilotSeat = False
Bool bShipTakeOffCompleted = False
Bool bGravJumpPending = False
Bool bManualGravJumpArrivalPending = False
Bool bDeathInProgress = False
SpaceshipReference lastShipRef = None
Planet lastKnownOrbitPlanet = None

;-- Properties --------------------------------------
ReferenceAlias Property PlayerShip Auto Const mandatory
Message Property WelcomeMsg Auto Const
Message Property NeedToBeInOrbitMsg Auto Const
Message Property NeedToTakeOffMsg Auto Const
Message Property ModEnabledMsg Auto Const
Message Property ModDisabledMsg Auto Const
Message Property ModUninstalledMsg Auto Const
Message Property IntraSystemDisabledMsg Auto Const
Message Property IntraSystemEnabledMsg Auto Const
Message Property FastTravelOnFootDisabledMsg Auto Const
Message Property FastTravelOnFootEnabledMsg Auto Const
Message Property PilotSeatRequiredMsg Auto Const
Message Property PilotSeatNotRequiredMsg Auto Const
Message Property GravDriveRequiredMsg Auto Const
Message Property GravDriveNotRequiredMsg Auto Const
ImageSpaceModifier Property Pitch_Black_Imod Auto Const
LocationRefType Property Ship_PilotSeat_RefType Auto
GameplayOption Property FTR_GPO_ModEnabled Auto Const
GameplayOption Property FTR_GPO_FarTravel Auto Const
GameplayOption Property FTR_GPO_DisableFastTravelOnFoot Auto Const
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
    ElseIf FTR_GPO_DisableFastTravelOnFoot != None && aChangedOptions[i] == FTR_GPO_DisableFastTravelOnFoot && bModEnabled
      If FTR_GPO_DisableFastTravelOnFoot.GetValue() == 1.0
        FastTravelOnFootDisabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
      Else
        FastTravelOnFootEnabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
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
  If !Self.HandleIllegalTravel(akOldLoc, akNewLoc)
    Self.UpdateTravelRestrictions()
  EndIf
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
  If akSender == PlayerShip
    If Self.HandleIllegalTravel(akOldLoc, akNewLoc)
      Return
    EndIf
  EndIf
  Self.UpdateTravelRestrictions()
EndEvent

Event SpaceshipReference.OnShipSystemPowerChange(SpaceshipReference akSender, ActorValue akSystem, Bool abAddPower, Bool abDamagedRelated)
  Self.UpdateTravelRestrictions()
EndEvent

Event SpaceshipReference.OnShipFarTravel(SpaceshipReference akSender, Location aDepartureLocation, Location aArrivalLocation, Int aState)
  If aState == 0
    Self.UpdateKnownOrbitPlanet(aDepartureLocation)
  ElseIf aState == 1
    If !Self.HandleIllegalTravel(aDepartureLocation, aArrivalLocation)
      Self.UpdateKnownOrbitPlanet(aArrivalLocation)
      Self.UpdateTravelRestrictions()
    EndIf
  EndIf
EndEvent

Event SpaceshipReference.OnShipLanding(SpaceshipReference akSender, Bool abComplete)
  If abComplete
    bShipTakeOffCompleted = False
    bManualGravJumpArrivalPending = False
    If !Self.HandleIllegalTravel(None, None)
      Self.UpdateTravelRestrictions()
    EndIf
  EndIf
EndEvent

Event SpaceshipReference.OnShipTakeOff(SpaceshipReference akSender, Bool abComplete)
  If abComplete
    bShipTakeOffCompleted = True
    Self.UpdateKnownOrbitPlanet(None)
    Self.UpdateTravelRestrictions()
  EndIf
EndEvent

; Star map shortcuts skip state 1 (animation): 0 -> 2.
; Manual grav drive fires all states: 0 -> 1 -> 2.
; States: 0=Initiated, 1=AnimStarted, 2=Completed, 3=Failed
Event SpaceshipReference.OnShipGravJump(SpaceshipReference akSender, Location aDestination, Int aState)
  If aState == 0
    bGravJumpPending = True
    bManualGravJumpArrivalPending = False
  ElseIf aState == 1
    bGravJumpPending = False
    bManualGravJumpArrivalPending = True
    Self.UpdateTravelRestrictions()
  ElseIf aState == 2
    If bGravJumpPending
      bGravJumpPending = False
      bManualGravJumpArrivalPending = False
      Self.PreventFastTravel(NeedToBeInOrbitMsg)
    EndIf
  ElseIf aState == 3
    bGravJumpPending = False
    bManualGravJumpArrivalPending = False
    Self.UpdateTravelRestrictions()
  EndIf
EndEvent

;-- Functions ---------------------------------------

; Keeps remote ship events bound to the current player ship after ship changes.
Function RegisterShipEvents()
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip != lastShipRef
    If lastShipRef != None
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipFarTravel")
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipGravJump")
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipLanding")
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipSystemPowerChange")
      Self.UnregisterForRemoteEvent(lastShipRef, "OnShipTakeOff")
    EndIf
    If currentShip != None
      Self.RegisterForRemoteEvent(currentShip, "OnShipFarTravel")
      Self.RegisterForRemoteEvent(currentShip, "OnShipGravJump")
      Self.RegisterForRemoteEvent(currentShip, "OnShipLanding")
      Self.RegisterForRemoteEvent(currentShip, "OnShipSystemPowerChange")
      Self.RegisterForRemoteEvent(currentShip, "OnShipTakeOff")
    EndIf
    lastShipRef = currentShip
  EndIf
EndFunction

; Removes all remote event registrations from the last known player ship.
Function UnregisterShipEvents()
  If lastShipRef != None
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipFarTravel")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipGravJump")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipLanding")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipSystemPowerChange")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipTakeOff")
    lastShipRef = None
  EndIf
EndFunction

; Creates the input layer, starts event polling, and applies the active settings.
Function EnableMod()
  Self.ResetTravelRestrictions()
  LocalSystemTravel = inputEnableLayer.Create()
  Self.RegisterForRemoteEvent(PlayerShip, "OnLocationChange")
  Self.RegisterShipEvents()
  bPlayerInShipPilotSeat = False
  ObjectReference sittingOn = Game.GetPlayer().GetFurnitureUsing()
  If sittingOn != None && sittingOn.HasRefType(Ship_PilotSeat_RefType)
    bPlayerInShipPilotSeat = True
  EndIf
  ModEnabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
  Self.StartTimer(1.0, 1)
  bModEnabled = True
  bDeathInProgress = False
  Self.UpdateKnownOrbitPlanet(None)
  Self.UpdateTravelRestrictions()
EndFunction

; Tears down event registrations and restores vanilla travel controls.
Function DisableMod()
  Self.UnregisterForRemoteEvent(PlayerShip, "OnLocationChange")
  Self.UnregisterShipEvents()
  Self.CancelTimer(1)
  Self.ResetTravelRestrictions()
  bModEnabled = False
  bPlayerInShipPilotSeat = False
  bGravJumpPending = False
  bManualGravJumpArrivalPending = False
  bDeathInProgress = False
  bShipTakeOffCompleted = False
  lastKnownOrbitPlanet = None
  ModDisabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndFunction

; Blocks an illegal travel action with a fade/message and kills the player once.
Function PreventFastTravel(Message akReasonMsg)
  If bDeathInProgress
    Return
  EndIf
  bDeathInProgress = True
  If akReasonMsg == None
    akReasonMsg = NeedToBeInOrbitMsg
  EndIf
  Pitch_Black_Imod.Apply(1.0)
  Game.FadeOutGame(False, True, 10.0, 0.00015, False)
  akReasonMsg.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
  Game.GetPlayer().Kill(None)
EndFunction

; Remembers the planet the player was orbiting before any later surface arrival.
Function UpdateKnownOrbitPlanet(Location akFallbackLoc)
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip == None || !currentShip.IsInSpace()
    Return
  EndIf

  Planet currentPlanet = currentShip.GetCurrentPlanet()
  If currentPlanet == None && akFallbackLoc != None
    currentPlanet = akFallbackLoc.GetCurrentPlanet()
  EndIf

  If currentPlanet != None
    lastKnownOrbitPlanet = currentPlanet
  EndIf
EndFunction

; Returns the specific message to show when the current travel transition is forbidden.
Message Function GetTravelPreventionMessage(Location akOldLoc, Location akNewLoc)
  If !bModEnabled || bDeathInProgress
    Return None
  EndIf

  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip == None
    Return None
  EndIf

  Bool bIsInSpace = currentShip.IsInSpace()
  If bIsInSpace
    ObjectReference sittingOn = Game.GetPlayer().GetFurnitureUsing()
    Bool bArrivedInShipPilotSeat = sittingOn != None && sittingOn.HasRefType(Ship_PilotSeat_RefType)
    Bool bWasManualTakeOff = bShipTakeOffCompleted
    bShipTakeOffCompleted = False
    If bGravJumpPending
      Self.UpdateKnownOrbitPlanet(akNewLoc)
      Return None
    EndIf
    If bManualGravJumpArrivalPending
      bManualGravJumpArrivalPending = False
      Self.UpdateKnownOrbitPlanet(akNewLoc)
      Return None
    EndIf
    If Self.IsSurfaceFastTravelEnabled() && bArrivedInShipPilotSeat && !bWasManualTakeOff
      If NeedToTakeOffMsg == None
        Return NeedToBeInOrbitMsg
      EndIf
      Return NeedToTakeOffMsg
    EndIf
    Self.UpdateKnownOrbitPlanet(akNewLoc)
    Return None
  EndIf

  bShipTakeOffCompleted = False
  bManualGravJumpArrivalPending = False
  Planet surfacePlanet = currentShip.GetCurrentPlanet()
  If surfacePlanet == None && akNewLoc != None
    surfacePlanet = akNewLoc.GetCurrentPlanet()
  EndIf

  Planet orbitPlanet = lastKnownOrbitPlanet
  If orbitPlanet == None && akOldLoc != None
    orbitPlanet = akOldLoc.GetCurrentPlanet()
  EndIf

  If orbitPlanet != None && surfacePlanet != None && orbitPlanet != surfacePlanet
    Return NeedToBeInOrbitMsg
  EndIf

  Return None
EndFunction

; Applies travel prevention when needed and reports whether the transition was blocked.
Bool Function HandleIllegalTravel(Location akOldLoc, Location akNewLoc)
  Message preventionMsg = Self.GetTravelPreventionMessage(akOldLoc, akNewLoc)
  If preventionMsg != None
    Self.PreventFastTravel(preventionMsg)
    Return True
  EndIf

  Return False
EndFunction

; True when the gameplay option allows surface-to-surface fast travel on foot.
Bool Function IsSurfaceFastTravelEnabled()
  If FTR_GPO_DisableFastTravelOnFoot == None
    Return False
  EndIf

  Return FTR_GPO_DisableFastTravelOnFoot.GetValue() != 1.0
EndFunction

; Recomputes the input layer so only valid travel modes are available now.
Function UpdateTravelRestrictions()
  If !bModEnabled
    Return
  EndIf
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip == None
    Self.ResetTravelRestrictions()
    Return
  EndIf

  Self.UpdateKnownOrbitPlanet(None)

  Bool bIsInSpace = currentShip.IsInSpace()
  Bool bSurfaceFastTravelEnabled = Self.IsSurfaceFastTravelEnabled()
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
  Bool bRequireGravDrive
  If FTR_GPO_RequireGravDrive == None
    bRequireGravDrive = False
  Else
    bRequireGravDrive = FTR_GPO_RequireGravDrive.GetValue() == 1.0
  EndIf
  Bool bGravDrivePowered = !bRequireGravDrive || currentShip.GetPartPower(3, 0) >= 1

  If bIsInSpace
    LocalSystemTravel.EnableFastTravel(!bRequirePilotSeat || bPlayerInShipPilotSeat)
    LocalSystemTravel.EnableFarTravel(bFarTravelEnabled)
    LocalSystemTravel.EnableCruiseMode(bGravDrivePowered)
    LocalSystemTravel.EnableGravJump(True)
  Else
    bShipTakeOffCompleted = False
    LocalSystemTravel.EnableFastTravel(bSurfaceFastTravelEnabled)
    LocalSystemTravel.EnableFarTravel(False)
    LocalSystemTravel.EnableCruiseMode(False)
    LocalSystemTravel.EnableGravJump(False)
  EndIf
  LocalSystemTravel.SetCruiseModeRequiresFarTravel(False)
EndFunction

; Restores all travel modes and deletes the mod-owned input layer.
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
