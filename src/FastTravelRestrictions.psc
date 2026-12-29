ScriptName FastTravelRestrictions Extends ReferenceAlias

; Fast Travel Restrictions: transit fees and travel restrictions.
;
; Gameplay options:
;   FTR_GPO_Mode     Preset that sets every step of a trip at once. Step
;                    levels (foot / takeoff / space / pilot seat):
;                      0 Permissive   0 / 0 / 0 / 0
;                      1 Streamlined  0 / 1 / 2 / 0
;                      2 Realistic    1 / 1 / 2 / 0
;                      3 Immersive    3 / 3 / 2 / 0
;                      4 Simulation   3 / 3 / 3 / 1
;                    Foot: 0 free, 1 FeeFootLow, 2 FeeFootHigh, 3 blocked on
;                    a surface or station outside the ship (from the ship: FeeFootHigh).
;                    Takeoff: 0 free, 1 FeeTakeoffLow, 2 FeeTakeoffHigh,
;                    3 manual (star map only from a flying ship).
;                    Space: 0 free, 2 FeeOtherPlanet / FeeOtherSystem + mass,
;                    3 cruise only inside a system.
;                    Pilot seat: 1 = star map only from the pilot seat.
;   FTR_GPO_Foot     Fast travel on foot: 0 per mode, 1 always allowed (foot
;                    level 3 becomes 1: charged instead of blocked, except in
;                    a station or a docked ship, where it is still blocked).
;   FTR_GPO_Notices  Fee and debt notifications: 0 shown, 1 hidden.
;
; Rules:
; - No holes: every level that grants XP comes with a real charge or block.
; - One charge per trip, adding every skipped step:
;     walking   the trip starts on a surface or station outside the player
;               ship (foot fee), or a fast travel on foot (map/scanner)
;     departure from a surface, a station or a docked ship (takeoff fee)
;     arrival   on another planet without its orbit, or in another system
;               without an animated grav jump (space fees)
;     mass      ship mass * FeeMassFactor, once per trip, only
;               with space level 2-3 and a departure or arrival fee.
;   A blocked step cannot happen; if it happens anyway (block not applied),
;   it pays FeeUnauthorized, plus the ship mass when the ship travels.
; - When in doubt, do not charge: no ship travel event, no ship fee; no map or
;   scanner menu right before a fast travel, no foot fee (tram, elevators,
;   quest moves, doors and boarding never charge).
; - Unpaid fees become transit debt, collected automatically.
;
; Trip tracking
; -------------
; Every star map trip of the player ship (OnShipFarTravel = same system,
; OnShipGravJump = another system, OnShipLanding) is tracked as one trip and
; charged once when it ends. Events of one trip can arrive in any order, so
; the logic only relies on which events were seen, never on their order.
; Origin and destination come from the PLAYER, not the ship. The origin is a
; snapshot of the player's position taken while stable (same location for two
; consecutive polls, no trip in progress).
;
; Blocks (input layer, tested in game)
; ------------------------------------
;   EnableFastTravel(False) off the ship      foot travel blocked
;   EnableFarTravel(False) + EnableGravJump(False)  star map blocked
;   EnableFarTravel(False) everywhere         cruise only (with
;                                             SetCruiseModeRequiresFarTravel(False))

;-- Fees in credits -----------------------------------------------------------------
Float Property FeeFootLow = 500.0 Auto Const Hidden
Float Property FeeFootHigh = 1000.0 Auto Const Hidden
Float Property FeeTakeoffLow = 500.0 Auto Const Hidden
Float Property FeeTakeoffHigh = 1000.0 Auto Const Hidden
Float Property FeeOtherPlanet = 1000.0 Auto Const Hidden
Float Property FeeOtherSystem = 2000.0 Auto Const Hidden
; Surcharge of an unauthorized jump: a step the options block that the game
; let through (it cannot be blocked).
Float Property FeeUnauthorized = 10000.0 Auto Const Hidden
; Health cost: lowest health left (fraction of max health).
Float Property HealthFloorFactor = 0.1 Auto Const Hidden
Float Property FeeMassFactor = 0.5 Auto Const Hidden

;-- Option defaults (used when an option is not set) ------------------------------
Int Property DefaultMode = 1 Auto Const Hidden

; Unpaid fees become transit debt, collected every this many polls (seconds).
Int Property DebtCollectIntervalPolls = 10 Auto Const Hidden
; A fast travel counts as "on foot" when the map or the scanner was open or
; closed at most this many real seconds before it.
Float Property FootMenuWindow = 3.0 Auto Const Hidden
; Wait before charging a fast travel on foot, in case it turns out to be a
; star map trip of the ship (then the trip charges the walking step).
Float Property FootFinalizeDelay = 3.0 Auto Const Hidden

; ITM_Credits_Down_WEF (Starfield.esm), the vanilla credits removal sound.
Int Property CreditsDownSoundFormID = 0x0015539E Auto Const Hidden
; Base game actor value SpaceshipPartMass: on a ship, the mass of all its parts.
Int Property ShipMassFormID = 0x0000ACDB Auto Const Hidden

; Shows every travel event as a notification and in the Papyrus log.
; Turn off for release.
Bool Property DebugTrace = False Auto Const Hidden
; Shows "[FTR] Mod installed" when the mod starts on a save. Turn off for release.
Bool Property DebugInstallNotice = False Auto Const Hidden

;-- Timers ------------------------------------------------------------------------
Int Property PollTimerID = 1 Auto Const Hidden
Int Property FinalizeTimerID = 2 Auto Const Hidden
Int Property TripTimeoutTimerID = 3 Auto Const Hidden
Int Property FootTimerID = 4 Auto Const Hidden
Int Property SnapshotTimerID = 5 Auto Const Hidden
; Wait after the last arrival event before closing the trip, in case more
; events of the same trip (e.g. a landing) follow.
Float Property TripFinalizeDelay = 2.0 Auto Const Hidden
; Safety net: close a trip whose end events never arrived.
Float Property TripTimeoutSeconds = 120.0 Auto Const Hidden

