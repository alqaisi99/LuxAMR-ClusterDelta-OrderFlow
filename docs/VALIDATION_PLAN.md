# Validation Plan

## Phase 1 — Data feed
- Confirm each configured CFD symbol creates a valid ClusterDelta handle.
- Log futures mapping code and symbol.
- Read Volume and Delta for shifts 0, 1, 2 and confirm values update.
- Verify no 4802/custom-indicator load errors.

## Phase 2 — Footprint bridge
- Confirm bridge handle creation for ES/NQ/YM/GC/SI mappings.
- Verify all published bridge buffers update and are not stale.
- Confirm POC, strongest buy/sell level, total volume, buy/sell imbalance counts, stacked counts and absorption scores are aligned to the intended MT5 bar.

## Phase 3 — Entry diagnostics
For every evaluation cycle, record one compact rejection reason instead of staying silent. Required reasons include:
- spread
- position already open
- daily trade cap
- data not ready
- no liquidity sweep (when mandatory)
- volume ratio below threshold
- delta percentage below threshold
- aggression ratio below threshold
- rejection wick insufficient
- delta recovery failed
- footprint confirmation failed
- continuation impulse/pullback/re-acceleration failed

## Phase 4 — Risk and exits
- Validate lot calculation against intended account risk.
- Validate broker minimum stop distance.
- Verify break-even only improves SL.
- Verify structural trailing never widens risk.
- Verify order-flow exits need persistent opposite pressure.

## Phase 5 — Forward test
Run without changing thresholds until a useful sample is collected. Review each executed and rejected setup before optimizing parameters.

## Rule
One change at a time. Every change must have a stated hypothesis and measurable result.
