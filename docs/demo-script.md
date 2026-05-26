# Hook Arena Demo Video Kit

Target length: 90 seconds.

Format: real screen recording plus AI-assisted voiceover, captions, and light title cards.

Recommended recording surface:

- Dashboard: `http://localhost:5173/`
- README deployment section
- `deployments/xlayer.json`
- Optional terminal proof: `npm run check`

## Core Message

Hook Arena turns a Uniswap v4 pool into a competitive faction battle.

In the first arena, BULL and BEAR are the two factions. Swaps and liquidity actions update on-chain faction scores. The leading faction gets a directional dynamic fee advantage through the Hook.

Because official X Layer testnet Uniswap v4 deployment addresses were not provided, this demo uses self-hosted Uniswap v4 infrastructure on X Layer testnet: PoolManager, test routers, the BULL/BEAR tokens, the v4 pool, and ArenaHook are all deployed and verifiable on-chain.

## 90-Second Recording Plan

### 0:00-0:08 - Title

Screen:

- Show the Hook Arena dashboard.
- Keep the top status visible: `LIVE`, `X Layer Testnet`, current block, `v4 Dynamic Fee`.

Voiceover:

> This is Hook Arena, a Uniswap v4 Hook on X Layer that turns a trading pool into a BULL versus BEAR faction battle.

Caption:

`Hook Arena: a competitive Uniswap v4 Hook on X Layer`

### 0:08-0:24 - Mechanism

Screen:

- Hover or point at the BULL and BEAR panels.
- Show the Current Leader panel.
- Show BULL and BEAR score share.

Voiceover:

> Every swap becomes a faction move. Buying BULL gives Bull swap power. Buying BEAR gives Bear swap power. Liquidity actions add longer-term pool control. The Hook tracks those signals directly on-chain.

Caption:

`Swaps + liquidity actions update faction scores on-chain`

### 0:24-0:42 - Dynamic Fee Hook

Screen:

- Show `Current Leader: BULL`.
- Show BULL Buy Fee `0.10%`.
- Show BEAR Buy Fee `0.30%`.

Voiceover:

> The winning side receives a fee edge. In this state, Bull is leading, so buying BULL gets the discounted dynamic fee. If Bear takes the lead, the advantage flips automatically.

Caption:

`Leader gets a directional dynamic fee advantage`

### 0:42-1:04 - On-chain Proof

Screen:

- Open `deployments/xlayer.json`.
- Show the addresses for `arenaHook`, `poolManager`, `bull`, `bear`, and `poolId`.
- Then show the README verification transaction table.

Voiceover:

> This is deployed on X Layer testnet. The demo includes a self-hosted v4 PoolManager and test routers because no official v4 testnet deployment addresses were available. The pool was initialized, liquidity was added, and a swap was sent to trigger the Hook.

Caption:

`X Layer testnet deployment with verifiable Hook, pool, liquidity, and swap transactions`

### 1:04-1:20 - Code Quality / Completion

Screen:

- Show `npm run check` output or run it live if timing allows.
- Keep the line showing tests passed and frontend build completed.

Voiceover:

> The contracts are tested with Foundry, and the dashboard reads live Hook state through wagmi. The current build passes contract tests and production frontend build.

Caption:

`39 contract tests passing + live dashboard build`

### 1:20-1:30 - Closing

Screen:

- Return to the dashboard.
- Show `LIVE`, leader, scores, and fees.

Voiceover:

> This BULL versus BEAR arena is the first version. The same Hook pattern can support meme wars, sentiment pools, launch competitions, and community-driven markets on X Layer.

Caption:

`Hook Arena: programmable market competition on Uniswap v4`

## Full Voiceover Script

This is Hook Arena, a Uniswap v4 Hook on X Layer that turns a trading pool into a BULL versus BEAR faction battle.

Every swap becomes a faction move. Buying BULL gives Bull swap power. Buying BEAR gives Bear swap power. Liquidity actions add longer-term pool control. The Hook tracks those signals directly on-chain.

The winning side receives a fee edge. In this state, Bull is leading, so buying BULL gets the discounted dynamic fee. If Bear takes the lead, the advantage flips automatically.

This is deployed on X Layer testnet. The demo includes a self-hosted v4 PoolManager and test routers because no official v4 testnet deployment addresses were available. The pool was initialized, liquidity was added, and a swap was sent to trigger the Hook.

The contracts are tested with Foundry, and the dashboard reads live Hook state through wagmi. The current build passes contract tests and production frontend build.

This BULL versus BEAR arena is the first version. The same Hook pattern can support meme wars, sentiment pools, launch competitions, and community-driven markets on X Layer.

## AI Voice Prompt

Use this prompt in an AI voiceover tool:

```text
Read this as a confident hackathon founder demo voiceover. Keep the pace energetic but clear. Target 85 to 95 seconds. Avoid hype. Emphasize the Hook mechanism, live testnet deployment, and why the dynamic fee behavior matters.

[Paste the Full Voiceover Script here]
```

## AI Video Editing Prompt

Use this prompt in an AI video editor after uploading the screen recording:

```text
Create a 90-second hackathon demo video from this screen recording.

Style: clean technical product demo, high signal, no flashy crypto stock footage.

Structure:
1. Opening title: "Hook Arena"
2. Mechanism: swaps and liquidity actions update BULL/BEAR scores
3. Dynamic fee: leader receives the directional fee advantage
4. On-chain proof: show X Layer testnet addresses and verification transactions
5. Completion: show passing tests and live dashboard
6. Closing: "Programmable market competition on Uniswap v4"

Use concise lower-third captions from the provided caption list.
Do not invent claims. Keep all contract addresses and transaction hashes exactly as shown in the recording.
```

## Recording Checklist

- [ ] Start the local dashboard: `npm --prefix frontend run dev`
- [ ] Open `http://localhost:5173/`
- [ ] Wait until dashboard shows `LIVE`
- [ ] Capture `X Layer Testnet`, current block, leader, score share, and fees
- [ ] Show `deployments/xlayer.json`
- [ ] Show README verification transaction table
- [ ] Show `npm run check` success output, or use the latest terminal output if already run
- [ ] Export as 1080p MP4
- [ ] Keep final length between 1 and 3 minutes
