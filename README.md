# LiteForge Pulse Ł

**The Litecoin EVM, alive on-chain.** A live dashboard and on-chain community wall for the
[LitVM LiteForge testnet](https://testnet.litvm.com) (chain ID 4441, gas token zkLTC).

## Features

- **Live block stream** — new LiteForge blocks appear in real time with tx counts, miner and explorer links
- **Network stats** — latest block, rolling block time, gas price, wall messages, lifetime tips
- **Explorer search** — look up any address, transaction hash or block number
- **On-chain wall** — post messages stored forever in the Pulse contract; attach a zkLTC tip to stand out
- **Likes** — every like is an on-chain transaction
- **Tip jar + leaderboard** — tip zkLTC with or without a message; top tippers ranked by the contract itself

## Contract

`LiteForgePulse` — [`0x8e244eD2932569Fc44284c86D19462Ac5Bf8f8C1`](https://explorer.testnet.liteforge.zeeve.net/address/0x8e244eD2932569Fc44284c86D19462Ac5Bf8f8C1)
on LitVM LiteForge Testnet. Source: [`contracts/LiteForgePulse.sol`](contracts/LiteForgePulse.sol)

## Run locally

```bash
npx serve public        # or: python3 -m http.server -d public
npm install             # only needed for deploy/verify scripts
node scripts/verify.mjs # read live contract state
```

The frontend is a single static page (ethers.js bundled locally, fonts self-hosted) that reads
directly from the public LiteForge RPC and connects to any injected wallet on chain 4441.

Testnet only — zkLTC has no real value. Built by [@flynq9](https://x.com/flynq9).
