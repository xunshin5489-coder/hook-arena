import { Activity, ExternalLink, Gauge, RefreshCw, Shield, Swords, Waves } from 'lucide-react';
import { useBlockNumber, useReadContract } from 'wagmi';
import { addresses, arenaConfig, arenaHookAbi, xLayer } from './arenaConfig';
import { useArenaActions } from './hooks/useArena';

type ScoreTuple = readonly [bigint, bigint];

const leaderNames = ['TIE', 'BULL', 'BEAR'] as const;

function formatScore(value: bigint) {
  if (value === 0n) return '0';
  const whole = value / 10n ** 18n;
  if (whole > 0n) return whole.toLocaleString();
  return '<1';
}

function formatFee(value: unknown) {
  const fee = typeof value === 'bigint' ? Number(value) : typeof value === 'number' ? value : 0;
  return `${(fee / 10_000).toFixed(2)}%`;
}

function leaderLabel(value: unknown) {
  if (typeof value !== 'number') return 'TIE';
  return leaderNames[value] ?? 'TIE';
}

function factionShare(score: bigint, total: bigint) {
  if (total === 0n) return '50%';
  const percent = Number((score * 10000n) / total) / 100;
  return `${Math.min(100, Math.max(0, percent)).toFixed(1)}%`;
}

function compactAddress(value: string) {
  return `${value.slice(0, 6)}...${value.slice(-4)}`;
}

function explorerAddressUrl(value: string) {
  return `${arenaConfig.explorerUrl}/address/${value}`;
}

export default function App() {
  const actions = useArenaActions();
  const blockNumber = useBlockNumber({ watch: true });

  const scores = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getScores',
    args: [arenaConfig.poolId],
    query: {
      refetchInterval: 5_000
    }
  });

  const leader = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getLeader',
    args: [arenaConfig.poolId],
    query: {
      refetchInterval: 5_000
    }
  });

  const bullFee = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getCurrentFeeForDirection',
    args: [arenaConfig.poolId, true],
    query: {
      refetchInterval: 5_000
    }
  });

  const bearFee = useReadContract({
    address: arenaConfig.hookAddress,
    abi: arenaHookAbi,
    functionName: 'getCurrentFeeForDirection',
    args: [arenaConfig.poolId, false],
    query: {
      refetchInterval: 5_000
    }
  });

  const [bullScore, bearScore] = (scores.data as ScoreTuple | undefined) ?? [0n, 0n];
  const totalScore = bullScore + bearScore;
  const activeLeader = leaderLabel(leader.data);
  const dataStatus = scores.isPending ? 'SYNCING' : scores.isError ? 'OFFLINE' : 'LIVE';
  const isRefetching = scores.isRefetching || leader.isRefetching || bullFee.isRefetching || bearFee.isRefetching;

  function refreshArena() {
    void scores.refetch();
    void leader.refetch();
    void bullFee.refetch();
    void bearFee.refetch();
    void blockNumber.refetch();
  }

  return (
    <main className="arena-shell">
      <section className="top-strip" aria-label="Arena status">
        <div className="brand-mark">
          <Swords size={20} />
          <span>Hook Arena</span>
        </div>
        <div className="status-line">
          <span>{dataStatus}</span>
          <span>{xLayer.name}</span>
          <span>Block {blockNumber.data?.toString() ?? '...'}</span>
          <span>v4 Dynamic Fee</span>
          <button type="button" className="icon-button" onClick={refreshArena} aria-label="Refresh arena state">
            <RefreshCw size={14} className={isRefetching ? 'spin' : undefined} />
          </button>
        </div>
      </section>

      <section className="command-deck">
        <div className="arena-title">
          <p>BULL / BEAR</p>
          <h1>Faction Pool Control</h1>
        </div>

        <div className="leader-panel">
          <span>Current Leader</span>
          <strong>{activeLeader}</strong>
          <small>Fee edge follows the winning side</small>
        </div>
      </section>

      <section className="deployment-strip" aria-label="Deployment addresses">
        <a href={explorerAddressUrl(arenaConfig.hookAddress)} target="_blank" rel="noreferrer">
          <span>Hook</span>
          <strong>{compactAddress(arenaConfig.hookAddress)}</strong>
          <ExternalLink size={14} />
        </a>
        <a href={explorerAddressUrl(arenaConfig.poolManager)} target="_blank" rel="noreferrer">
          <span>PoolManager</span>
          <strong>{compactAddress(arenaConfig.poolManager)}</strong>
          <ExternalLink size={14} />
        </a>
        <a href={explorerAddressUrl(addresses.bull)} target="_blank" rel="noreferrer">
          <span>BULL</span>
          <strong>{compactAddress(addresses.bull)}</strong>
          <ExternalLink size={14} />
        </a>
        <a href={explorerAddressUrl(addresses.bear)} target="_blank" rel="noreferrer">
          <span>BEAR</span>
          <strong>{compactAddress(addresses.bear)}</strong>
          <ExternalLink size={14} />
        </a>
      </section>

      <section className="scoreboard" aria-label="Faction scoreboard">
        <article className="faction faction-bull">
          <div className="faction-heading">
            <Shield size={26} />
            <div>
              <h2>BULL</h2>
              <span>Momentum side</span>
            </div>
          </div>
          <strong>{formatScore(bullScore)}</strong>
          <div className="meter" aria-label="Bull share">
            <span style={{ width: factionShare(bullScore, totalScore) }} />
          </div>
          <dl>
            <div>
              <dt>Share</dt>
              <dd>{factionShare(bullScore, totalScore)}</dd>
            </div>
            <div>
              <dt>Buy Fee</dt>
              <dd>{formatFee(bullFee.data)}</dd>
            </div>
          </dl>
        </article>

        <div className="versus-panel">
          <Waves size={24} />
          <span>VS</span>
        </div>

        <article className="faction faction-bear">
          <div className="faction-heading">
            <Shield size={26} />
            <div>
              <h2>BEAR</h2>
              <span>Counter side</span>
            </div>
          </div>
          <strong>{formatScore(bearScore)}</strong>
          <div className="meter" aria-label="Bear share">
            <span style={{ width: factionShare(bearScore, totalScore) }} />
          </div>
          <dl>
            <div>
              <dt>Share</dt>
              <dd>{factionShare(bearScore, totalScore)}</dd>
            </div>
            <div>
              <dt>Buy Fee</dt>
              <dd>{formatFee(bearFee.data)}</dd>
            </div>
          </dl>
        </article>
      </section>

      <section className="action-row" aria-label="Arena actions">
        <button type="button" onClick={() => void actions.approveBear()} disabled={actions.isPending}>
          <Activity size={18} />
          Prepare Buy BULL
        </button>
        <button type="button" onClick={() => void actions.approveBull()} disabled={actions.isPending}>
          <Activity size={18} />
          Prepare Buy BEAR
        </button>
        <button type="button" onClick={() => void actions.approveBull()} disabled={actions.isPending}>
          <Gauge size={18} />
          Prepare Liquidity
        </button>
      </section>
    </main>
  );
}
