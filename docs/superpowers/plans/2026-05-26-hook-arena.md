# Hook Arena Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and demo a Uniswap v4 Hook Arena on X Layer where BULL/BEAR swaps and liquidity actions update faction scores and the leading faction receives a dynamic fee advantage.

**Architecture:** Use a Foundry contracts workspace for the Hook, demo ERC20 tokens, tests, and deployment scripts. Use a Vite React dashboard for arena reads, swap/add-liquidity actions, and event display. Keep the MVP to one BULL/BEAR pool, while storing Hook state by `PoolId` so the mechanism remains template-ready.

**Tech Stack:** Solidity 0.8.26, Foundry, Uniswap v4 core/periphery, OpenZeppelin ERC20, TypeScript, Vite, React, wagmi, viem, X Layer chain id `196`.

---

## File Structure

- `foundry.toml`: Foundry compiler, remappings, optimizer, and test config.
- `package.json`: root scripts for contracts, frontend, formatting, and local checks.
- `.env.example`: required deployment and frontend variables.
- `contracts/src/ArenaHook.sol`: main v4 Hook with scoring, leader detection, dynamic fee override, and read helpers.
- `contracts/src/ArenaToken.sol`: simple mintable demo ERC20 for `BULL` and `BEAR`.
- `contracts/src/libraries/ArenaTypes.sol`: shared faction enum and arena state structs.
- `contracts/script/DeployArena.s.sol`: deploy BULL, BEAR, ArenaHook, initialize the pool, and write addresses.
- `contracts/test/ArenaHook.t.sol`: unit tests for scoring, leader detection, and fee selection.
- `frontend/index.html`: Vite entry HTML.
- `frontend/package.json`: frontend dependencies and scripts.
- `frontend/src/App.tsx`: main Arena Dashboard.
- `frontend/src/arenaConfig.ts`: chain, contract addresses, ABIs, and pool metadata.
- `frontend/src/hooks/useArena.ts`: read/write hooks for arena state, swap, and liquidity.
- `frontend/src/styles.css`: dashboard styling.
- `README.md`: project overview, mechanism, setup, deployment, demo steps, and submission checklist.
- `deployments/xlayer.json`: generated addresses after deployment.

## Task 1: Scaffold Repository

**Files:**
- Create: `package.json`
- Create: `foundry.toml`
- Create: `.gitignore`
- Create: `.env.example`
- Create: `contracts/src/.gitkeep`
- Create: `contracts/test/.gitkeep`
- Create: `contracts/script/.gitkeep`
- Create: `frontend/.gitkeep`

- [ ] **Step 1: Create root package scripts**

Create `package.json`:

```json
{
  "name": "hook-arena",
  "private": true,
  "version": "0.1.0",
  "scripts": {
    "test:contracts": "forge test",
    "build:contracts": "forge build",
    "frontend:install": "npm --prefix frontend install",
    "frontend:dev": "npm --prefix frontend run dev",
    "frontend:build": "npm --prefix frontend run build",
    "check": "npm run build:contracts && npm run test:contracts && npm run frontend:build"
  },
  "devDependencies": {}
}
```

- [ ] **Step 2: Create Foundry config**

Create `foundry.toml`:

```toml
[profile.default]
src = "contracts/src"
test = "contracts/test"
script = "contracts/script"
out = "contracts/out"
libs = ["contracts/lib"]
solc_version = "0.8.26"
optimizer = true
optimizer_runs = 200
evm_version = "cancun"
fs_permissions = [{ access = "read-write", path = "./deployments" }]

remappings = [
  "@openzeppelin/contracts/=contracts/lib/openzeppelin-contracts/contracts/",
  "@uniswap/v4-core/=contracts/lib/v4-core/",
  "@uniswap/v4-periphery/=contracts/lib/v4-periphery/"
]
```

- [ ] **Step 3: Add environment template**

Create `.env.example`:

```bash
XLAYER_RPC_URL=https://rpc.xlayer.tech
XLAYER_CHAIN_ID=196
PRIVATE_KEY=replace_with_deployer_private_key
POOL_MANAGER=0x000000000004444c5dc75cB358380D2e3dE08A90
POSITION_MANAGER=0x3c3Ea4B57a46241e54610e5f022E5c45859A1017
UNIVERSAL_ROUTER=0x0FFf3a1eFfF5B07560574Ff22b8397b88CB0BCf7
VITE_XLAYER_RPC_URL=https://rpc.xlayer.tech
VITE_ARENA_DEPLOYMENTS_PATH=/deployments/xlayer.json
```

- [ ] **Step 4: Add ignore rules**

Create `.gitignore`:

```gitignore
.env
node_modules/
frontend/node_modules/
frontend/dist/
contracts/out/
contracts/cache/
broadcast/
deployments/*.local.json
```

- [ ] **Step 5: Install contract dependencies**

Run:

```bash
forge install OpenZeppelin/openzeppelin-contracts Uniswap/v4-core Uniswap/v4-periphery --no-commit
```

