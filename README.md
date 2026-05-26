# Hook Arena

Hook Arena is a competitive Uniswap v4 Hook for X Layer. The first arena is a BULL/BEAR pool where swaps and liquidity actions update faction scores, and the leading faction receives a directional fee advantage.

## Pitch

AMM pools are usually passive markets. Hook Arena makes a pool social and competitive. Every swap becomes a move in a faction battle, liquidity becomes arena control, and the leading faction receives a fee advantage through Uniswap v4 Hook logic.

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

Copy the environment template and fill in the deployer key, X Layer PoolManager, and precomputed hook salt:

```bash
cp .env.example .env
```

Load `.env` into your shell before running the `cast` commands below:

```bash
set -a; source .env; set +a
```

### Mine Hook Salt

`DeployArena` does not mine salts during deployment. It reads `HOOK_SALT` from the environment and rejects it if the predicted hook address does not have the required low 14 bits.

The CREATE2 deployer contract is the first contract created by `DeployArena`, so its address is derived from the deployer EOA and current nonce:

```bash
DEPLOYER=$(cast wallet address "$PRIVATE_KEY")
NONCE=$(cast nonce "$DEPLOYER" --rpc-url "$XLAYER_RPC_URL")
CREATE2_DEPLOYER=$(cast compute-address "$DEPLOYER" --nonce "$NONCE" | awk '{print $3}')
INIT_CODE=$(printf "%s%s" \
  "$(forge inspect contracts/src/ArenaHook.sol:ArenaHook bytecode)" \
  "$(cast abi-encode 'constructor(address)' "$POOL_MANAGER" | sed 's/^0x//')")
cast create2 --deployer "$CREATE2_DEPLOYER" --init-code "$INIT_CODE" --ends-with 05c0
```

`--ends-with 05c0` is stricter than the hook's low-14-bit requirement, but every result it returns is valid for `ArenaHook`. The focused test in `contracts/test/DeployArena.t.sol` also demonstrates the exact test-side salt loop.

Set `HOOK_SALT` to the returned salt before running the deployment script.

Dry-run the script first:

```bash
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL"
```

Dry-runs write to `deployments/xlayer.local.json` by default, which is ignored by git. After a successful dry-run, set `DEPLOYMENT_JSON_PATH=deployments/xlayer.json` for the final broadcast output:

```bash
DEPLOYMENT_JSON_PATH=deployments/xlayer.json \
  forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL" --broadcast
```

The script deploys BULL, BEAR, and `ArenaHook`, then writes deployment JSON with `chainId`, `poolManager`, token addresses, hook address, hook salt, and hook flags.

## Hook Address Mining

Uniswap v4 decides which callbacks to invoke from the low 14 bits of the hook address. `ArenaHook` validates those bits in its constructor, so a plain `new ArenaHook(...)` deployment will usually revert with `HookAddressNotValid`.

`DeployArena` deploys the hook through a small CREATE2 deployer and requires `HOOK_SALT` to produce a hook address whose low 14 bits equal `0x05c0`, enabling:

- `afterAddLiquidity`
- `afterRemoveLiquidity`
- `beforeSwap`
- `afterSwap`

## Pool Initialization

When the BULL/BEAR pool is initialized in a follow-up script, its fee must be `LPFeeLibrary.DYNAMIC_FEE_FLAG`. Without the dynamic fee flag, Uniswap v4 will ignore the fee override returned by `ArenaHook.beforeSwap`.
