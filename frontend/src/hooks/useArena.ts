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
