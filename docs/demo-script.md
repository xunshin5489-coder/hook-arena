# Hook Arena Demo Script

Hook Arena turns a Uniswap v4 pool into a competitive faction battle.

In this demo, BULL and BEAR are the two factions. Buying BULL gives Bull swap power. Buying BEAR gives Bear swap power. Adding liquidity increases longer-term control.

First, I buy BULL. The Bull score increases and Bull becomes the leader.

Because Bull is leading, the Hook gives BULL buyers a fee advantage. The fee state is read directly from the Hook.

Next, I buy BEAR and add liquidity. Bear catches up, and when Bear leads, the fee advantage flips.

This BULL/BEAR arena is the first implementation. The same Hook model can support meme wars, sentiment markets, community launch battles, and other competitive token pools on X Layer.
