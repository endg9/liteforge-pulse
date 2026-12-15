import { readFileSync, writeFileSync } from 'node:fs';
import solc from 'solc';
import { ethers } from 'ethers';

const RPC = 'https://rpc.testnet.liteforge.zeeve.net/';
const source = readFileSync(new URL('../contracts/LiteForgePulse.sol', import.meta.url), 'utf8');
const input = {
  language: 'Solidity',
  sources: { 'LiteForgePulse.sol': { content: source } },
  settings: { optimizer: { enabled: true, runs: 200 }, outputSelection: { '*': { '*': ['abi', 'evm.bytecode.object'] } } },
};
const out = JSON.parse(solc.compile(JSON.stringify(input)));
const errors = (out.errors || []).filter(e => e.severity === 'error');
if (errors.length) { console.error(errors.map(e => e.formattedMessage).join('\n')); process.exit(1); }
const c = out.contracts['LiteForgePulse.sol'].LiteForgePulse;
console.log('compiled ok, bytecode bytes:', c.evm.bytecode.object.length / 2);

const key = JSON.parse(readFileSync('/home/hatch/workspace/user/wallets/eoa-2026-11-12.json', 'utf8'));
const provider = new ethers.JsonRpcProvider(RPC, 4441);
const wallet = new ethers.Wallet(key.privateKey, provider);
console.log('deployer:', wallet.address);
const balBefore = await provider.getBalance(wallet.address);
console.log('balance before:', ethers.formatEther(balBefore), 'zkLTC');

const factory = new ethers.ContractFactory(c.abi, c.evm.bytecode.object, wallet);
const contract = await factory.deploy();
const deployTx = contract.deploymentTransaction();
console.log('deploy tx:', deployTx.hash);
await contract.waitForDeployment();
const address = await contract.getAddress();
const receipt = await provider.getTransactionReceipt(deployTx.hash);
console.log('contract:', address, 'block:', receipt.blockNumber, 'gasUsed:', receipt.gasUsed.toString(), 'status:', receipt.status);

// Seed messages (second one carries a small tip so leaderboard/tip jar are alive)
const sleep = ms => new Promise(r => setTimeout(r, ms));
let tx = await contract.postMessage('flyn', 'LiteForge Pulse is live on LitVM testnet. Post your first message on-chain — every post, like and tip here is a real LiteForge transaction.');
console.log('seed1 tx:', tx.hash); await tx.wait(); await sleep(6000);
tx = await contract.postMessage('flyn', 'Litecoin goes EVM. Watching blocks land on LiteForge in real time — drop a tip and climb the leaderboard.', { value: ethers.parseEther('0.001') });
console.log('seed2 tx:', tx.hash); await tx.wait();

const stats = await contract.stats();
console.log('stats messages/tippers/totalTips/likes/balance:', stats.map(x => x.toString()).join(' / '));
const balAfter = await provider.getBalance(wallet.address);
console.log('balance after:', ethers.formatEther(balAfter), 'zkLTC');

writeFileSync(new URL('../deployment.json', import.meta.url), JSON.stringify({
  contract: address, deployTx: deployTx.hash, block: receipt.blockNumber,
  chainId: 4441, rpc: RPC, explorer: 'https://explorer.testnet.liteforge.zeeve.net/',
  abi: c.abi, balanceBefore: ethers.formatEther(balBefore), balanceAfter: ethers.formatEther(balAfter),
}, null, 2));
console.log('wrote deployment.json');