Expected: `contracts/lib/openzeppelin-contracts`, `contracts/lib/v4-core`, and `contracts/lib/v4-periphery` exist.

- [ ] **Step 6: Verify scaffold**

Run:

```bash
forge build
```

Expected: build succeeds or reports no source contracts yet without dependency path errors.

- [ ] **Step 7: Commit scaffold**

```bash
git add package.json foundry.toml .env.example .gitignore contracts frontend
git commit -m "chore: scaffold Hook Arena workspace"
```

## Task 2: Add Shared Arena Types and Token

**Files:**
- Create: `contracts/src/libraries/ArenaTypes.sol`
- Create: `contracts/src/ArenaToken.sol`
- Test: `contracts/test/ArenaToken.t.sol`

- [ ] **Step 1: Write token tests**

Create `contracts/test/ArenaToken.t.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import "../src/ArenaToken.sol";

contract ArenaTokenTest is Test {
    function testConstructorMintsInitialSupply() public {
        ArenaToken token = new ArenaToken("Bull Arena", "BULL", address(this), 1_000_000 ether);

        assertEq(token.name(), "Bull Arena");
        assertEq(token.symbol(), "BULL");
        assertEq(token.balanceOf(address(this)), 1_000_000 ether);
        assertEq(token.totalSupply(), 1_000_000 ether);
    }
}
```

- [ ] **Step 2: Run failing token test**

Run:

```bash
forge test --match-path contracts/test/ArenaToken.t.sol -vv
```

Expected: FAIL because `ArenaToken.sol` does not exist.

- [ ] **Step 3: Add shared types**

Create `contracts/src/libraries/ArenaTypes.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

library ArenaTypes {
    enum Faction {
        None,
        Bull,
        Bear
    }

    struct ArenaState {
        uint256 bullSwapPower;
        uint256 bearSwapPower;
        uint256 bullLpControl;
        uint256 bearLpControl;
        uint256 lastUpdated;
    }
}
```

- [ ] **Step 4: Add demo ERC20**

Create `contracts/src/ArenaToken.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract ArenaToken is ERC20 {
    constructor(string memory name_, string memory symbol_, address recipient, uint256 initialSupply) ERC20(name_, symbol_) {
        _mint(recipient, initialSupply);
    }
}
```

- [ ] **Step 5: Verify token test passes**

Run:

```bash
forge test --match-path contracts/test/ArenaToken.t.sol -vv
```

Expected: PASS.

- [ ] **Step 6: Commit token work**

```bash
git add contracts/src/libraries/ArenaTypes.sol contracts/src/ArenaToken.sol contracts/test/ArenaToken.t.sol
git commit -m "feat: add arena demo tokens"
```

## Task 3: Implement Arena Scoring Core

**Files:**
- Create: `contracts/src/ArenaHook.sol`
- Test: `contracts/test/ArenaHook.t.sol`

- [ ] **Step 1: Write scoring tests**

Create the initial `contracts/test/ArenaHook.t.sol` with a testable wrapper:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Test.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaTypes} from "../src/libraries/ArenaTypes.sol";

contract ArenaHookHarness is ArenaHook {
    constructor(IPoolManager manager) ArenaHook(manager) {}

    function recordSwapPowerExternal(PoolId poolId, ArenaTypes.Faction faction, uint256 amount) external {
        _recordSwapPower(poolId, faction, amount);
    }

    function recordLpControlExternal(PoolId poolId, uint256 bullAmount, uint256 bearAmount) external {
        _recordLpControl(poolId, bullAmount, bearAmount);
    }
}

contract ArenaHookTest is Test {
    ArenaHookHarness hook;
    PoolId poolId = PoolId.wrap(bytes32(uint256(1)));

    function setUp() public {
        hook = new ArenaHookHarness(IPoolManager(address(0x4444)));
    }

    function testSwapPowerUpdatesLeader() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);

        (uint256 bullScore, uint256 bearScore) = hook.getScores(poolId);

        assertEq(bullScore, 100 ether);
        assertEq(bearScore, 0);
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.Bull));
    }

    function testLpControlCanFlipLeader() public {
        hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);
        hook.recordLpControlExternal(poolId, 0, 150 ether);

        (uint256 bullScore, uint256 bearScore) = hook.getScores(poolId);

        assertEq(bullScore, 100 ether);
        assertEq(bearScore, 150 ether);
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.Bear));
    }

    function testTieHasNoLeader() public {
        assertEq(uint8(hook.getLeader(poolId)), uint8(ArenaTypes.Faction.None));
    }
}
```

- [ ] **Step 2: Run failing scoring tests**

Run:

```bash
forge test --match-path contracts/test/ArenaHook.t.sol -vv
```

Expected: FAIL because `ArenaHook.sol` does not exist.

- [ ] **Step 3: Implement scoring methods**

Create `contracts/src/ArenaHook.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {BaseHook} from "@uniswap/v4-periphery/src/utils/BaseHook.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {ArenaTypes} from "./libraries/ArenaTypes.sol";

