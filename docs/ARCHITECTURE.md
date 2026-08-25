# LuxAMR ClusterDelta OrderFlow Architecture

## Runtime data path
1. ClusterDelta developer feed provides futures Volume/Delta data.
2. Footprint developer source provides price-level Ask/Bid matrix data.
3. LuxAMR Footprint Bridge converts the price-level matrix into EA-readable buffers.
4. The Expert Advisor combines liquidity/order-flow conditions, manages risk, and executes trades on MT5 CFD symbols.

## Symbol mapping
- US500/SPX/SP500 -> ES futures
- USTEC/NAS/NDX/US100 -> NQ futures
- US30/DOW -> YM futures
- XAU/GOLD -> GC futures
- XAG/SILVER -> SI futures

## Validation rule
Do not modify entry thresholds until the following are verified independently:
- Volume and Delta buffers are non-zero and aligned to the correct bar.
- Ask/Bid reconstruction is mathematically consistent with Volume and Delta.
- Footprint buffers are updated on the same timeframe used by the EA.
- Imbalance and absorption metrics are derived from real price-level Ask/Bid data.
- Every rejected entry has a diagnostic reason.

## Important distinction
ClusterDelta raw Footprint Ask/Bid data is the source of truth. LuxAMR imbalance, stacked imbalance, and absorption values are derived metrics and must not be treated as identical to ClusterDelta proprietary indicator outputs unless verified.
