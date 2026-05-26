import { defineChain } from 'viem';

const defaultRpcUrl = 'https://testrpc.xlayer.tech/terigon';
const chainId = Number(import.meta.env.VITE_XLAYER_CHAIN_ID || 1952);
const chainName = chainId === 196 ? 'X Layer' : 'X Layer Testnet';
const explorerUrl = chainId === 196 ? 'https://www.oklink.com/xlayer' : 'https://www.oklink.com/xlayer-test';

export const xLayer = defineChain({
  id: chainId,
  name: chainName,
  nativeCurrency: { name: 'OKB', symbol: 'OKB', decimals: 18 },
  rpcUrls: {
    default: { http: [import.meta.env.VITE_XLAYER_RPC_URL || defaultRpcUrl] }
  },
  blockExplorers: {
    default: { name: 'OKLink', url: explorerUrl }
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

const defaultDeployment = {
  arenaHook: '0xeF8023e821cc8d46B10d91130F47FFa9f52805c0',
  bull: '0x615B375556f051e8Fa71Cc0F772B46fAC0C86037',
  bear: '0x8D8F06B369102444AEF188c6072c19054ffc80b8',
  poolId: '0x671cc46d13aaa177e445bd88f06d366bae9facb215dcb8edc2826c7e75d7ddbd',
  poolManager: '0x14Caa0A37Ad5ccCcadB8b2708de7b776EB5ECB95',
  swapRouter: '0x1012a5AD809399a7905F2A46F5EC4b28D3138683',
  modifyLiquidityRouter: '0x16C78F9BE6A3D5C7F0fEfaea1216d09af335E790'
} as const;

export const arenaConfig = {
  hookAddress: (import.meta.env.VITE_ARENA_HOOK || defaultDeployment.arenaHook) as `0x${string}`,
  poolId: (import.meta.env.VITE_POOL_ID || defaultDeployment.poolId) as `0x${string}`,
  poolManager: (import.meta.env.VITE_POOL_MANAGER || defaultDeployment.poolManager) as `0x${string}`,
  explorerUrl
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
  bull: (import.meta.env.VITE_BULL_TOKEN || defaultDeployment.bull) as `0x${string}`,
  bear: (import.meta.env.VITE_BEAR_TOKEN || defaultDeployment.bear) as `0x${string}`,
  universalRouter: (import.meta.env.VITE_UNIVERSAL_ROUTER || defaultDeployment.swapRouter) as `0x${string}`,
  positionManager: (import.meta.env.VITE_POSITION_MANAGER ||
    defaultDeployment.modifyLiquidityRouter) as `0x${string}`
};