contract ArenaHook is BaseHook {
    using ArenaTypes for ArenaTypes.ArenaState;

    uint24 public constant BASE_FEE = 3000;
    uint24 public constant LEADER_FEE = 1000;

    mapping(PoolId => ArenaTypes.ArenaState) internal arenaStates;

    event SwapPowerUpdated(PoolId indexed poolId, ArenaTypes.Faction indexed faction, uint256 amount, uint256 bullScore, uint256 bearScore);
    event LpControlUpdated(PoolId indexed poolId, uint256 bullAmount, uint256 bearAmount, uint256 bullScore, uint256 bearScore);

    constructor(IPoolManager manager) BaseHook(manager) {}

    function getHookPermissions() public pure override returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: false,
            afterInitialize: false,
            beforeAddLiquidity: false,
            afterAddLiquidity: true,
            beforeRemoveLiquidity: false,
            afterRemoveLiquidity: true,
            beforeSwap: true,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    function getArenaState(PoolId poolId) external view returns (ArenaTypes.ArenaState memory) {
        return arenaStates[poolId];
    }

    function getScores(PoolId poolId) public view returns (uint256 bullScore, uint256 bearScore) {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];
        bullScore = state.bullSwapPower + state.bullLpControl;
        bearScore = state.bearSwapPower + state.bearLpControl;
    }

    function getLeader(PoolId poolId) public view returns (ArenaTypes.Faction) {
        (uint256 bullScore, uint256 bearScore) = getScores(poolId);
        if (bullScore > bearScore) return ArenaTypes.Faction.Bull;
        if (bearScore > bullScore) return ArenaTypes.Faction.Bear;
        return ArenaTypes.Faction.None;
    }

    function getCurrentFeeForDirection(PoolId poolId, bool buyBull) public view returns (uint24) {
        ArenaTypes.Faction leader = getLeader(poolId);
        if (leader == ArenaTypes.Faction.Bull && buyBull) return LEADER_FEE;
        if (leader == ArenaTypes.Faction.Bear && !buyBull) return LEADER_FEE;
        return BASE_FEE;
    }

    function _recordSwapPower(PoolId poolId, ArenaTypes.Faction faction, uint256 amount) internal {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];
        if (faction == ArenaTypes.Faction.Bull) {
            state.bullSwapPower += amount;
        } else if (faction == ArenaTypes.Faction.Bear) {
            state.bearSwapPower += amount;
        }
        state.lastUpdated = block.timestamp;
        (uint256 bullScore, uint256 bearScore) = getScores(poolId);
        emit SwapPowerUpdated(poolId, faction, amount, bullScore, bearScore);
    }

    function _recordLpControl(PoolId poolId, uint256 bullAmount, uint256 bearAmount) internal {
        ArenaTypes.ArenaState storage state = arenaStates[poolId];
        state.bullLpControl += bullAmount;
        state.bearLpControl += bearAmount;
        state.lastUpdated = block.timestamp;
        (uint256 bullScore, uint256 bearScore) = getScores(poolId);
        emit LpControlUpdated(poolId, bullAmount, bearAmount, bullScore, bearScore);
    }
}
```

- [ ] **Step 4: Verify scoring tests pass**

Run:

```bash
forge test --match-path contracts/test/ArenaHook.t.sol -vv
```

Expected: PASS.

- [ ] **Step 5: Commit scoring core**

```bash
git add contracts/src/ArenaHook.sol contracts/test/ArenaHook.t.sol
git commit -m "feat: add arena scoring core"
```

## Task 4: Add Hook Callback Logic

**Files:**
- Modify: `contracts/src/ArenaHook.sol`
- Modify: `contracts/test/ArenaHook.t.sol`

- [ ] **Step 1: Add fee and direction tests**

Append tests to `contracts/test/ArenaHook.t.sol`:

```solidity
function testLeaderBuyingDirectionGetsDiscount() public {
    hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bull, 100 ether);

    assertEq(hook.getCurrentFeeForDirection(poolId, true), hook.LEADER_FEE());
    assertEq(hook.getCurrentFeeForDirection(poolId, false), hook.BASE_FEE());
}

function testBearLeaderBuyingDirectionGetsDiscount() public {
    hook.recordSwapPowerExternal(poolId, ArenaTypes.Faction.Bear, 100 ether);

    assertEq(hook.getCurrentFeeForDirection(poolId, false), hook.LEADER_FEE());
    assertEq(hook.getCurrentFeeForDirection(poolId, true), hook.BASE_FEE());
}
```

- [ ] **Step 2: Run callback-adjacent tests**

Run:

```bash
forge test --match-path contracts/test/ArenaHook.t.sol -vv
```

Expected: PASS for fee helper behavior before integrating the live v4 callback surface.

- [ ] **Step 3: Implement v4 callback imports and skeletons**

Modify `contracts/src/ArenaHook.sol` imports:

```solidity
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
```

Add callback methods to `ArenaHook`:

```solidity
function _beforeSwap(
    address,
    PoolKey calldata key,
    IPoolManager.SwapParams calldata params,
    bytes calldata
) internal override returns (bytes4, BeforeSwapDelta, uint24) {
    bool buyBull = _isBuyingToken0(params);
    uint24 fee = getCurrentFeeForDirection(key.toId(), buyBull);
    return (BaseHook.beforeSwap.selector, BeforeSwapDeltaLibrary.ZERO_DELTA, fee);
}

