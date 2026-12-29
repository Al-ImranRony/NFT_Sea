import { afterAll, beforeAll, expect, test } from "bun:test";
import { startChain } from "./chain.js";

let chain, contract, owner, other;

beforeAll(async () => {
  chain = await startChain();
  contract = chain.contract;
  owner = await chain.provider.getSigner(0);
  other = await chain.provider.getSigner(1);
});
afterAll(() => chain.server.provider.disconnect());

const mint = async (signer, uri) => (await contract.connect(signer).mint(uri)).wait();

test("anyone can mint to themselves, and each wallet's tokens can be listed", async () => {
  await mint(owner, "data:,one");
  await mint(other, "data:,two");
  await mint(owner, "data:,three");

  expect(await contract.totalSupply()).toBe(3n);
  expect(await contract.balanceOf(owner.address)).toBe(2n);
  expect(await contract.tokenOfOwnerByIndex(owner.address, 1)).toBe(3n);
  expect(await contract.ownerOf(2)).toBe(other.address);
  expect(await contract.tokenURI(3)).toBe("data:,three");
});

test("a token needs a URI", async () => {
  expect(mint(owner, "")).rejects.toThrow();
});

test("only the owner can transfer a token, and listings follow it", async () => {
  expect(contract.connect(other).transferFrom(owner.address, other.address, 1)).rejects.toThrow();
  await (await contract.connect(owner).transferFrom(owner.address, other.address, 1)).wait();
  expect(await contract.ownerOf(1)).toBe(other.address);
  expect(await contract.balanceOf(owner.address)).toBe(1n);
});

test("it reports the ERC-721, metadata and enumerable interfaces", async () => {
  for (const id of ["0x80ac58cd", "0x5b5e139f", "0x780e9d63"]) {
    expect(await contract.supportsInterface(id)).toBe(true);
  }
});
