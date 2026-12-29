# NFT Sea

[![CI](https://github.com/Al-ImranRony/NFT_Sea/actions/workflows/ci.yml/badge.svg)](https://github.com/Al-ImranRony/NFT_Sea/actions/workflows/ci.yml)
![iOS 15+](https://img.shields.io/badge/iOS-15%2B-blue)
![Ethereum testnet](https://img.shields.io/badge/Ethereum-testnet%20only-7a36f7)

An Ethereum wallet for iPhone that mints and shows NFTs, with its own ERC-721 contract. Keys stay in the Keychain, every mint is signed on the device, and the app reads the chain directly, with no API key and no indexing service.

I started it in 2022 as a prototype. In December 2026 I came back to finish the core: it builds on current Xcode, keeps keys safely, and mints for real.

<p>
  <img src="docs/screenshots/connect.png" width="19%" alt="Choosing to create a wallet, import a recovery phrase or import a private key">
  <img src="docs/screenshots/create.png" width="19%" alt="Entering a name, description and image link for a new NFT">
  <img src="docs/screenshots/confirm.png" width="19%" alt="Confirming a mint, with the most it can cost">
  <img src="docs/screenshots/my-nfts.png" width="19%" alt="A grid of four minted NFTs">
  <img src="docs/screenshots/profile.png" width="19%" alt="Profile with the balance, wallet address and owned NFTs">
</p>

## What works

- **Wallet.** Create one with a 12-word BIP39 recovery phrase (BIP32 HD keys), or import a recovery phrase or private key.
- **Mint.** Name an NFT, see the most it can cost, approve with Face ID or the passcode, and wait for the network to confirm it. The name, description and image link are stored on chain.
- **Collect.** See your own NFTs and the newest mints from everyone.
- **Profile.** Balance, address, and a display name.

## What doesn't, yet

- **The contract isn't on Sepolia yet.** Until it is, the app creates and imports wallets there and shows the balance, but says that there is nothing to mint or show. Minting is tested on a local chain. [Deploying it](#deploy-to-sepolia) takes one command and some test ETH.
- **There is no marketplace.** Listing, buying and selling are planned. The Home tab is a design preview with sample items, and says so.
- **Test networks only.** This is a learning project and hasn't been audited. Don't import a wallet that holds real funds.

## How keys are handled

| Decision | Why |
|---|---|
| The recovery phrase is shown once and never stored | Nothing on the device can leak it later |
| The keystore is encrypted with a random 256-bit password; both are Keychain items for this device only, readable only while it is unlocked | They stay out of iCloud Keychain and don't move to another device through a backup |
| Every signature asks for Face ID, Touch ID or the passcode | An unlocked phone in someone else's hand isn't enough. A device with no passcode has only the confirmation alert |
| The chain ID is checked before signing | A wrong or hostile RPC endpoint can't get a mainnet transaction signed |
| The phrase screen hides itself while the screen is recorded or mirrored | iOS can't block screenshots, but it does report recording |
| Token metadata is treated as untrusted | Anyone can mint, so malformed metadata falls back to a plain title, and only `https` images load |

The keystore password is protected by the Keychain and the app's own check, not by a biometric access-control rule on the item. Moving it behind one is the next security step.

## How it fits together

```text
Screens (UIKit)
  ├─ WalletService      create, import, sign        → SecureStore (Keychain)
  └─ NFTSeaContract     list, quote, mint, confirm  → EthereumRPC → any Ethereum node
                                                      contracts/NFTSea.sol (ERC-721)
```

The contract is ERC-721 Enumerable. That costs a little more gas per mint, and in return a wallet's NFTs can be listed with plain contract calls.

**Built with** Swift, UIKit, Swift Concurrency, [web3swift](https://github.com/web3swift-team/web3swift), [Tabman](https://github.com/uias/Tabman), Firebase Firestore (display names, optional), Solidity and [OpenZeppelin](https://github.com/OpenZeppelin/openzeppelin-contracts).

## Run it

Open `NFTSea.xcodeproj` in Xcode 26 or later and run the `NFTSea` scheme. Swift packages download on the first build. The project file is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen); you only need that after adding files.

### Tests

| Tests | Cover | Run |
|---|---|---|
| 27 unit tests, Swift Testing | Known key vectors, bad input, storage, signing, RPC errors, wrong chain, untrusted metadata | `xcodebuild test -scheme NFTSea -only-testing:NFTSeaTests -destination 'platform=iOS Simulator,name=iPhone 17'` |
| 3 UI tests, XCUITest | Backup before use, a wrong phrase, and minting two NFTs on a local chain | `Scripts/e2e.sh` for the mint |
| 4 contract tests | Minting, listing, transfers, interfaces | `cd contracts && bun install && bun test` |

CI runs the unit and contract tests. The mint test needs [Bun](https://bun.sh) for the local chain.

### Deploy to Sepolia

Use a new wallet that holds only test ETH:

```bash
cd contracts && bun install
DEPLOYER_KEY=0x… bun run deploy
```

Then put the printed address in `ChainConfig.sepolia`, in [ChainConfig.swift](NFTSea/Modules/Chain/ChainConfig.swift).

## Next

1. Deploy to Sepolia.
2. Keystore password behind a biometric Keychain rule.
3. Listing, buying and selling, with their own contract.
4. WalletConnect.

The full plan is in [docs/plans](docs/plans/2026-12-30-phase-1.md).
