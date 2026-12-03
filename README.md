# Agent Badge

A free commemorative NFT for Binance Agent ID holders — entry for the **Binance Wallet x BNB Chain Agent ID Hackathon** (submissions 18 Nov – 9 Dec 2026).

## What it is

If you hold a SPACE ID Agent ID, you can claim one Agent Badge. One per wallet, gas only — no payment, no allowlist, no signature, no off-chain step.

- **Agent ID is the access control.** `claim()` checks `balanceOf(msg.sender) > 0` on the SPACE ID Agent ID contract (`0x60b9262456de011f7d15a54cdd8c48baaa8b022f`, ERC-721, non-transferable).
- **Soulbound.** `transferFrom`, `safeTransferFrom` and `approve` all revert. A badge stays with the wallet that claimed it, like the Agent ID itself.
- **No owner at all.** No owner role, no pause, no upgradeability, no owner-only minting, no withdraw function. Once deployed the rules cannot change.
- **Metadata fully on-chain.** `tokenURI` returns a base64 data URI with JSON + an inline SVG image. No external URL, no IPFS, no server.
- **Supply capped at 10,000.** `tokenId = totalSupply + 1`, starting at 1.

## Live deployment

- **Contract (BNB Chain):** `0xa5a3a1ac864ce306dfa8ae9591d1501d126ce6fb`
- **Deploy tx:** `0x35b20dd9577e5abe44082a2f9f6521a0a87b4d1d5fa8b772ce5587c8f4b92235` (block 134,305,785, 18 Nov 2026)
- **Claim page:** https://muse.ai/s/agent-badge-ixi6rqxfxf5hxvm/8BWjW5TN7k2i_eA40XiWaNw7Pekg-HBMqPju4tTI9zs
- **Holders:** 66 as of 2 Dec 2026 (verified on-chain today; past the 30-holder Innovation Award threshold)
- **Demo video:** `agent-badge-demo.mp4` (in this repo's parent folder)

## Contract

`contracts/AgentBadge.sol` — single file, MIT, no imports, no owner. Hand-rolled minimal ERC-721 (no OpenZeppelin) to keep deployment cheap. Compiler: solc 0.8.28, optimizer on (runs = 1), EVM version Paris. Constructor argument: the Agent ID contract address `0x60b9262456de011f7d15a54cdd8c48baaa8b022f`.

Deployed via the deterministic deployment proxy (EIP-2470, `0x4e59b44847b379578588920ca78fbf26c0b4956c`) with salt `keccak256("AgentBadge-v1")`.

## Verify

Source verification on BscScan is in progress — the contract is submitted for verification with the exact compiler settings above. The deployed runtime bytecode matches the local build except the two 20-byte immutable slots holding the Agent ID address, as expected from solc immutable patching.

## License

MIT — see `LICENSE`.
