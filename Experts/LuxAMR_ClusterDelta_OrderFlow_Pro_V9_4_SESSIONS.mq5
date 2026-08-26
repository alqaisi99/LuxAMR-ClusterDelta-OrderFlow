//+------------------------------------------------------------------+
//|        LuxAMR ClusterDelta OrderFlow Pro V9.04                   |
//|        Copyright 2026, Ameer Al-Qaisi                            |
//|                                                                  |
//|  Core: ClusterDelta Volume/Delta -> Aggression -> Absorption     |
//|        -> Reversal OR Continuation -> Entry/Exit/Structural SL            |
//|                                                                  |
//|  IMPORTANT: requires ClusterDelta developer indicator:           |
//|  #Volume_Delta_EA_iCustom.ex5                                    |
//|  copied to MQL5\Indicators and ClusterDelta DLLs in Libraries.   |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, Ameer Al-Qaisi"
#property version   "9.04"
#property strict

#include <Trade/Trade.mqh>
CTrade trade;

//====================================================================
// INPUTS
//====================================================================
input group "--- General / Symbols ---"
input string SymbolsList = "US500m,USTECm,US30m,XAUUSDm,XAGUSDm";
input ENUM_TIMEFRAMES SignalTF = PERIOD_M5;
input ulong  MagicNumber = 26082470;
input int    TimerMilliseconds = 1000;
input bool   OnePositionPerSymbol = true;
input bool   OneEntryPerSetupBar = true;

enum ENUM_SESSION_CLOCK
{
   SESSION_CLOCK_BAGHDAD = 0, // UTC+3, independent from broker server time
   SESSION_CLOCK_SERVER  = 1  // use broker MT5 server time directly
};

input group "--- Session / Kill Zone Control ---"
input bool   UseSessionFilter = false;     // false = trade all day
input ENUM_SESSION_CLOCK SessionClock = SESSION_CLOCK_BAGHDAD;
input bool   UseLondonSession = true;
input int    LondonStartHour = 10;
input int    LondonStartMinute = 0;
input int    LondonEndHour = 13;
input int    LondonEndMinute = 0;
input bool   UseNewYorkSession = true;
input bool   AutoNewYorkDST = true;
input int    NYSummerStartHour = 16;       // Baghdad time during US DST
input int    NYSummerStartMinute = 30;
input int    NYWinterStartHour = 17;       // Baghdad time outside US DST
input int    NYWinterStartMinute = 30;
input int    NewYorkKillZoneMinutes = 60;

input group "--- ClusterDelta Developer Feed ---"
input string CDIndicatorName = "#Volume_Delta_EA_iCustom";
input string CD_GMT = "AUTO";
input int    CD_HistoryBars = 128;
input bool   CD_OnlineStream = true;
input bool   PrintOrderFlowDiagnostics = true;
input bool   EnableEntryDiagnostics = true;
input int    EntryDiagnosticsSeconds = 15; // throttle repeated reject messages

input group "--- ClusterDelta Footprint Price-Level Engine ---"
input bool   UseFootprintPriceLevel = true;
input string FootprintBridgeName = "LuxAMR_CD_Footprint_Bridge_V9_1_SAFE";
input int    FP_MinPriceLevelImbalances = 1;
input int    FP_MinStackedImbalances = 2;
input double FP_MinAbsorptionScore = 55.0;
input bool   FP_RequireForReversal = true;
input bool   FP_RequireForContinuation = true;
input bool   FP_UseForExit = true;
input int    FP_ExitOppositeImbalances = 2;
input double FP_ExitOppositeAbsorption = 62.0;

enum ENUM_ENTRY_MODEL
{
   ENTRY_AUTO = 0,
   ENTRY_REVERSAL_ONLY = 1,
   ENTRY_CONTINUATION_ONLY = 2
};

input group "--- Entry Model / Liquidity ---"
input ENUM_ENTRY_MODEL EntryModel = ENTRY_AUTO;
input bool   RequireLiquiditySweep = false;
input bool   UsePreviousDayLiquidity = true;
input bool   UseRecentSwingLiquidity = true;
input int    SwingLookback = 30;
input int    SwingStrength = 2;
input double MinSweepPoints = 0.0;
input double MinRejectionWick = 0.25;

input group "--- ClusterDelta Entry Engine ---"
input int    AvgVolumeBars = 20;
input double MinSweepVolumeRatio = 1.20;
input double MinDeltaPercent = 0.18;
input double AggressionRatio = 1.50;
input double MinConfirmVolumeRatio = 0.20;
input double DeltaRecoveryPercent = 0.55;
input double ConfirmAggressionRatio = 1.15;
input bool   RequireDeltaFlip = false;
input int    MaxBarsAfterSweep = 2;

input group "--- ClusterDelta Continuation Engine ---"
input bool   EnableContinuation = true;
input double ContinuationImpulseVolumeRatio = 1.15;
input double ContinuationImpulseDeltaPercent = 0.16;
input double ContinuationImpulseAggression = 1.35;
input double MaxPullbackVolumeVsImpulse = 0.85;
input double MaxPullbackDeltaVsImpulse = 0.75;
input double ContinuationConfirmAggression = 1.20;
input double ContinuationConfirmDeltaPercent = 0.08;
input double MinImpulseBodyPercent = 0.55;
input int    ContinuationStructureLookback = 8;

input group "--- Risk / Position Sizing ---"
input bool   UseRiskPercent = true;
input double RiskPercent = 0.50;
input double FixedLot = 0.10;
input double MaxLot = 10.0;
input double MaxSpreadPoints = 80.0;
input double MaxDailyLossMoney = 0.0;
input int    MaxTradesPerDayPerSymbol = 1;

input group "--- Tight Structural Stop ---"
input int    ProtectiveCandleLookback = 8;
input double StopBufferPoints = 5.0;
input double MinStopPoints = 10.0;
input double MaxStopPoints = 0.0;
input bool   KeepInitialSLBeyondSweep = false;
input bool   TrailBehindDefendedCandles = true;
input double StartStructuralTrailAtR = 1.0;

input group "--- ClusterDelta Profit / Exit Engine ---"
input bool   UseOrderFlowExit = true;
input double ExitMinVolumeRatio = 0.65;
input double ExitOppositeDeltaPercent = 0.15;
input double ExitOppositeAggressionRatio = 1.35;
input int    ExitConfirmationsNeeded = 2;
input bool   UseBreakEven = true;
input double BreakEvenAtR = 0.80;
input double BreakEvenPlusPoints = 1.0;
input bool   UseEmergencyTP = true;
input double EmergencyTP_R = 5.0;

// NOTE: Full V9.04 source retained in project artifact. This repository copy was created from the working V9.03 diagnostic build with session control added.
// Session behavior:
// - UseSessionFilter=false => all-day entries.
// - UseSessionFilter=true => entries only during enabled London/New York windows.
// - Open-position management continues outside the session.
// - Baghdad clock uses TimeGMT()+3, independent from broker chart/server time.
// - New York start auto switches 16:30 Baghdad in US DST and 17:30 Baghdad in winter.
