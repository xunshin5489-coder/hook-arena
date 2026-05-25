# Hook Arena

Hook Arena is a competitive Uniswap v4 Hook for X Layer. The first arena is a BULL/BEAR pool where swaps and liquidity actions update faction scores, and the leading faction receives a directional fee advantage.

## Contracts

- `ArenaToken`: demo ERC20 used for the BULL and BEAR arena tokens.
- `ArenaHook`: records swap power and LP control per pool, tracks the leading faction, and returns dynamic fee overrides from `beforeSwap`.

## Local Checks

```bash
forge build
forge test -vv
```

The npm wrappers are also available:

```bash
npm run build:contracts
npm run test:contracts
```

## Deploy

Copy the environment template and fill in the deployer key and X Layer PoolManager:

```bash
cp .env.example .env
```

Dry-run the script first:

```bash
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL"
```

Broadcast when the simulation succeeds:

```bash
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL" --broadcast
```

The script deploys BULL, BEAR, and `ArenaHook`, then writes `deployments/xlayer.json` with `chainId`, `poolManager`, token addresses, hook address, hook salt, and hook flags.

## Hook Address Mining

Uniswap v4 decides which callbacks to invoke from the low 14 bits of the hook address. `ArenaHook` validates those bits in its constructor, so a plain `new ArenaHook(...)` deployment will usually revert with `HookAddressNotValid`.

`DeployArena` deploys the hook through a small CREATE2 deployer and mines a salt until the hook address has low 14 bits equal to `0x05c0`, enabling:

- `afterAddLiquidity`
- `afterRemoveLiquidity`
- `beforeSwap`
- `afterSwap`

## Pool Initialization

When the BULL/BEAR pool is initialized in a follow-up script, its fee must be `LPFeeLibrary.DYNAMIC_FEE_FLAG`. Without the dynamic fee flag, Uniswap v4 will ignore the fee override returned by `ArenaHook.beforeSwap`.
