// Deploys to Sepolia. Needs a wallet that holds test ETH only:
//   DEPLOYER_KEY=0x... bun run deploy
import { ContractFactory, JsonRpcProvider, Wallet } from "ethers";
import { compile } from "./compile.js";

const SEPOLIA = 11155111n;
const key = process.env.DEPLOYER_KEY;
if (!key) throw new Error("Set DEPLOYER_KEY to the private key of a wallet that holds Sepolia test ETH.");

const provider = new JsonRpcProvider(process.env.RPC_URL ?? "https://ethereum-sepolia-rpc.publicnode.com");
const { chainId } = await provider.getNetwork();
if (chainId !== SEPOLIA) throw new Error(`Refusing to deploy: chain ${chainId} is not Sepolia.`);

const { abi, bytecode } = compile();
const contract = await new ContractFactory(abi, bytecode, new Wallet(key, provider)).deploy();
await contract.waitForDeployment();
console.log(`Deployed to ${await contract.getAddress()}`);
console.log("Put this address in ChainConfig.sepolia (NFTSea/Modules/Chain/ChainConfig.swift).");
