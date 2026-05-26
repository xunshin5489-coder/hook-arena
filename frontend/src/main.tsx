import React from 'react';
import ReactDOM from 'react-dom/client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { WagmiProvider, createConfig, http } from 'wagmi';
import App from './App';
import { xLayer } from './arenaConfig';
import './styles.css';

const queryClient = new QueryClient();

const wagmiConfig = createConfig({
  chains: [xLayer],
  transports: {
    [xLayer.id]: http(import.meta.env.VITE_XLAYER_RPC_URL || xLayer.rpcUrls.default.http[0])
  }
});

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <WagmiProvider config={wagmiConfig}>
      <QueryClientProvider client={queryClient}>
        <App />
      </QueryClientProvider>
    </WagmiProvider>
  </React.StrictMode>
);