function _afterSwap(
    address,
    PoolKey calldata key,
    IPoolManager.SwapParams calldata,
    BalanceDelta delta,
    bytes calldata
) internal override returns (bytes4, int128) {
    int128 token0Delta = delta.amount0();
    int128 token1Delta = delta.amount1();

    if (token0Delta > 0) {
        _recordSwapPower(key.toId(), ArenaTypes.Faction.Bull, uint128(token0Delta));
    } else if (token1Delta > 0) {
        _recordSwapPower(key.toId(), ArenaTypes.Faction.Bear, uint128(token1Delta));
    }

    return (BaseHook.afterSwap.selector, 0);
}

function _afterAddLiquidity(
    address,
    PoolKey calldata key,
    IPoolManager.ModifyLiquidityParams calldata,
    BalanceDelta delta,
    BalanceDelta,
    bytes calldata
) internal override returns (bytes4, BalanceDelta) {
    uint256 bullAmount = delta.amount0() > 0 ? uint128(delta.amount0()) : 0;
    uint256 bearAmount = delta.amount1() > 0 ? uint128(delta.amount1()) : 0;
    _recordLpControl(key.toId(), bullAmount, bearAmount);
    return (BaseHook.afterAddLiquidity.selector, BalanceDelta.wrap(0));
}

function _afterRemoveLiquidity(
    address,
    PoolKey calldata key,
    IPoolManager.ModifyLiquidityParams calldata,
    BalanceDelta delta,
    BalanceDelta,
    bytes calldata
) internal override returns (bytes4, BalanceDelta) {
    uint256 bullAmount = delta.amount0() > 0 ? uint128(delta.amount0()) : 0;
    uint256 bearAmount = delta.amount1() > 0 ? uint128(delta.amount1()) : 0;
    _recordLpControl(key.toId(), bullAmount, bearAmount);
    return (BaseHook.afterRemoveLiquidity.selector, BalanceDelta.wrap(0));
}

function _isBuyingToken0(IPoolManager.SwapParams calldata params) internal pure returns (bool) {
    return params.zeroForOne == false;
}
```

- [ ] **Step 4: Build callback integration**

Run:

```bash
forge build
```

Expected: PASS. If v4 callback signatures differ in the installed dependency version, inspect `contracts/lib/v4-periphery/src/utils/BaseHook.sol`, update the signatures to match that version exactly, then rerun `forge build`.

- [ ] **Step 5: Run all contract tests**

Run:

```bash
forge test -vv
```

Expected: PASS.

- [ ] **Step 6: Commit callback logic**

```bash
git add contracts/src/ArenaHook.sol contracts/test/ArenaHook.t.sol
git commit -m "feat: connect arena scoring to v4 hooks"
```

## Task 5: Add Deployment Script

**Files:**
- Create: `contracts/script/DeployArena.s.sol`
- Create: `deployments/.gitkeep`
- Modify: `README.md`

- [ ] **Step 1: Create deployment script**

Create `contracts/script/DeployArena.s.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import {ArenaHook} from "../src/ArenaHook.sol";
import {ArenaToken} from "../src/ArenaToken.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";

contract ArenaHookCreate2Deployer {
    function deploy(bytes32 salt, IPoolManager poolManager) external returns (ArenaHook hook) {
        hook = new ArenaHook{salt: salt}(poolManager);
    }
}

