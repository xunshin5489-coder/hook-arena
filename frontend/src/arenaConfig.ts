import { defineChain, zeroAddress } from 'viem';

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

const zeroPoolId =
  '0x0000000000000000000000000000000000000000000000000000000000000000' as const;

export const arenaConfig = {
  hookAddress: (import.meta.env.VITE_ARENA_HOOK || zeroAddress) as `0x${string}`,
  poolId: (import.meta.env.VITE_POOL_ID || zeroPoolId) as `0x${string}`
};
