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
  bull: (import.meta.env.VITE_BULL_TOKEN || zeroAddress) as `0x${string}`,
  bear: (import.meta.env.VITE_BEAR_TOKEN || zeroAddress) as `0x${string}`,
  universalRouter: (import.meta.env.VITE_UNIVERSAL_ROUTER ||
    '0x0FFf3a1eFfF5B07560574Ff22b8397b88CB0BCf7') as `0x${string}`,
  positionManager: (import.meta.env.VITE_POSITION_MANAGER ||
    '0x3c3Ea4B57a46241e54610e5f022E5c45859A1017') as `0x${string}`
};
