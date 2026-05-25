# Hook Arena Design

Date: 2026-05-26

## Summary

Hook Arena is a competitive Uniswap v4 Hook for X Layer. It turns a token pair pool into a faction battle where every swap and liquidity action changes the arena state.

The first demo arena is a `BULL/BEAR` pool. Buying `BULL` increases Bull power. Buying `BEAR` increases Bear power. Liquidity actions add longer-term control. The leading faction receives a fee advantage when users buy that faction's token.

The MVP focuses on one complete, verifiable arena while positioning the Hook as a reusable template for future community battles, meme wars, sentiment markets, and token launch competitions.

## Goals

- Deploy a Uniswap v4 Pool and Hook on X Layer testnet or mainnet.
- Make real swaps trigger Hook state changes.
- Make real liquidity actions trigger LP control updates.
- Use dynamic fees so the leading faction receives a fee discount when users buy its token.
- Provide a simple dashboard that shows arena state and supports demo interactions.
- Submit verifiable contract addresses, source code, README, and demo materials for the hackathon.

## Non-Goals

- No prize pool distribution.
- No NFT badges.
- No season settlement.
- No multi-arena factory in the MVP.
- No complex LP range attribution.
- No AI model or off-chain prediction system.

## Product Mechanism

Hook Arena has two factions mapped to the two pool tokens:

- Bull faction: represented by `BULL`.
- Bear faction: represented by `BEAR`.

Users do not manually join a team. Their market action defines their faction support:

- A swap that buys `BULL` increases Bull swap power.
- A swap that buys `BEAR` increases Bear swap power.
- Adding liquidity increases LP control.

Each faction has a total score:

```text
totalScore = swapPower + lpControl
```

`swapPower` represents short-term attack pressure from recent trading. `lpControl` represents longer-term commitment from liquidity. For the MVP, both values can accumulate directly from observed swap amounts and liquidity deltas.

The current leader is the faction with the higher total score. If Bull leads, buying `BULL` receives a lower fee. If Bear leads, buying `BEAR` receives a lower fee. All other directions use the base fee.

This creates the core loop:

```text
swap direction -> faction score -> leader -> fee advantage -> next swap incentive
```

## Contract Architecture

### ArenaHook

`ArenaHook` is the main Uniswap v4 Hook contract. It stores arena state per `PoolId` so the implementation can later support more than one arena, even though the MVP will deploy only the `BULL/BEAR` pool.

Expected Hook callbacks:

- `beforeSwap`: detects the intended buy direction, checks the current leader, and applies the dynamic fee for the swap.
- `afterSwap`: reads the actual swap delta and increases the swap power of the faction whose token was bought.
- `afterAddLiquidity`: increases LP control based on liquidity added.
- `afterRemoveLiquidity`: updates LP control when liquidity leaves.

The MVP should keep the fee rule simple:

- Base fee for normal swaps.
- Discount fee when the user buys the current leader token.

### Arena State

The Hook maintains a state object per pool:

```solidity
struct ArenaState {
    uint256 bullSwapPower;
    uint256 bearSwapPower;
    uint256 bullLpControl;
    uint256 bearLpControl;
    uint256 lastUpdated;
}
```

The current leader can be derived from the stored values:

```text
bullScore = bullSwapPower + bullLpControl
bearScore = bearSwapPower + bearLpControl
```

For the MVP, LP control can be split evenly across both factions for neutral full-range liquidity, or attributed from token amounts when practical. The priority is a clear, verifiable Hook-triggered state transition rather than perfect liquidity modeling.

### Faction Tokens

The demo deploys two simple ERC20 tokens:

- `BULL`
- `BEAR`

They exist to make the arena easy to demonstrate. They do not include custom tokenomics, taxes, transfer hooks, or governance.

### Read Functions

The frontend can read directly from `ArenaHook`:

- `getArenaState(poolId)`
- `getScores(poolId)`
- `getLeader(poolId)`
- `getCurrentFeeForDirection(poolId, buyBull)`

If time allows, these can be exposed through a small lens helper. The MVP can keep them on the Hook contract.

## Frontend Design

The frontend is a single-page Arena Dashboard.

Primary sections:

- Scoreboard: Bull vs Bear total score, swap power, LP control, and current leader.
- Fee Advantage: current discounted side and fee values.
- Swap Panel: buy `BULL` or buy `BEAR`, then refresh score after confirmation.
- Liquidity Panel: add a small amount of liquidity and show LP control changes.
- Hook Event Log: recent actions such as swap power gained, LP control updated, and fee advantage changed.

The first screen should show the arena itself, not a marketing landing page. The page should help judges understand and trigger the Hook behavior quickly.

## Demo Flow

The demo video should be 1 to 3 minutes:

1. Introduce the idea: AMM pools are usually passive markets; Hook Arena makes a pool competitive and social.
2. Buy `BULL`: Bull swap power rises and Bull takes the lead.
3. Show fee advantage: buying `BULL` while Bull leads receives the discounted fee.
4. Buy `BEAR` or add Bear-side support: Bear catches up or takes the lead.
5. Close with the template vision: `BULL/BEAR` is the first arena; the same Hook can power community battles, meme wars, sentiment markets, and launch competitions on X Layer.

## Hackathon Submission Strategy

The submission should emphasize:

- Innovation: swaps and LP actions become game moves inside the pool.
- Market value: communities and meme launches can compete for attention, volume, and liquidity.
- Completion: the Hook is deployed on X Layer and real swaps/liquidity actions trigger verifiable state changes.
- Extensibility: the MVP is one arena, but the Hook state model is pool-based and can become a reusable arena template.

Required deliverables:

- Contract addresses for `ArenaHook`, `BULL`, `BEAR`, and the `BULL/BEAR` v4 pool.
- Source code and deployment scripts.
- README with mechanism, addresses, and demo steps.
- Dashboard URL or local run instructions.
- X account posts mentioning `@XLayerOfficial`, `@Uniswap`, and `@flapdotsh`.
- Optional 1 to 3 minute demo video.

## Risks and Mitigations

### Uniswap v4 deployment details on X Layer

Risk: PoolManager, router, and periphery addresses may require confirmation.

Mitigation: Verify official X Layer and Uniswap v4 deployment addresses before implementation. If periphery tooling is incomplete, use scripts for pool creation and swaps while keeping the dashboard focused on state reads.

### Dynamic fee Hook behavior

Risk: The pool must be configured correctly for dynamic fee updates and Hook permissions.

Mitigation: Start with a minimal Hook test that proves fee selection before adding the full scoring logic.

### LP control attribution

Risk: Precise attribution from concentrated liquidity ranges can become too complex for the MVP.

Mitigation: Use a simple, documented LP control formula for the first version. The design only requires Hook-triggered LP state, not a perfect model.

### Frontend integration time

Risk: Full router-based swaps and liquidity actions may take longer than expected.

Mitigation: Keep scripts as a fallback for transactions, and ensure the frontend can at minimum read arena state and show changes after scripted transactions.

## Approval

This design was approved for spec writing after selecting the recommended approach: build Hook Arena Classic as the MVP, while presenting it as the first instance of a reusable Arena Hook template.