;-- Variables ---------------------------------------------------------------------
; Legacy input layers, kept only so old saves can delete them (MigrateLegacy):
; 2.x travel blocks and the 3.0 test builds.
inputEnableLayer LocalSystemTravel
inputEnableLayer testLayer
; Current travel blocks; None when nothing is blocked.
inputEnableLayer travelLayer
Int appliedBlocks = -1
Bool bModEnabled = False
SpaceshipReference lastShipRef = None

; Player position snapshot (trip origin).
Location pollLastLocation = None
Bool bSnapOnSurface = False
Bool bSnapInStation = False
Bool bSnapAboardShip = False
Bool bSnapInPilotSeat = False
Planet snapPlanet = None

; Map / scanner menus, to tell a fast travel on foot from scripted moves.
Bool bMapOpen = False
Bool bScannerOpen = False
Float travelMenuClosedTime = -1000.0
Float fastTravelTime = 0.0
Bool bFootTravelPending = False
Bool bFootFromFlight = False
Bool bFootFromStation = False
; Options when the travel in progress started: changing them before it is
; charged neither adds nor removes fees. -1 = unknown (current options).
Int travelMode = -1
Int travelFootOption = -1
Location snapCandidateLocation = None
String lastSnapLog = ""

; Unpaid transit fees, collected automatically when the player has credits.
Int transitDebt = 0
Int pollsSinceDebtCollect = 0

; Current trip.
Bool bTripActive = False
Bool bTripOriginSurface = False
Bool bTripOriginStation = False
Bool bTripOriginAboard = False
Bool bTripOriginSeat = False
Planet tripOriginPlanet = None
Bool bFarTravelDeparted = False
Bool bFarTravelArrived = False
Bool bJumpSeen = False
Bool bJumpAnimated = False
Bool bJumpDone = False
Bool bJumpFailed = False
Bool bLandingInProgress = False

;-- Properties --------------------------------------------------------------------
ReferenceAlias Property PlayerShip Auto Const mandatory
LocationRefType Property Ship_PilotSeat_RefType Auto Const
Message Property ModUninstalledMsg Auto Const
; Fee notifications (not message boxes); %.0f placeholders for the numbers.
Message Property FootFeeMsg Auto Const
Message Property FootFeeDebtMsg Auto Const
Message Property SystemFeeMsg Auto Const
Message Property SystemFeeDebtMsg Auto Const
Message Property InterstellarFeeMsg Auto Const
Message Property InterstellarFeeDebtMsg Auto Const
Message Property DebtPartialMsg Auto Const
Message Property DebtPaidMsg Auto Const
Message Property UnauthorizedMsg Auto Const
Message Property UnauthorizedDebtMsg Auto Const
GameplayOption Property FTR_GPO_Mode Auto Const
; Fast travel on foot: 0 Per mode, 1 Always allowed (charged, not blocked).
GameplayOption Property FTR_GPO_Foot Auto Const
; Fee and debt notifications: 0 Shown, 1 Hidden (the credits sound stays).
GameplayOption Property FTR_GPO_Notices Auto Const
; Shortcut cost: 0 Credits, 1 Health (environmental damage and afflictions).
GameplayOption Property FTR_GPO_Cost Auto Const
; Base game: environmental gameplay quest (afflictions), environmental damage
; (yellow health bar) and health.
Quest Property SQ_ENV Auto Const
ActorValue Property EnvDmg Auto Const
ActorValue Property Health Auto Const
Message Property HealthTollMsg Auto Const
Message Property UnauthorizedHealthMsg Auto Const
; Screen flash for environmental damage (base game ExplosionRadioactiveImod).
ImageSpaceModifier Property EnvDamageImod Auto Const

;-- Events ------------------------------------------------------------------------

Event OnAliasInit()
  Self.RegisterForMenuOpenCloseEvent("FaderMenu")
EndEvent

Event OnAliasShutdown()
  Self.UnregisterShipEvents()
  Self.UnregisterForGameplayOptionChangedEvent()
  Self.UnregisterForAllMenuOpenCloseEvents()
  Self.UnregisterForPlayerTeleport()
  Self.CancelTimer(PollTimerID)
  Self.ResetTrip()
  Self.RemoveTravelLayer()
  Self.MigrateLegacy()
  bModEnabled = False
  ModUninstalledMsg.ShowAsHelpMessage("", 5.0, 0.0, 1)
EndEvent

Event OnMenuOpenCloseEvent(String asMenuName, Bool abOpening)
  ; FaderMenu closes when the game finishes loading: reliable init point.
  If asMenuName == "FaderMenu"
    If !abOpening && !bModEnabled
      Self.EnableMod()
    EndIf
  ElseIf asMenuName == "GalaxyStarMapMenu" || asMenuName == "MonocleMenu"
    If asMenuName == "GalaxyStarMapMenu"
      bMapOpen = abOpening
    Else
      bScannerOpen = abOpening
    EndIf
    If !abOpening
      travelMenuClosedTime = Utility.GetCurrentRealTime()
    EndIf
  EndIf
EndEvent

Event OnTimer(Int aiTimerID)
  If aiTimerID == PollTimerID
    Self.RegisterShipEvents()
    Self.UpdateTravelLayer()
    Self.UpdatePlayerSnapshot()
    Self.CollectTransitDebt()
    Self.StartTimer(1.0, PollTimerID)
  ElseIf aiTimerID == FinalizeTimerID
    Self.FinalizeTrip("arrival")
  ElseIf aiTimerID == TripTimeoutTimerID
    Self.FinalizeTrip("timeout")
  ElseIf aiTimerID == FootTimerID
    Self.FinalizeFootTravel()
  ElseIf aiTimerID == SnapshotTimerID
    Self.SnapshotAfterLocationChange()
  EndIf
EndEvent

