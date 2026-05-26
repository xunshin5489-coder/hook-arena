# Demo Submission Copy

## Short Description

Hook Arena is a competitive Uniswap v4 Hook on X Layer. It turns a BULL/BEAR pool into an on-chain faction battle where swaps and liquidity actions update faction scores, and the leading faction receives a directional dynamic fee advantage.

## Longer Description

Hook Arena makes an AMM pool feel like an active market game instead of a passive venue. In the first arena, BULL and BEAR are two factions. Buying BULL gives Bull swap power, buying BEAR gives Bear swap power, and liquidity actions add longer-term control. ArenaHook tracks these signals on-chain and uses Uniswap v4 dynamic fee overrides so the current leading faction receives a fee advantage.

For the X Layer testnet demo, the project deploys self-hosted Uniswap v4 infrastructure because official X Layer testnet v4 deployment addresses were not available. The deployment includes PoolManager, test liquidity and swap routers, BULL, BEAR, ArenaHook, an initialized BULL/BEAR pool, and verification transactions for liquidity and swap activity.

## Key Addresses

- ArenaHook: `0xeF8023e821cc8d46B10d91130F47FFa9f52805c0`
- PoolManager: `0x14Caa0A37Ad5ccCcadB8b2708de7b776EB5ECB95`
- BULL: `0x615B375556f051e8Fa71Cc0F772B46fAC0C86037`
- BEAR: `0x8D8F06B369102444AEF188c6072c19054ffc80b8`
- Pool ID: `0x671cc46d13aaa177e445bd88f06d366bae9facb215dcb8edc2826c7e75d7ddbd`

## Verification Transactions

- Deploy Hook: `0x378c54fbf1de1202a118aaa1812510280a5c652d576044d87a96aa832d19fafa`
- Initialize Pool: `0xb3546ca6a7dbda3199df80cc6791b35a41cad0334f3413f07d7e11909a83f2e5`
- Add Liquidity: `0x0863ab8e7f47b155b7716981431e2250b0307d951dc60ce15a2118710ab69724`
- Swap: `0xd9c5c40144bc5bf491cf62bd53e4fafea846dfc27cb7868838a6831c30775f53`

## Suggested X Post

```text
Introducing Hook Arena.

A Uniswap v4 Hook on X Layer where every swap and LP action becomes part of a BULL vs BEAR faction battle.

Scores update on-chain, and the leading faction receives a directional dynamic fee advantage.

Built for Hook the Future.

@XLayerOfficial @Uniswap @flapdotsh
```