contract DeployArena is Script {
    uint256 internal constant INITIAL_SUPPLY = 1_000_000 ether;
    uint160 internal constant ARENA_HOOK_FLAGS = 0x05c0;

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerKey);
        address poolManager = vm.envAddress("POOL_MANAGER");

        vm.startBroadcast(deployerKey);

        ArenaToken bull = new ArenaToken("Bull Arena", "BULL", deployer, INITIAL_SUPPLY);
        ArenaToken bear = new ArenaToken("Bear Arena", "BEAR", deployer, INITIAL_SUPPLY);
        ArenaHookCreate2Deployer hookDeployer = new ArenaHookCreate2Deployer();
        bytes32 salt = _findHookSalt(address(hookDeployer), IPoolManager(poolManager));
        ArenaHook hook = hookDeployer.deploy(salt, IPoolManager(poolManager));

        vm.stopBroadcast();

        string memory json = "deployment";
        vm.serializeAddress(json, "bull", address(bull));
        vm.serializeAddress(json, "bear", address(bear));
        vm.serializeAddress(json, "arenaHook", address(hook));
        vm.serializeAddress(json, "poolManager", poolManager);
        string memory output = vm.serializeUint(json, "chainId", block.chainid);
        vm.writeJson(output, "deployments/xlayer.json");
    }

    function _findHookSalt(address create2Deployer, IPoolManager poolManager) internal pure returns (bytes32) {
        bytes memory initCode =
            abi.encodePacked(type(ArenaHook).creationCode, abi.encode(poolManager));
        bytes32 initCodeHash = keccak256(initCode);

        for (uint256 i = 0; i < 100_000; i++) {
            bytes32 salt = bytes32(i);
            address predicted = address(
                uint160(
                    uint256(
                        keccak256(
                            abi.encodePacked(bytes1(0xff), create2Deployer, salt, initCodeHash)
                        )
                    )
                )
            );

            if (uint160(predicted) & 0x3fff == ARENA_HOOK_FLAGS) {
                return salt;
            }
        }

        revert("NO_VALID_HOOK_SALT");
    }
}
```

The Hook constructor validates Uniswap v4 hook address permission bits. Plain `new ArenaHook(...)`
will normally revert with `HookAddressNotValid`, so the deployment script must use CREATE2 salt
mining and produce a hook address whose low 14 bits match `0x05c0`:

- `AFTER_ADD_LIQUIDITY_FLAG`
- `AFTER_REMOVE_LIQUIDITY_FLAG`
- `BEFORE_SWAP_FLAG`
- `AFTER_SWAP_FLAG`

The arena pool must also be initialized with `LPFeeLibrary.DYNAMIC_FEE_FLAG`; otherwise v4 will ignore
the fee override returned by `beforeSwap`.

- [ ] **Step 2: Add README deployment draft**

Create `README.md`:

```markdown
# Hook Arena

Hook Arena is a competitive Uniswap v4 Hook on X Layer. The first arena is a BULL/BEAR pool where swaps and liquidity actions update faction scores, and the leading faction receives a fee advantage.

## Contracts

- `ArenaHook`: records swap power and LP control per pool.
- `ArenaToken`: simple ERC20 used for the BULL and BEAR demo tokens.

## Local Checks

```bash
npm run build:contracts
npm run test:contracts
```

## Deploy

```bash
cp .env.example .env
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL" --broadcast
```

Deployment output is written to `deployments/xlayer.json`.
```

- [ ] **Step 3: Build deployment script**

Run:

```bash
forge build
```

Expected: PASS.

- [ ] **Step 4: Dry-run deployment locally**

Run:

```bash
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL"
```

Expected: script simulation succeeds when `.env` is present and funded key is configured.

- [ ] **Step 5: Commit deployment script**

```bash
git add contracts/script/DeployArena.s.sol deployments README.md
git commit -m "feat: add arena deployment script"
```

## Task 6: Scaffold Frontend Dashboard

**Files:**
- Create: `frontend/package.json`
- Create: `frontend/index.html`
- Create: `frontend/src/main.tsx`
- Create: `frontend/src/App.tsx`
- Create: `frontend/src/styles.css`
- Create: `frontend/src/arenaConfig.ts`

- [ ] **Step 1: Create frontend package**

Create `frontend/package.json`:

```json
{
  "name": "hook-arena-frontend",
  "private": true,
  "version": "0.1.0",
  "type": "module",
  "scripts": {
    "dev": "vite --host 0.0.0.0",
    "build": "tsc && vite build",
    "preview": "vite preview --host 0.0.0.0"
  },
  "dependencies": {
    "@vitejs/plugin-react": "^5.0.0",
    "typescript": "^5.8.3",
    "vite": "^6.3.5",
    "react": "^19.1.0",
    "react-dom": "^19.1.0",
    "viem": "^2.30.0",
    "wagmi": "^2.15.4",
    "@tanstack/react-query": "^5.80.0",
    "lucide-react": "^0.511.0"
  },
  "devDependencies": {
    "@types/react": "^19.1.5",
    "@types/react-dom": "^19.1.5"
  }
}
```

- [ ] **Step 2: Create Vite entry files**

Create `frontend/index.html`:

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hook Arena</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

Create `frontend/src/main.tsx`:

```tsx
import React from 'react';
import ReactDOM from 'react-dom/client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { WagmiProvider, createConfig, http } from 'wagmi';
import { xLayer } from './arenaConfig';
import App from './App';
import './styles.css';

const queryClient = new QueryClient();

const config = createConfig({
  chains: [xLayer],
  transports: {
    [xLayer.id]: http(import.meta.env.VITE_XLAYER_RPC_URL || 'https://rpc.xlayer.tech')
  }
});

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <WagmiProvider config={config}>
      <QueryClientProvider client={queryClient}>
        <App />
      </QueryClientProvider>
    </WagmiProvider>
  </React.StrictMode>
);
```

- [ ] **Step 3: Add frontend config**

Create `frontend/src/arenaConfig.ts`:

```ts
import { defineChain } from 'viem';

export const xLayer = defineChain({
  id: 196,
  name: 'X Layer',
  nativeCurrency: { name: 'OKB', symbol: 'OKB', decimals: 18 },
  rpcUrls: {
    default: { http: [import.meta.env.VITE_XLAYER_RPC_URL || 'https://rpc.xlayer.tech'] }
  },
  blockExplorers: {
    default: { name: 'OKLink', url: 'https://www.oklink.com/xlayer' }
  }
});