; Re-reads the player position after loading a save (the snapshot stored in
; the save is already valid; this only refreshes it).
Event OnPlayerLoadGame()
  Self.MigrateLegacy()
  If bModEnabled
    Self.RegisterTravelEvents()
    appliedBlocks = -1
    Self.UpdateTravelLayer()
    Self.StartTimer(1.0, PollTimerID)
    If !bTripActive
      Self.TakePlayerSnapshot()
      pollLastLocation = Game.GetPlayer().GetCurrentLocation()
    EndIf
    Self.Log("Game loaded: onSurface=" + bSnapOnSurface + " inStation=" + bSnapInStation + " aboard=" + bSnapAboardShip + " planet=" + snapPlanet)
  EndIf
EndEvent

; Options changed in the settings menu.
Event OnGameplayOptionChanged(GameplayOption[] aChangedOptions)
  Self.Log("Options changed")
  Self.UpdateTravelLayer()
EndEvent

Event OnLocationChange(Location akOldLoc, Location akNewLoc)
  Self.Log("Player location: " + akOldLoc + " -> " + akNewLoc)
  Self.UpdateTravelLayer()
  ; Walking in or out of the ship: refresh the trip origin soon, the player
  ; may open the star map (which pauses the poll) right away.
  If bModEnabled && !bTripActive
    snapCandidateLocation = akNewLoc
    Self.StartTimer(1.0, SnapshotTimerID)
  EndIf
EndEvent

Event OnSit(ObjectReference akFurniture)
  Self.UpdateTravelLayer()
  If bModEnabled && !bTripActive
    Self.TakePlayerSnapshot()
  EndIf
EndEvent

Event OnGetUp(ObjectReference akFurniture)
  Self.UpdateTravelLayer()
  If bModEnabled && !bTripActive
    Self.TakePlayerSnapshot()
  EndIf
EndEvent

; Fast travel of the player: map, scanner, but also the New Atlantis tram and
; other scripted fast travels. Only the ones right after the map or the
; scanner are the player's own.
; The menu close event arrives after this one, so the menu check is done when
; the fast travel is finalized.
Event OnPlayerFastTravel()
  Self.Log("Fast travel: trip=" + bTripActive + " on=" + bModEnabled)
  If !bModEnabled || bTripActive
    Return
  EndIf
  fastTravelTime = Utility.GetCurrentRealTime()
  bFootTravelPending = True
  bFootFromFlight = !bSnapOnSurface && !bSnapInStation
  bFootFromStation = bSnapInStation
  Self.StartTimer(FootFinalizeDelay, FootTimerID)
  Self.KeepTravelOptions()
EndEvent

; Required registration for OnPlayerFastTravel; teleports themselves are not used.
Event OnPlayerTeleport()
EndEvent

; Same system travel. States: 0 = departure, 1 = arrival (any order).
Event SpaceshipReference.OnShipFarTravel(SpaceshipReference akSender, Location aDepartureLocation, Location aArrivalLocation, Int aState)
  Self.Log("FarTravel state " + aState + " " + aDepartureLocation + " -> " + aArrivalLocation)
  Self.BeginTrip()
  If aState == 0
    bFarTravelDeparted = True
  ElseIf aState == 1
    bFarTravelArrived = True
  EndIf
  Self.MaybeScheduleFinalize()
EndEvent

Event SpaceshipReference.OnShipLanding(SpaceshipReference akSender, Bool abComplete)
  Self.Log("Landing complete=" + abComplete)
  If !abComplete
    Self.BeginTrip()
    bLandingInProgress = True
    Self.CancelTimer(FinalizeTimerID)
  Else
    bLandingInProgress = False
    Self.FinalizeTrip("landing")
  EndIf
EndEvent

; Another system. States: 0 = initiated, 1 = animation started, 2 = completed,
; 3 = failed (any order). Star map shortcuts skip state 1.
Event SpaceshipReference.OnShipGravJump(SpaceshipReference akSender, Location aDestination, Int aState)
  Self.Log("GravJump state " + aState + " -> " + aDestination)
  Self.BeginTrip()
  bJumpSeen = True
  If aState == 1
    bJumpAnimated = True
  ElseIf aState == 2
    bJumpDone = True
  ElseIf aState == 3
    bJumpDone = True
    bJumpFailed = True
  EndIf
  Self.MaybeScheduleFinalize()
EndEvent

;-- Options -----------------------------------------------------------------------

; Level of a slider option (0, 1, 2...), or aiDefault when the option is not set.
Int Function GetLevel(GameplayOption akOption, Int aiDefault)
  If akOption == None
    Return aiDefault
  EndIf
  Return (akOption.GetValue() + 0.5) as Int
EndFunction

Int Function GetMode()
  Return Self.GetLevel(FTR_GPO_Mode, DefaultMode)
EndFunction

; Modes that block fast travel on foot charge the normal fee instead when it is
; always allowed. The game uses the same permission for the star map, so from
; outside the ship it can then reach the orbit of the current planet: that
; still pays as an unauthorized jump.
Int Function GetFootLevel(Int aiMode, Int aiFootOption)
  If aiMode >= 3 && aiFootOption >= 1
    Return 1
  ElseIf aiMode >= 3
    Return 3
  ElseIf aiMode == 2
    Return 1
  EndIf
  Return 0
EndFunction

Int Function GetFootOption()
  Return Self.GetLevel(FTR_GPO_Foot, 0)
EndFunction

; Remembers the options at the start of a travel.
Function KeepTravelOptions()
  travelMode = Self.GetMode()
  travelFootOption = Self.GetFootOption()
EndFunction

Int Function GetTakeoffLevel(Int aiMode)
  If aiMode >= 3
    Return 3
  ElseIf aiMode >= 1
    Return 1
  EndIf
  Return 0
EndFunction

Int Function GetSpaceLevel(Int aiMode)
  If aiMode >= 4
    Return 3
  ElseIf aiMode >= 1
    Return 2
  EndIf
  Return 0
EndFunction

Bool Function IsPilotSeatRequired(Int aiMode)
  Return aiMode >= 4
EndFunction

;-- Travel blocks -----------------------------------------------------------------

