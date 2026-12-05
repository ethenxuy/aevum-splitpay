# DoraHacks Submission Package — Aevum Builder Challenge #1
Submit at: https://dorahacks.io/hackathon/qday/detail  (also linked as dorahacks.io/hackathon/qday)
**Deadline: 11 Dec 2026, 16:00 CST (08:00 UTC) — firm. Submit early; portal slows near deadline.**

## ⛔ Parked user steps (exact, in order — nothing else is blocked)
1. **DoraHacks account + register (user, in his own browser — agent cannot log in for him):**
   Open https://dorahacks.io/hackathon/qday/detail -> sign in / sign up -> Join / Register as solo builder (team size 1).
2. **Faucet + deploy (user wallet action, ~5 min, free testnet only):** follow docs/DEPLOY.md —
   fresh test wallet -> claim tQDAY/tUSD8 at https://faucet.qday.info -> run the `forge create` command ->
   run one 70/30 invoice flow -> paste back: deployed address + 3 tx hashes.
   Then fill the two PENDING fields below and submit.
3. **Submit:** paste the fields below into the DoraHacks project form, add the GitHub link, click Submit before Dec 11 16:00 CST.

## Form fields (copy-paste ready)
- **Project name:** AevumSplitPay
- **Track:** Invoice Payments (secondary: Confirmation of Payee)
- **Tagline / short description:** Escrow invoices in tUSD8 on Aevum Testnet that split themselves: fund once, release once, every payee is paid exactly their share — with refunds if the deal falls through.
- **GitHub repo:** PENDING — repo-ready dir: ~/workspace/earning-sweep-dec5/aevum/ ; create with commands at bottom of this file (gh is NOT logged in on this machine: `gh auth status` = not logged in). Target: https://github.com/ethenxuy/aevum-splitpay (name is a target, NOT yet created — do not claim it exists until pushed)
- **Live demo:** Docker: `docker build -t aevum-splitpay . && docker run -p 8000:8000 aevum-splitpay` -> http://localhost:8000 (single-file UI, adds Aevum chain 44005 to MetaMask). Plus dependency-free CLI: `python3 cli/splitpay.py status` (verified live 2026-12-05: chainId 44005, block 4,946,410, tUSD8 decimals 6).
- **Contract on Aevum Testnet:** PENDING DEPLOYMENT (see parked step 2). Token used is the real tUSD8 `0x456569838f1d43009A91ebA4263147Afd7233483` (6 decimals, verified on-chain). Explorer verification is unavailable platform-wide per starter-kit docs; source in repo at the submitted commit is the verification.
- **Demo tx hashes:** PENDING DEPLOYMENT (3 hashes from parked step 2).

## Long description (paste into project description)
Freelancers and small teams invoice in stablecoins, then split payments by hand — one wallet receives, someone forwards shares, dust and mistakes follow, and there is no refund path.
AevumSplitPay is one complete flow on QDay Aevum Testnet (chain 44005) using the real tUSD8: a merchant creates an invoice with up to 5 payees and basis-point splits; payees publish on-chain display names so the payer can confirm who they are paying; the payer funds the invoice into escrow; the merchant releases and the escrow splits instantly and exactly (the last payee takes the rounding remainder — no dust is ever locked). If the deal falls through, the merchant can refund before release, and anyone can trigger the refund after expiry. An atomic payAndSplit covers deliver-now work.
Safety is the design: only the merchant releases, only the designated payer funds, checks-effects-interactions throughout, a reentrancy guard, and a full event audit trail. No admin key, no upgrades, no fee skim.
Tech: Solidity 0.8.24 compiled for Shanghai EVM (Aevum's EVM version), Foundry tests (11 tests: splits, dust rounding, refunds, access control, double-pay, cancellation), a dependency-free Python JSON-RPC CLI, and a single-file web demo / Docker image. MIT licensed, no external Solidity dependencies.
Roadmap: EIP-3009 gasless funding via relayer, permit-based one-tx funding, milestone partial releases, payroll scheduling.

## Demo outline (for judging / recording, 3 min)
1. CLI `status` — live chain 44005 + real tUSD8. 2. Create a 100 tUSD8 invoice, 70/30.
3. Show payee names on-chain. 4. Fund (escrow balance). 5. Release — both balances move, explorer txs.
6. Second invoice: fund, let it expire / refund. 7. `forge test` green on screen.

## Pitch script — Demo Day video call, Dec 15 14:00 CST (top-5 only, 3-5 min, LIVE — pre-recorded not accepted)
[0:00] "I'm Ethan, solo builder. Teams invoicing in stablecoins still split payments by hand — that's slow, error-prone, and has no refund path."
[0:40] Live demo per outline above, narrating escrow -> split -> refund.
[2:30] "Three design choices: exact-sum splits with remainder-to-last so no dust locks; escrow, not direct pay, so refunds exist; and confirmation-of-payee names on-chain before anyone funds."
[3:30] "It's MIT, dependency-free, tested, and ready for Aevum mainnet patterns: next are gasless EIP-3009 funding and payroll splits. Questions welcome."
Prep: test wallet funded + a backup funded invoice ready BEFORE the call; screen-share terminal + explorer tabs open.

## Repo creation (parked — gh not authenticated here)
```bash
cd ~/workspace/earning-sweep-dec5/aevum
git init && git add -A && git commit -m "AevumSplitPay: escrow invoice splits in tUSD8 (Aevum Builder Challenge #1)"
gh auth login            # user completes GitHub login (account ethenxuy)
gh repo create ethenxuy/aevum-splitpay --public --source=. --push
```