export const arenaHookAbi = [
  {
    type: 'function',
    name: 'getScores',
    stateMutability: 'view',
    inputs: [{ name: 'poolId', type: 'bytes32' }],
    outputs: [
      { name: 'bullScore', type: 'uint256' },
      { name: 'bearScore', type: 'uint256' }
    ]
  },
  {
    type: 'function',
    name: 'getLeader',
    stateMutability: 'view',
    inputs: [{ name: 'poolId', type: 'bytes32' }],
    outputs: [{ name: '', type: 'uint8' }]
  },
  {
    type: 'function',
    name: 'getCurrentFeeForDirection',
    stateMutability: 'view',
    inputs: [
      { name: 'poolId', type: 'bytes32' },
      { name: 'buyBull', type: 'bool' }
    ],
    outputs: [{ name: '', type: 'uint24' }]
  }
] as const;

export const arenaConfig = {
  hookAddress: (import.meta.env.VITE_ARENA_HOOK || '0x0000000000000000000000000000000000000000') as `0x${string}`,
  poolId: (import.meta.env.VITE_POOL_ID || '0x0000000000000000000000000000000000000000000000000000000000000000') as `0x${string}`
};
```

- [ ] **Step 4: Create first dashboard**

Create `frontend/src/App.tsx`:

```tsx
import { Activity, Shield, Swords } from 'lucide-react';
import { useReadContract } from 'wagmi';
import { arenaConfig, arenaHookAbi } from './arenaConfig';

function formatScore(value: unknown) {
  if (typeof value !== 'bigint') return '0';
  return Number(value / 10n ** 18n).toLocaleString();
}

function leaderLabel(value: unknown) {
  if (value === 1) return 'BULL';
  if (value === 2) return 'BEAR';
  return 'TIE';
}

export default function App() {
  const scores = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getScores',
    args: [arenaConfig.poolId]
  });

  const leader = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getLeader',
    args: [arenaConfig.poolId]
  });

  const bullFee = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getCurrentFeeForDirection',
    args: [arenaConfig.poolId, true]
  });

  const bearFee = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getCurrentFeeForDirection',
    args: [arenaConfig.poolId, false]
  });

  const bullScore = Array.isArray(scores.data) ? scores.data[0] : 0n;
  const bearScore = Array.isArray(scores.data) ? scores.data[1] : 0n;

  return (
    <main className="arena-shell">
      <section className="arena-header">
        <div>
          <p className="eyebrow">Uniswap v4 Hook on X Layer</p>
          <h1>Hook Arena</h1>
          <p className="subtitle">Every swap is a faction battle. The leading side earns a fee advantage.</p>
        </div>
        <div className="leader-card">
          <Swords size={24} />
          <span>Leader</span>
          <strong>{leaderLabel(leader.data)}</strong>
        </div>
      </section>

      <section className="scoreboard">
        <article className="faction bull">
          <Shield size={28} />
          <h2>BULL</h2>
          <strong>{formatScore(bullScore)}</strong>
          <span>Buy fee: {bullFee.data ? Number(bullFee.data) / 10000 : 0}%</span>
        </article>

        <div className="versus">VS</div>

        <article className="faction bear">
          <Shield size={28} />
          <h2>BEAR</h2>
          <strong>{formatScore(bearScore)}</strong>
          <span>Buy fee: {bearFee.data ? Number(bearFee.data) / 10000 : 0}%</span>
        </article>
      </section>

      <section className="actions">
        <button type="button"><Activity size={18} /> Buy BULL</button>
        <button type="button"><Activity size={18} /> Buy BEAR</button>
        <button type="button"><Shield size={18} /> Add Liquidity</button>
      </section>
    </main>
  );
}
```

- [ ] **Step 5: Add dashboard styles**

Create `frontend/src/styles.css` with a two-faction layout and fixed button sizes:

```css
:root {
  color: #161616;
  background: #f7f5ef;
  font-family: Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
}

body {
  margin: 0;
}

button {
  border: 0;
  cursor: pointer;
  font: inherit;
}

.arena-shell {
  min-height: 100vh;
  padding: 32px;
  box-sizing: border-box;
}

.arena-header {
  display: flex;
  justify-content: space-between;
  gap: 24px;
  align-items: flex-start;
}

.eyebrow {
  margin: 0 0 8px;
  color: #5f5f5f;
  font-size: 14px;
}

h1 {
  margin: 0;
  font-size: 56px;
  line-height: 1;
}

.subtitle {
  max-width: 620px;
  color: #3d3d3d;
  font-size: 18px;
}

.leader-card {
  min-width: 160px;
  border: 1px solid #d7d0c2;
  border-radius: 8px;
  padding: 16px;
  background: white;
  display: grid;
  gap: 8px;
}

.leader-card strong {
  font-size: 28px;
}

.scoreboard {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 72px minmax(0, 1fr);
  gap: 16px;
  align-items: stretch;
  margin-top: 40px;
}