; True when the player is seated in a ship pilot seat.
Bool Function IsPlayerInPilotSeat()
  ObjectReference seat = Game.GetPlayer().GetFurnitureUsing()
  Return seat != None && Ship_PilotSeat_RefType != None && seat.HasRefType(Ship_PilotSeat_RefType)
EndFunction

; Applies the blocks of the current options to the player's situation.
; Blocks (bit flags): 1 = fast travel, 2 = far travel (same system star map),
; 4 = grav jump.
Function UpdateTravelLayer()
  If !bModEnabled
    Return
  EndIf
  Int mode = Self.GetMode()
  Int footLevel = Self.GetFootLevel(mode, Self.GetFootOption())
  Bool bInSpace = Self.IsPlayerInSpace()
  Bool bInPilotSeat = Self.IsPlayerInPilotSeat()
  ; Flying (undocked) player ship, with the player aboard.
  Bool bFlying = bInSpace && Self.IsPlayerAboardOwnShip() && !Self.IsPlayerShipDocked()

  Bool bBlockFast = False
  Bool bBlockFar = False
  Bool bBlockJump = False
  ; Always allowed fast travel on foot also works from the landed ship. The star
  ; map can then reach the orbit of the current planet: unauthorized jump.
  ; Not in a station or a docked ship: from there the star map can land the ship
  ; on the planet below, and only fast travel blocking stops it.
  Bool bAboard = Self.IsPlayerAboardOwnShip()
  Bool bStation = Self.IsPlayerShipDocked() || (bInSpace && !bAboard && !bInPilotSeat)
  Bool bGrounded = !bInSpace || bStation
  Bool bFootAllowed = !bInSpace && !bStation && footLevel < 3

  ; Foot travel blocked: no fast travel on a surface or in a station (or another
  ; ship, unless the player is piloting it) outside the player ship
  ; (it would also block the star map).
  If (footLevel >= 3 || (bStation && Self.GetTakeoffLevel(mode) >= 3)) && !bAboard && !(bInSpace && bInPilotSeat)
    bBlockFast = True
  EndIf
  ; Manual takeoff: star map only from a flying ship. On a surface the star
  ; map can still reach the orbit of the current planet: aboard, only fast
  ; travel blocking stops it (manual takeoff still works). Outside the ship it
  ; cannot be blocked (fast travel there is up to the foot travel option): it
  ; pays the highest takeoff fee.
  If Self.GetTakeoffLevel(mode) >= 3 && !bFlying
    bBlockFar = True
    bBlockJump = True
    If bGrounded && bAboard && !bFootAllowed
      bBlockFast = True
    EndIf
  EndIf
  ; Cruise only: no star map travel inside a system.
  If Self.GetSpaceLevel(mode) >= 3
    bBlockFar = True
  EndIf
  ; Pilot seat required: star map only from the pilot seat. The star map can
  ; still reach the orbit of the current planet: aboard, fast travel blocking
  ; stops it; outside the ship it pays the highest takeoff fee.
  If Self.IsPilotSeatRequired(mode) && !bInPilotSeat
    bBlockFar = True
    bBlockJump = True
    If bAboard && !bFootAllowed
      bBlockFast = True
    EndIf
  EndIf

  Int blocks = 0
  If bBlockFast
    blocks += 1
  EndIf
  If bBlockFar
    blocks += 2
  EndIf
  If bBlockJump
    blocks += 4
  EndIf
  If blocks == appliedBlocks
    Return
  EndIf
  appliedBlocks = blocks
  Self.Log("Blocks: fast=" + bBlockFast + " far=" + bBlockFar + " jump=" + bBlockJump)

  If blocks == 0
    Self.RemoveTravelLayer()
    appliedBlocks = 0
    Return
  EndIf
  If travelLayer == None
    travelLayer = inputEnableLayer.Create()
  EndIf
  travelLayer.EnableFastTravel(!bBlockFast)
  travelLayer.EnableFarTravel(!bBlockFar)
  travelLayer.EnableGravJump(!bBlockJump)
  ; Keeps cruise mode available while far travel is blocked.
  travelLayer.SetCruiseModeRequiresFarTravel(!bBlockFar)
EndFunction

Function RemoveTravelLayer()
  If travelLayer != None
    travelLayer.EnableFastTravel(True)
    travelLayer.EnableFarTravel(True)
    travelLayer.EnableGravJump(True)
    travelLayer.SetCruiseModeRequiresFarTravel(True)
    travelLayer.Delete()
    travelLayer = None
  EndIf
  appliedBlocks = -1
EndFunction

;-- Player position ---------------------------------------------------------------

; True when the player is in space, including inside a ship that is in space.
Bool Function IsPlayerInSpace()
  Actor player = Game.GetPlayer()
  If player.IsInSpace()
    Return True
  EndIf
  SpaceshipReference playerShipRef = player.GetCurrentShipRef()
  Return playerShipRef != None && playerShipRef.IsInSpace()
EndFunction

; Takes a snapshot of the player's position once it is stable (same location
; on two consecutive polls) and no trip is in progress. It is the origin of
; the next trip.
Function UpdatePlayerSnapshot()
  If bTripActive
    Return
  EndIf
  Actor player = Game.GetPlayer()
  Location currentLoc = player.GetCurrentLocation()
  If currentLoc == pollLastLocation
    Self.TakePlayerSnapshot()
  EndIf
  pollLastLocation = currentLoc
EndFunction

; Takes the snapshot 1 s after a location change if no trip started and the
; player is still there (a trip also changes the location).
Function SnapshotAfterLocationChange()
  If bTripActive || snapCandidateLocation == None
    Return
  EndIf
  If Game.GetPlayer().GetCurrentLocation() == snapCandidateLocation
    Self.TakePlayerSnapshot()
    pollLastLocation = snapCandidateLocation
  EndIf
  snapCandidateLocation = None
EndFunction

