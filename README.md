# AevumSplitPay — escrow invoices with automatic splits in tUSD8

**Aevum Builder Challenge #1 (QDay / DoraHacks)** · Track: Invoice Payments (+ Confirmation of Payee)
Deadline: 11 Dec 2026, 16:00 HKT (08:00 UTC) · Demo Day (top 5): 15 Dec 2026

## The problem
Freelancers and small teams invoice in stablecoins, then split the payment by hand:
the client pays one wallet, someone forwards shares, fees/dust get argued about, and
there is no refund path if the work falls through. Every manual forward is a chance
to send to the wrong address.

## The flow (one flow, end to end)
1. **Merchant creates an invoice** — amount in tUSD8, up to 5 payees, splits in basis
   points (must sum to 10,000), an expiry, a memo, and optionally a designated payer.
2. **Confirmation of payee** — each payee can publish a display name on-chain
   (`setPayeeName`); the payer checks names + addresses before funding.
3. **Payer funds the invoice** — tUSD8 moves into escrow in the contract (not to the merchant).
4. **Merchant releases** — escrow splits instantly to all payees. The last payee
   receives the rounding remainder, so **no dust is ever locked**.
5. **Safety valves** — merchant can refund any funded invoice before release; anyone
   can trigger a refund after expiry; unpaid invoices can be cancelled.
Plus `payAndSplit(...)`: an atomic pay-and-split for trusted, deliver-now work.

## Network (verified live 2026-12-05 from this repo's CLI / direct RPC)
| Item | Value |
|---|---|
| Network | QDay Aevum Testnet |
| Chain ID | 44005 (`0xabe5`) — `eth_chainId` returned `0xabe5` |
| RPC | https://rpc-test.qday.info (HTTPS only, ~1 gwei, Shanghai EVM) |
| Explorer | https://explorer-test.qday.info |
| Gas token | tQDAY (18 decimals) — web faucet https://faucet.qday.info (5 tQDAY / 24h per address per official page) or Discord `/faucet` (1 tQDAY + 5 tUSD8 for verified members) |
| tUSD8 | `0x456569838f1d43009A91ebA4263147Afd7233483` — ERC-20, 6 decimals, EIP-2612 permit + EIP-3009 (verified on-chain: `decimals()=6`, `name()="tUSD8"`) |
| SplitPay deployment | **PENDING — see docs/DEPLOY.md** (needs a faucet-funded test wallet; exact commands are copy-paste ready) |

## Quickstart (local, no funds needed)
```bash
export PATH="$HOME/.foundry/bin:$PATH"
forge build          # Shanghai EVM — see foundry.toml
forge test -vv       # unit tests incl. 70/30 split, dust, refund, access control
python3 cli/splitpay.py status     # live Aevum chain check (stdlib only)
python3 cli/splitpay.py balance <address>
docker build -t aevum-splitpay . && docker run -p 8000:8000 aevum-splitpay  # demo UI on :8000
```
Local demo with a mock: the tests deploy `MockTUSD8` (6-decimal mirror of tUSD8).
On Aevum always use the real tUSD8 address above — the mock is local-only.

## Architecture
- `src/AevumSplitPay.sol` — the whole flow, no external dependencies, hand-rolled
  reentrancy guard, checks-effects-interactions, exact-sum splits.
- `src/MockTUSD8.sol` — local test token only.
- `cli/splitpay.py` — dependency-free JSON-RPC CLI (status / balance / ERC-681 link).
- `web/index.html` — single-file demo UI: adds Aevum to MetaMask (EIP-3085), connects.
- `script/Deploy.s.sol` + `docs/DEPLOY.md` — deployment to chain 44005.
- Aevum quirks handled: `evm_version = "shanghai"`, legacy-friendly tooling,
  1,000-block `eth_getLogs` limit noted for event readers, explorer contract
  verification currently unavailable per starter-kit docs (source is in this repo;
  judges can diff deployed bytecode against `forge build` output).

## Safety / trust (judging area 7)
Least-privilege: only the merchant releases or cancels; only the designated payer
can fund a restricted invoice; refunds are permissionless only *after* expiry.
Every state change emits an event — the contract is its own audit trail.
No admin key, no upgradeability, no fee skim: what is funded is what is split/refunded.

## Roadmap
EIP-3009 gasless funding via a relayer (buyer signs, pays no tQDAY), EIP-2612 permit
funding in one tx, milestone-based partial releases, recurring payroll splits.

## License / credits
MIT (see LICENSE). No third-party code copied; Solidity interfaces are original and
minimal. Network facts are from QDay's official builder-challenge page, starter-kit
docs, and official-links page (URLs in docs/SOURCES.md).