.faction {
  min-height: 260px;
  border-radius: 8px;
  padding: 24px;
  display: grid;
  align-content: center;
  gap: 12px;
  color: white;
}

.bull {
  background: #b42318;
}

.bear {
  background: #0f6b57;
}

.faction h2 {
  margin: 0;
  font-size: 24px;
}

.faction strong {
  font-size: 48px;
}

.versus {
  display: grid;
  place-items: center;
  font-weight: 800;
}

.actions {
  margin-top: 24px;
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}

.actions button {
  height: 44px;
  min-width: 150px;
  border-radius: 8px;
  background: #161616;
  color: white;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

@media (max-width: 760px) {
  .arena-shell {
    padding: 20px;
  }

  .arena-header {
    display: grid;
  }

  h1 {
    font-size: 40px;
  }

  .scoreboard {
    grid-template-columns: 1fr;
  }

  .versus {
    min-height: 36px;
  }
}
```

- [ ] **Step 6: Install and build frontend**

Run:

```bash
npm --prefix frontend install
npm run frontend:build
```

Expected: frontend production build succeeds.

- [ ] **Step 7: Commit frontend scaffold**

```bash
git add frontend package.json
git commit -m "feat: add arena dashboard scaffold"
```

## Task 7: Add Frontend Contract Actions

**Files:**
- Create: `frontend/src/hooks/useArena.ts`
- Modify: `frontend/src/App.tsx`
- Modify: `frontend/src/arenaConfig.ts`

- [ ] **Step 1: Add action config placeholders**

Modify `frontend/src/arenaConfig.ts` by adding router/token addresses and minimal ERC20 ABI:

```ts
export const erc20Abi = [
  {
    type: 'function',
    name: 'approve',
    stateMutability: 'nonpayable',
    inputs: [
      { name: 'spender', type: 'address' },
      { name: 'amount', type: 'uint256' }
    ],
    outputs: [{ name: '', type: 'bool' }]
  }
] as const;

export const addresses = {
  bull: (import.meta.env.VITE_BULL_TOKEN || '0x0000000000000000000000000000000000000000') as `0x${string}`,
  bear: (import.meta.env.VITE_BEAR_TOKEN || '0x0000000000000000000000000000000000000000') as `0x${string}`,
  universalRouter: (import.meta.env.VITE_UNIVERSAL_ROUTER || '0x0FFf3a1eFfF5B07560574Ff22b8397b88CB0BCf7') as `0x${string}`,
  positionManager: (import.meta.env.VITE_POSITION_MANAGER || '0x3c3Ea4B57a46241e54610e5f022E5c45859A1017') as `0x${string}`
};
```

- [ ] **Step 2: Create useArena hook**

Create `frontend/src/hooks/useArena.ts`:

```ts
import { parseEther } from 'viem';
import { useAccount, useWriteContract } from 'wagmi';
import { addresses, erc20Abi } from '../arenaConfig';

export function useArenaActions() {
  const account = useAccount();
  const writer = useWriteContract();

  async function approveBull(amount = '100') {
    return writer.writeContractAsync({
      address: addresses.bull,
      abi: erc20Abi,
      functionName: 'approve',
      args: [addresses.universalRouter, parseEther(amount)]
    });
  }

  async function approveBear(amount = '100') {
    return writer.writeContractAsync({
      address: addresses.bear,
      abi: erc20Abi,
      functionName: 'approve',
      args: [addresses.universalRouter, parseEther(amount)]
    });
  }

  return {
    account,
    approveBull,
    approveBear,
    isPending: writer.isPending
  };
}
```

- [ ] **Step 3: Wire buttons to safe first actions**

Modify `frontend/src/App.tsx` to import and use `useArenaActions`:

```tsx
import { useArenaActions } from './hooks/useArena';
```

Inside `App`, add:

```tsx
const actions = useArenaActions();
```

Replace the action buttons with:

```tsx
<section className="actions">
  <button type="button" onClick={() => actions.approveBear()} disabled={actions.isPending}>
    <Activity size={18} /> Prepare Buy BULL
  </button>
  <button type="button" onClick={() => actions.approveBull()} disabled={actions.isPending}>
    <Activity size={18} /> Prepare Buy BEAR
  </button>
  <button type="button" onClick={() => actions.approveBull()} disabled={actions.isPending}>
    <Shield size={18} /> Prepare Liquidity
  </button>
</section>
```

- [ ] **Step 4: Build frontend**

Run:

```bash
npm run frontend:build
```

Expected: PASS.

- [ ] **Step 5: Commit action wiring**

```bash
git add frontend/src
git commit -m "feat: wire arena dashboard actions"
```

## Task 8: Deploy, Verify, and Update Addresses

**Files:**
- Modify: `deployments/xlayer.json`
- Modify: `.env.example`
- Modify: `README.md`

- [ ] **Step 1: Run full local checks**

Run:

```bash
npm run build:contracts
npm run test:contracts
npm run frontend:build
```

Expected: all pass.

- [ ] **Step 2: Deploy to X Layer**

Run with a funded deployer:

```bash
source .env
forge script contracts/script/DeployArena.s.sol:DeployArena --rpc-url "$XLAYER_RPC_URL" --broadcast --verify
```

Expected: `deployments/xlayer.json` contains `bull`, `bear`, `arenaHook`, `poolManager`, and `chainId`.

- [ ] **Step 3: Create and initialize pool**

Use the Uniswap v4 periphery or a follow-up script to initialize the `BULL/BEAR` pool with `ArenaHook`, dynamic fee enabled, and an initial sqrt price of `1:1`.

Expected: record the resulting `PoolId` in `deployments/xlayer.json` as:

```json
{
  "poolId": "0x...",
  "poolCurrency0": "0x...",
  "poolCurrency1": "0x..."
}
```

- [ ] **Step 4: Update frontend env example**

Add these lines to `.env.example`:

```bash
VITE_ARENA_HOOK=0x0000000000000000000000000000000000000000
VITE_POOL_ID=0x0000000000000000000000000000000000000000000000000000000000000000
VITE_BULL_TOKEN=0x0000000000000000000000000000000000000000
VITE_BEAR_TOKEN=0x0000000000000000000000000000000000000000
```

- [ ] **Step 5: Update README addresses section**

Add to `README.md`:

```markdown
## X Layer Deployment

Live deployment metadata is stored in `deployments/xlayer.json`.

Run `jq . deployments/xlayer.json` to inspect the deployed contract addresses and pool metadata.

## Demo Checklist

1. Open the dashboard.
2. Confirm Bull and Bear scores load.
3. Execute or replay a BULL buy transaction.
4. Confirm Bull score increases.
5. Execute or replay a BEAR buy transaction.
6. Confirm Bear score increases.
7. Add liquidity.
8. Confirm LP control changes.
9. Show the leading side's fee advantage.
```

- [ ] **Step 6: Commit deployment metadata**

```bash
git add deployments/xlayer.json .env.example README.md
git commit -m "docs: record X Layer deployment"
```

## Task 9: Final Documentation and Demo Package

**Files:**
- Modify: `README.md`
- Create: `docs/demo-script.md`
- Create: `docs/submission-checklist.md`

- [ ] **Step 1: Add demo script**

Create `docs/demo-script.md`:

```markdown
# Hook Arena Demo Script

Hook Arena turns a Uniswap v4 pool into a competitive faction battle.

In this demo, BULL and BEAR are the two factions. Buying BULL gives Bull swap power. Buying BEAR gives Bear swap power. Adding liquidity increases longer-term control.

First, I buy BULL. The Bull score increases and Bull becomes the leader.

Because Bull is leading, the Hook gives BULL buyers a fee advantage. The fee state is read directly from the Hook.

Next, I buy BEAR and add liquidity. Bear catches up, and when Bear leads, the fee advantage flips.

This BULL/BEAR arena is the first implementation. The same Hook model can support meme wars, sentiment markets, community launch battles, and other competitive token pools on X Layer.
```

- [ ] **Step 2: Add submission checklist**

Create `docs/submission-checklist.md`:

```markdown
# Hook Arena Submission Checklist

- [ ] ArenaHook deployed on X Layer.
- [ ] BULL token deployed on X Layer.
- [ ] BEAR token deployed on X Layer.
- [ ] BULL/BEAR Uniswap v4 pool created with the Hook.
- [ ] At least one swap transaction updates Hook state.
- [ ] At least one liquidity transaction updates Hook state.
- [ ] Dashboard reads live Hook state.
- [ ] README includes mechanism, addresses, and demo steps.
- [ ] Demo video recorded in 1 to 3 minutes.
- [ ] Project X account created.
- [ ] X post mentions @XLayerOfficial, @Uniswap, and @flapdotsh.
- [ ] Google Form submitted before 2026-05-28 23:59 UTC.
```

- [ ] **Step 3: Expand README with pitch**

Add near the top of `README.md`:

```markdown
## Pitch

AMM pools are usually passive markets. Hook Arena makes a pool social and competitive. Every swap becomes a move in a faction battle, liquidity becomes arena control, and the leading faction receives a fee advantage through Uniswap v4 Hook logic.
```

- [ ] **Step 4: Run final checks**

Run:

```bash
npm run check
```

Expected: contract build, contract tests, and frontend build all pass.

- [ ] **Step 5: Commit final docs**

```bash
git add README.md docs
git commit -m "docs: add demo and submission materials"
```

## Self-Review

- Spec coverage: The plan covers BULL/BEAR ERC20s, ArenaHook scoring, dynamic fee helper, Hook callbacks, deployment script, frontend dashboard, README, demo script, and submission checklist.
- Scope check: The plan keeps the MVP to one arena and excludes prize pools, NFTs, seasons, factory, complex LP attribution, and AI.
- Known implementation watchpoint: v4 callback signatures can change with the installed dependency version. Task 4 explicitly requires matching `BaseHook.sol` from the installed dependency before proceeding.
- Known deployment watchpoint: pool creation and dynamic fee initialization may need a follow-up script once the exact periphery interface is confirmed in the installed v4 version.