Function TakePlayerSnapshot()
  Bool bInSpace = Self.IsPlayerInSpace()
  bSnapOnSurface = !bInSpace
  bSnapAboardShip = Self.IsPlayerAboardOwnShip()
  bSnapInPilotSeat = Self.IsPlayerInPilotSeat()
  ; "Station": in space and either off the player ship or aboard it while
  ; docked. Only a flying (undocked) player ship counts as a legal origin.
  bSnapInStation = bInSpace && (!bSnapAboardShip || Self.IsPlayerShipDocked())
  snapPlanet = Game.GetPlayer().GetCurrentPlanet()
  If DebugTrace
    String snap = bSnapOnSurface + "/" + bSnapInStation + "/" + bSnapAboardShip + "/" + bSnapInPilotSeat + "/" + snapPlanet
    If snap != lastSnapLog
      lastSnapLog = snap
      Self.Log("Snapshot surface/station/aboard/seat/planet: " + snap)
    EndIf
  EndIf
EndFunction

; True when the player is inside the current player ship.
Bool Function IsPlayerAboardOwnShip()
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  Return currentShip != None && Game.GetPlayer().GetCurrentShipRef() == currentShip
EndFunction

Bool Function IsPlayerShipDocked()
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  Return currentShip != None && currentShip.IsDocked()
EndFunction

;-- Fast travel on foot -----------------------------------------------------------

