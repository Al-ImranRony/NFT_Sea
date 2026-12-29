import { readFileSync } from "node:fs";
import { join } from "node:path";
import solc from "solc";

const here = import.meta.dir;
const read = (path) => readFileSync(join(here, path), "utf8");

/** Compiles NFTSea.sol and returns its ABI and bytecode. */
export function compile() {
  const input = {
    language: "Solidity",
    sources: { "NFTSea.sol": { content: read("NFTSea.sol") } },
    settings: {
      evmVersion: "paris",
      optimizer: { enabled: true, runs: 200 },
      outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } },
    },
  };
  const imports = { import: (path) => ({ contents: read(join("node_modules", path)) }) };
  const output = JSON.parse(solc.compile(JSON.stringify(input), imports));
  const problems = output.errors ?? [];
  if (problems.length) throw new Error(problems.map((p) => p.formattedMessage).join("\n"));
  const { abi, evm } = output.contracts["NFTSea.sol"].NFTSea;
  return { abi, bytecode: "0x" + evm.bytecode.object };
}
