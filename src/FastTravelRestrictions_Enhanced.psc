ScriptName FastTravelRestrictions Extends ReferenceAlias

Import CassiopeiaPapyrusExtender

; Enhanced version — requires Cassiopeia Papyrus Extender (Nexus mod 10896).
;
; Prevention strategy (replaces kill-on-arrival where possible):
;
; SURFACE CASE — cross-planet star-map landing:
;   Fast travel plotting is left enabled so the Star Map can fire
;   OnPlayerPlotRoute when the player selects a landing target.
;   Cassiopeia's OnPlayerPlotRoute event closes the Galaxy Star Map after
;   a successful route plot, before the engine can execute a cross-planet
;   landing. Same-planet surface fast travel stays enabled when allowed.
;
; ORBIT CASE — orbit-to-surface shortcut without manual takeoff:
;   EnableFastTravel stays available in the pilot seat so landing targets
;   can be selected. OnPlayerPlotRoute handles invalid star-map routes.
;
; GRAV JUMP CASE — star-map shortcut bypass when far travel is off:
;   EnableGravJump is tied to bFarTravelEnabled.
;
; Kill fallback (PreventFastTravel) is kept for any path that still
; slips through the layers above.

;-- Variables -----------------------------------------------------------------------
inputEnableLayer LocalSystemTravel
Bool bModEnabled = False
Bool bPlayerInShipPilotSeat = False
Bool bShipTakeOffCompleted = False
Bool bGravJumpPending = False
Bool bManualGravJumpArrivalPending = False
Bool bDeathInProgress = False
SpaceshipReference lastShipRef = None
Planet lastKnownOrbitPlanet = None

;-- Properties ----------------------------------------------------------------------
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

;-- Cassiopeia Global callback -------------------------------------------------------

; Fires when the player selects a system or planet to travel to in the star map.
; Registered only while a restriction is active (see UpdateTravelRestrictions).
; On successful route selection (reason=0) the star map is closed before the
; engine can execute the travel.
Function OnPlayerPlotRoute(ObjectReference akHomeshipRef, Int aeFailedPlotReason, Int aiJumps, Float afShipGravJumpRange, Float afDistance, Float afCargoWeight, Float afCargoCapacity, Float afFuelConsumption, Float afMaxFuel) Global
  Debug.Notification("OnPlayerPlotRoute: aeFailedPlotReason=" + aeFailedPlotReason + ", aiJumps=" + aiJumps + ", afShipGravJumpRange=" + afShipGravJumpRange + ", afDistance=" + afDistance + ", afCargoWeight=" + afCargoWeight + ", afCargoCapacity=" + afCargoCapacity + ", afFuelConsumption=" + afFuelConsumption + ", afMaxFuel=" + afMaxFuel)
  If aeFailedPlotReason != 0
    Return
  EndIf
  CloseMenu("GalaxyStarMapMenu")
EndFunction

;-- Events --------------------------------------------------------------------------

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
  UnregisterForNativeEvent("FastTravelRestrictions", "OnPlayerPlotRoute")
  Self.ResetTravelRestrictions()
  bModEnabled = False
  ModUninstalledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndEvent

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

;-- Functions -----------------------------------------------------------------------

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
  UnregisterForNativeEvent("FastTravelRestrictions", "OnPlayerPlotRoute")
  ModDisabledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndFunction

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

Bool Function HandleIllegalTravel(Location akOldLoc, Location akNewLoc)
  Message preventionMsg = Self.GetTravelPreventionMessage(akOldLoc, akNewLoc)
  If preventionMsg != None
    Self.PreventFastTravel(preventionMsg)
    Return True
  EndIf

  Return False
EndFunction

Bool Function IsSurfaceFastTravelEnabled()
  If FTR_GPO_DisableFastTravelOnFoot == None
    Return False
  EndIf

  Return FTR_GPO_DisableFastTravelOnFoot.GetValue() != 1.0
EndFunction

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
    ; Keep landing target selection available from orbit. Illegal routes are
    ; handled by OnPlayerPlotRoute and the travel fallback checks.
    LocalSystemTravel.EnableFastTravel(!bRequirePilotSeat || bPlayerInShipPilotSeat)
    LocalSystemTravel.EnableFarTravel(bFarTravelEnabled)
    LocalSystemTravel.EnableCruiseMode(bGravDrivePowered)
    LocalSystemTravel.EnableGravJump(bFarTravelEnabled)
    ; OnPlayerPlotRoute: intercept star-map route selection from orbit.
    RegisterForNativeEvent("FastTravelRestrictions", "OnPlayerPlotRoute")
  Else
    bShipTakeOffCompleted = False
    ; OnPlayerPlotRoute: intercept any star-map route selection from the surface.
    RegisterForNativeEvent("FastTravelRestrictions", "OnPlayerPlotRoute")
    ; Keep fast travel plotting available; otherwise the input layer blocks
    ; the landing selection before Cassiopeia can fire OnPlayerPlotRoute.
    LocalSystemTravel.EnableFastTravel(True)
    LocalSystemTravel.EnableFarTravel(False)
    LocalSystemTravel.EnableCruiseMode(False)
    LocalSystemTravel.EnableGravJump(False)
  EndIf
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