; Charges a fast travel on foot that did not turn into a ship trip.
Function FinalizeFootTravel()
  If !bFootTravelPending
    Return
  EndIf
  bFootTravelPending = False
  If bTripActive
    Return
  EndIf
  ; Map or scanner closed shortly before the fast travel, or right after it.
  Bool bFromMenu = bMapOpen || bScannerOpen || travelMenuClosedTime >= fastTravelTime - FootMenuWindow
  Self.Log("Foot travel: fromMenu=" + bFromMenu + " closed=" + (travelMenuClosedTime - fastTravelTime))
  If !bFromMenu
    Return
  EndIf
  Int footLevel = Self.GetFootLevel(travelMode, travelFootOption)
  ; Blocked, but the game let it through: unauthorized, without the ship mass
  ; (the ship is not used). Not from a flying ship: that is not on foot.
  Bool bUnauthorized = (footLevel >= 3 && !bFootFromFlight) || (bFootFromStation && Self.GetTakeoffLevel(travelMode) >= 3)
  Int fee = Self.GetFootFee(footLevel) as Int
  If bUnauthorized
    fee = FeeUnauthorized as Int
  EndIf
  Self.Log("Foot travel fee: " + fee + " unauthorized=" + bUnauthorized)
  If fee <= 0
    Return
  EndIf
  If Self.IsHealthCost()
    ; On foot: no environmental damage, only a chance of affliction.
    Self.ApplyHealthCost(0.0, 25, bUnauthorized)
    Return
  EndIf
  Int charged = Self.TakeCredits(fee)
  Int unpaid = fee - charged
  transitDebt += unpaid
  If bUnauthorized
    If unpaid > 0
      Self.Notify(UnauthorizedDebtMsg, "Unauthorized jump: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
    Else
      Self.Notify(UnauthorizedMsg, "Unauthorized jump: -" + charged + " credits", charged, 0)
    EndIf
  ElseIf unpaid > 0
    Self.Notify(FootFeeDebtMsg, "Fast travel fee: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
  Else
    Self.Notify(FootFeeMsg, "Fast travel fee: -" + charged + " credits", charged, 0)
  EndIf
EndFunction

; Foot fee of a level. Blocked (3) pays FeeUnauthorized instead (see
; FinalizeFootTravel); this one is only used from a flying ship.
Float Function GetFootFee(Int aiLevel)
  If aiLevel == 1
    Return FeeFootLow
  ElseIf aiLevel >= 2
    Return FeeFootHigh
  EndIf
  Return 0.0
EndFunction

Float Function GetTakeoffFee(Int aiLevel)
  If aiLevel == 1
    Return FeeTakeoffLow
  ElseIf aiLevel >= 2
    Return FeeTakeoffHigh
  EndIf
  Return 0.0
EndFunction

;-- Trip tracking -----------------------------------------------------------------

; Starts tracking a trip from the player snapshot, unless one is in progress.
Function BeginTrip()
  If !bModEnabled || bTripActive
    Return
  EndIf
  bTripActive = True
  ; A fast travel on foot that becomes a ship trip is charged by the trip.
  bFootTravelPending = False
  Self.CancelTimer(FootTimerID)
  bTripOriginSurface = bSnapOnSurface
  bTripOriginStation = bSnapInStation
  bTripOriginAboard = bSnapAboardShip
  bTripOriginSeat = bSnapInPilotSeat
  tripOriginPlanet = snapPlanet
  bFarTravelDeparted = False
  bFarTravelArrived = False
  bJumpSeen = False
  bJumpAnimated = False
  bJumpDone = False
  bJumpFailed = False
  bLandingInProgress = False
  Self.StartTimer(TripTimeoutSeconds, TripTimeoutTimerID)
  ; Last: reading the options lets other events of this trip run meanwhile, and
  ; what they set must not be reset afterwards.
  Self.KeepTravelOptions()
  Self.Log("Trip start: fromSurface=" + bTripOriginSurface + " fromStation=" + bTripOriginStation + " aboard=" + bTripOriginAboard + " seat=" + bTripOriginSeat + " planet=" + tripOriginPlanet)
EndFunction

; (Re)starts the finalize countdown once no part of the trip is still in
; progress: a departure without arrival, a grav jump not completed, or a
; landing not completed.
Function MaybeScheduleFinalize()
  If !bTripActive
    Return
  EndIf
  Self.CancelTimer(FinalizeTimerID)
  If bLandingInProgress
    Return
  EndIf
  If bJumpSeen && !bJumpDone
    Return
  EndIf
  If bFarTravelDeparted && !bFarTravelArrived
    Return
  EndIf
  Self.StartTimer(TripFinalizeDelay, FinalizeTimerID)
EndFunction

; Works out the skipped steps of the finished trip and charges them.
Function FinalizeTrip(String asReason)
  If !bTripActive
    Return
  EndIf
  ; Trip in progress in a save of an older version.
  If travelMode < 0
    Self.KeepTravelOptions()
  EndIf
  Int takeoffLevel = Self.GetTakeoffLevel(travelMode)
  Int spaceLevel = Self.GetSpaceLevel(travelMode)
  Float takeoffFee = Self.GetTakeoffFee(takeoffLevel)
  Int footLevel = Self.GetFootLevel(travelMode, travelFootOption)
  Float footFee = Self.GetFootFee(footLevel)
  Bool bSeatRequired = Self.IsPilotSeatRequired(travelMode)
  Bool bArrivedOnSurface = !Self.IsPlayerInSpace()
  Planet arrivalPlanet = Game.GetPlayer().GetCurrentPlanet()

  Bool bJumped = bJumpSeen && bJumpDone && !bJumpFailed
  Bool bFromGround = bTripOriginSurface || bTripOriginStation
  ; Another system without an animated grav jump from a flying ship.
  Bool bOtherSystem = bJumped && (bArrivedOnSurface || bFromGround || !bJumpAnimated)
  ; Same system, landing on another planet without reaching its orbit.
  Bool bOtherPlanet = !bJumped && bArrivedOnSurface && arrivalPlanet != None && tripOriginPlanet != None && arrivalPlanet != tripOriginPlanet
  ; Surface -> surface of the same planet.
  Bool bSamePlanet = !bJumped && bTripOriginSurface && bArrivedOnSurface && arrivalPlanet != None && arrivalPlanet == tripOriginPlanet
  ; Skipped takeoff. Within the same planet the ship trip counts as atmospheric
  ; flight (free); on foot it is a fast travel on foot (bWalked).
  Bool bDeparture = bFromGround && !bSamePlanet && (!bJumped || bOtherSystem)
  ; On foot: walking to the ship, also when the map sends the ship to another
  ; point of the same planet. With manual takeoff, from aboard too: there is no
  ; free flight without taking off.
  Bool bWalked = (bDeparture || bSamePlanet) && !bTripOriginAboard
  If bSamePlanet && takeoffLevel >= 3
    bWalked = True
  EndIf
  ; Unauthorized jumps: blocked steps the game let through. A takeoff from
  ; outside the ship (the star map can reach the orbit of the current planet),
  ; or leaving the system without the grav jump animation in cruise only.
  Bool bTakeoffUnauthorized = bDeparture && (takeoffLevel >= 3 || (bSeatRequired && !bTripOriginSeat))
  Bool bSpaceUnauthorized = spaceLevel >= 3 && (bOtherSystem || bOtherPlanet)
  ; Moving the ship to another point of the planet when that is blocked.
  Bool bWalkUnauthorized = bWalked && footLevel >= 3
  If bWalkUnauthorized
    footFee = 0.0 ; replaced by the unauthorized fee
  EndIf

  Self.Log("Trip end (" + asReason + "): toSurface=" + bArrivedOnSurface + " planet=" + arrivalPlanet + " jump=" + bJumped + " animated=" + bJumpAnimated + " departure=" + bDeparture + " walked=" + bWalked + " otherPlanet=" + bOtherPlanet + " otherSystem=" + bOtherSystem)
  Self.ResetTrip()
  ; The arrival point is the origin of the next trip.
  Self.TakePlayerSnapshot()
  pollLastLocation = Game.GetPlayer().GetCurrentLocation()
  Self.ChargeTrip(bWalked, bDeparture, bWalkUnauthorized, bTakeoffUnauthorized, bSpaceUnauthorized, bOtherPlanet, bOtherSystem, spaceLevel, takeoffFee, footFee)
EndFunction

Function ResetTrip()
  Self.CancelTimer(FinalizeTimerID)
  Self.CancelTimer(TripTimeoutTimerID)
  bTripActive = False
  bTripOriginSurface = False
  bTripOriginStation = False
  bTripOriginAboard = False
  bTripOriginSeat = False
  tripOriginPlanet = None
  bFarTravelDeparted = False
  bFarTravelArrived = False
  bJumpSeen = False
  bJumpAnimated = False
  bJumpDone = False
  bJumpFailed = False
  bLandingInProgress = False
EndFunction

;-- Fees --------------------------------------------------------------------------

; Mass of a ship, as shown in the ship menu.
Float Function GetShipMass(SpaceshipReference akShip)
  ActorValue massValue = Game.GetForm(ShipMassFormID) as ActorValue
  If massValue == None
    Return 0.0
  EndIf
  Return akShip.GetValue(massValue)
EndFunction

; Charges one fee for all the skipped steps of a ship trip, with the vanilla
; credits sound. If the player cannot afford it, the remaining credits are
; taken and the unpaid part is added to the transit debt.
Function ChargeTrip(Bool abWalked, Bool abDeparture, Bool abWalkUnauthorized, Bool abTakeoffUnauthorized, Bool abSpaceUnauthorized, Bool abOtherPlanet, Bool abOtherSystem, Int aiSpaceLevel, Float afTakeoffFee, Float afFootFee)
  ; One fixed fee per trip that replaces the fees of the unauthorized steps;
  ; the ship mass is always added to it (so it always costs more than paying).
  Float penalty = 0.0
  If abWalkUnauthorized || abTakeoffUnauthorized || abSpaceUnauthorized
    penalty = FeeUnauthorized
  EndIf
  Float shipFee = 0.0
  If abDeparture && !abTakeoffUnauthorized
    shipFee += afTakeoffFee
  EndIf
  If aiSpaceLevel >= 1 && !abSpaceUnauthorized
    If abOtherSystem
      shipFee += FeeOtherSystem
    ElseIf abOtherPlanet
      shipFee += FeeOtherPlanet
    EndIf
  EndIf
  If penalty > 0.0 || (aiSpaceLevel >= 2 && shipFee > 0.0)
    SpaceshipReference currentShip = PlayerShip.GetShipRef()
    If currentShip != None
      shipFee += Self.GetShipMass(currentShip) * FeeMassFactor
    EndIf
  EndIf
  Float walkFee = 0.0
  If abWalked
    walkFee = afFootFee
  EndIf

  Int fee = (penalty + shipFee + walkFee) as Int
  If fee <= 0
    Return
  EndIf
  If Self.IsHealthCost()
    ; Same steps, paid with environmental damage and afflictions. On foot: no environmental damage.
    Float damagePct = 0.0
    Int chance = 0
    If walkFee > 0.0
      chance = 25
    EndIf
    If abDeparture && !abTakeoffUnauthorized && afTakeoffFee > 0.0
      damagePct += Utility.RandomFloat(0.05, 0.10)
      chance = 25
    EndIf
    If aiSpaceLevel >= 1 && !abSpaceUnauthorized
      If abOtherSystem
        damagePct += Utility.RandomFloat(0.20, 0.30)
        chance = 75
      ElseIf abOtherPlanet
        damagePct += Utility.RandomFloat(0.10, 0.20)
        chance = 50
      EndIf
    EndIf
    Self.ApplyHealthCost(damagePct, chance, penalty > 0.0)
    Return
  EndIf
  Int charged = Self.TakeCredits(fee)
  Int unpaid = fee - charged
  transitDebt += unpaid
  Self.Log("Fee: " + charged + "/" + fee + " (penalty " + penalty + ", ship " + shipFee + ", walk " + walkFee + ") debt=" + transitDebt)
  If penalty > 0.0
    If unpaid > 0
      Self.Notify(UnauthorizedDebtMsg, "Unauthorized jump: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
    Else
      Self.Notify(UnauthorizedMsg, "Unauthorized jump: -" + charged + " credits", charged, 0)
    EndIf
  ElseIf shipFee <= 0.0
    If unpaid > 0
      Self.Notify(FootFeeDebtMsg, "Fast travel fee: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
    Else
      Self.Notify(FootFeeMsg, "Fast travel fee: -" + charged + " credits", charged, 0)
    EndIf
  ElseIf abOtherSystem
    If unpaid > 0
      Self.Notify(InterstellarFeeDebtMsg, "Interstellar transit fee: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
    Else
      Self.Notify(InterstellarFeeMsg, "Interstellar transit fee: -" + charged + " credits", charged, 0)
    EndIf
  Else
    If unpaid > 0
      Self.Notify(SystemFeeDebtMsg, "System transit fee: -" + charged + " credits (" + unpaid + " added to transit debt)", charged, unpaid)
    Else
      Self.Notify(SystemFeeMsg, "System transit fee: -" + charged + " credits", charged, 0)
    EndIf
  EndIf
EndFunction

;-- Health cost ---------------------------------------------------------------------

; Shortcut cost paid with health instead of credits (FTR_GPO_Cost = 1).
Bool Function IsHealthCost()
  Return Self.GetLevel(FTR_GPO_Cost, 0) >= 1
EndFunction

; Health cost of one trip. afDamagePct: environmental damage as a
; fraction of max health; aiChance: chance (%) of a random affliction. An
; unauthorized jump gives 1-3 afflictions for sure and environmental damage down to 10%
; health. Never goes below 10% health.
; EnvDmg is a percentage of max health (0-100), not health points. DamageValue
; raises it and the game heals it; ModValue would make it permanent.
Function ApplyHealthCost(Float afDamagePct, Int aiChance, Bool abUnauthorized)
  Actor player = Game.GetPlayer()
  Float maxHealth = player.GetBaseValue(Health)
  ; Most environmental damage (%) the player can take without going below the floor.
  Float room = 100.0 * (1.0 - HealthFloorFactor) - player.GetValue(EnvDmg)
  If room < 0.0 || player.GetValue(Health) <= maxHealth * HealthFloorFactor
    room = 0.0
  EndIf
  Float envDamage = 0.0
  Int afflictions = 0
  If abUnauthorized
    envDamage = room
    afflictions = Utility.RandomInt(1, 3)
  Else
    envDamage = 100.0 * afDamagePct
    If envDamage > room
      envDamage = room
    EndIf
    If aiChance > 0 && Utility.RandomInt(1, 100) <= aiChance
      afflictions = 1
    EndIf
  EndIf
  If envDamage > 0.0
    player.DamageValue(EnvDmg, envDamage)
    ; Damage feedback: always shown, even with notices hidden.
    If EnvDamageImod
      EnvDamageImod.Apply(1.0)
    EndIf
    If abUnauthorized
      Game.ShakeCamera(None, 0.8, 1.5)
    Else
      Game.ShakeCamera(None, 0.4, 0.8)
    EndIf
  EndIf
  Int i = 0
  While i < afflictions
    Self.GainRandomAffliction(!abUnauthorized)
    i += 1
  EndWhile
  Self.Log("Health cost: environmental damage " + envDamage + "% (now " + player.GetValue(EnvDmg) + "%, health " + player.GetValue(Health) + "/" + maxHealth + ") afflictions " + afflictions + " (chance " + aiChance + ")")
  If abUnauthorized
    Self.Notify(UnauthorizedHealthMsg, "Unauthorized jump: severe environmental damage.", 0, 0)
  ElseIf envDamage > 0.0 || afflictions > 0
    Self.Notify(HealthTollMsg, "Fast travel without flight precautions takes a toll on your body.", 0, 0)
  EndIf
EndFunction

; Any affliction of the game, through its own affliction system.
Function GainRandomAffliction(Bool abSkillCheck)
  SQ_ENV_AfflictionsScript afflictionQuest = SQ_ENV as SQ_ENV_AfflictionsScript
  If afflictionQuest == None
    Return
  EndIf
  ENV_AfflictionScript[] all = afflictionQuest.AfflictionData
  If all == None || all.Length == 0
    Return
  EndIf
  ENV_AfflictionScript affliction = all[Utility.RandomInt(0, all.Length - 1)]
  If affliction != None
    affliction.Gain(abSkillCheck)
  EndIf
EndFunction

; Notices option set to Hidden: no mod notices, only the game's credits notice.
Bool Function AreNoticesHidden()
  Return Self.GetLevel(FTR_GPO_Notices, 0) >= 1
EndFunction

; Shows a notification from a Message form (localizable; the text uses %.0f
; for each number). Falls back to the English text when the form is not set.
Function Notify(Message akMsg, String asFallback, Int aiArg1, Int aiArg2)
  If Self.AreNoticesHidden()
    Return
  EndIf
  If akMsg != None
    akMsg.Show(aiArg1 as Float, aiArg2 as Float, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
  Else
    Debug.Notification(asFallback)
  EndIf
EndFunction

; Pays the transit debt with the player's credits, at most once every
; DebtCollectIntervalPolls polls so small loot pickups do not spam notices.
Function CollectTransitDebt()
  If transitDebt <= 0
    Return
  EndIf
  pollsSinceDebtCollect += 1
  If pollsSinceDebtCollect < DebtCollectIntervalPolls
    Return
  EndIf
  pollsSinceDebtCollect = 0

  Int paid = Self.TakeCredits(transitDebt)
  If paid <= 0
    Return
  EndIf
  transitDebt -= paid
  Self.Log("Debt paid: " + paid + " remaining=" + transitDebt)
  If transitDebt > 0
    Self.Notify(DebtPartialMsg, "Transit debt: -" + paid + " credits (" + transitDebt + " outstanding)", paid, transitDebt)
  Else
    Self.Notify(DebtPaidMsg, "Transit debt paid: -" + paid + " credits", paid, 0)
  EndIf
EndFunction

; Removes up to aiAmount credits from the player, with the vanilla credits
; sound, and returns how many were taken.
Int Function TakeCredits(Int aiAmount)
  Actor player = Game.GetPlayer()
  MiscObject credits = Game.GetCredits()
  Int taken = aiAmount
  Int available = player.GetItemCount(credits)
  If taken > available
    taken = available
  EndIf
  If taken > 0
    If Self.AreNoticesHidden()
      ; Notices hidden: only the game's own "-X credits" notice and sound.
      player.RemoveItem(credits, taken, False, None)
    Else
      ; The mod shows its own notice: silent removal plus the credits sound.
      player.RemoveItem(credits, taken, True, None)
      WwiseEvent creditsSound = Game.GetForm(CreditsDownSoundFormID) as WwiseEvent
      If creditsSound != None
        creditsSound.PlayUI()
      EndIf
    EndIf
  EndIf
  Return taken
EndFunction

Function Log(String asText)
  If DebugTrace
    Debug.Notification("[FTR] " + asText)
    Debug.Trace("[FTR] " + asText, 0)
  EndIf
EndFunction

;-- Event registration ------------------------------------------------------------

; Keeps remote ship events bound to the current player ship after ship changes.
Function RegisterShipEvents()
  SpaceshipReference currentShip = PlayerShip.GetShipRef()
  If currentShip != lastShipRef
    Self.UnregisterShipEvents()
    If currentShip != None
      Self.RegisterForRemoteEvent(currentShip, "OnShipFarTravel")
      Self.RegisterForRemoteEvent(currentShip, "OnShipGravJump")
      Self.RegisterForRemoteEvent(currentShip, "OnShipLanding")
    EndIf
    lastShipRef = currentShip
  EndIf
EndFunction

; Removes all remote event registrations from the last known player ship,
; including the ones 2.x used (OnShipSystemPowerChange, OnShipTakeOff).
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

; Fast travel and menu events used to detect fast travel on foot.
Function RegisterTravelEvents()
  Self.RegisterForPlayerTeleport()
  Self.RegisterForMenuOpenCloseEvent("GalaxyStarMapMenu")
  Self.RegisterForMenuOpenCloseEvent("MonocleMenu")
  ; After MigrateLegacy, which removes the 2.x registration.
  Self.RegisterForGameplayOptionChangedEvent()
  bMapOpen = False
  bScannerOpen = False
  ; Real time restarts with the game.
  travelMenuClosedTime = -1000.0
  bFootTravelPending = False
EndFunction

;-- Mod lifecycle -----------------------------------------------------------------

; Starts event polling and takes the first player snapshot.
Function EnableMod()
  Self.MigrateLegacy()
  Self.RegisterShipEvents()
  Self.RegisterTravelEvents()
  bModEnabled = True
  Self.ResetTrip()
  Self.TakePlayerSnapshot()
  pollLastLocation = Game.GetPlayer().GetCurrentLocation()
  appliedBlocks = -1
  Self.UpdateTravelLayer()
  Self.StartTimer(1.0, PollTimerID)
  If DebugInstallNotice
    Debug.Notification("[FTR] Mod installed")
    Debug.Trace("[FTR] Mod installed", 0)
  EndIf
EndFunction

;-- Legacy cleanup ----------------------------------------------------------------

; Saves made with older versions keep the input layer that blocked travel
; (2.x) or the 3.0 test builds, the ship events 2.x used, and the gameplay
; option registration of the removed "Enable" option. Removes them; harmless
; when already clean.
Function MigrateLegacy()
  If LocalSystemTravel != None
    Self.DeleteLayer(LocalSystemTravel)
    LocalSystemTravel = None
  EndIf
  If testLayer != None
    Self.DeleteLayer(testLayer)
    testLayer = None
  EndIf
  Self.UnregisterForGameplayOptionChangedEvent()
  If lastShipRef != None
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipSystemPowerChange")
    Self.UnregisterForRemoteEvent(lastShipRef, "OnShipTakeOff")
  EndIf
EndFunction

; Restores every travel mode of an input layer and deletes it.
Function DeleteLayer(inputEnableLayer akLayer)
  akLayer.EnableFastTravel(True)
  akLayer.EnableFarTravel(True)
  akLayer.EnableCruiseMode(True)
  akLayer.EnableGravJump(True)
  akLayer.SetCruiseModeRequiresFarTravel(True)
  akLayer.Delete()
EndFunction
