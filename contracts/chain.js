// Starts a throwaway chain with the contract deployed, and prints what the app needs to use it.
import { BrowserProvider, ContractFactory } from "ethers";
import ganache from "ganache";
import { compile } from "./compile.js";

export const CHAIN_ID = 31337;

export async function startChain(port) {
  const options = { chain: { chainId: CHAIN_ID }, wallet: { totalAccounts: 2, seed: "nft-sea" }, logging: { quiet: true } };
  const server = ganache.server(options);
  if (port) await server.listen(port, "127.0.0.1");
  const provider = new BrowserProvider(server.provider);
  const signer = await provider.getSigner(0);
  const { abi, bytecode } = compile();
  const contract = await new ContractFactory(abi, bytecode, signer).deploy();
  await contract.waitForDeployment();
  const [address, account] = Object.entries(server.provider.getInitialAccounts())[0];
  return { server, provider, contract, account: { address, privateKey: account.secretKey } };
}

if (import.meta.main) {
  const port = Number(process.env.PORT ?? 8545);
  const { contract, account } = await startChain(port);
  console.log(`NFTSEA_RPC_URL=http://127.0.0.1:${port}`);
  console.log(`NFTSEA_CHAIN_ID=${CHAIN_ID}`);
  console.log(`NFTSEA_CONTRACT=${await contract.getAddress()}`);
  console.log(`NFTSEA_TEST_KEY=${account.privateKey}`);
}
