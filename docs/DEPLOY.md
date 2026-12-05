# Deploy to Aevum Testnet (chain 44005) — exact steps, ~5 minutes, user action required for faucet + wallet

## Why this is parked
Deployment needs a fresh TEST wallet funded from the faucet. The faucet is a web/Discord
flow tied to the user's own accounts/browser — an agent cannot claim it unattended, and
no private key should ever be pasted into chat or committed.

## Steps (testnet only, free)
1. Create a fresh test wallet in MetaMask (never reuse a funded/mainnet wallet).
2. Add Aevum: open web/index.html -> Connect (adds chain 44005), or add manually:
   RPC https://rpc-test.qday.info, explorer https://explorer-test.qday.info, symbol tQDAY.
3. Claim gas + tokens: https://faucet.qday.info with the test address (official page: 5 tQDAY/24h),
   and/or QDay Discord #faucet `/faucet <address>` after ✅ verify (1 tQDAY + 5 tUSD8).
4. Deploy (from this repo):
   export DEPLOYER_PRIVATE_KEY=<test-wallet key, local terminal only>
   forge create src/AevumSplitPay.sol:AevumSplitPay --rpc-url aevum_testnet --legacy \
     --private-key $DEPLOYER_PRIVATE_KEY \
     --constructor-args 0x456569838f1d43009A91ebA4263147Afd7233483
5. Record the deployed address in README's table + SUBMISSION.md, link the explorer page.
   (Explorer source verification is not working yet per starter-kit docs — judges verify
   source by building this repo at the submitted commit.)
6. Run one real flow for evidence txs: create invoice (1 tUSD8, 70/30 to two test addresses)
   -> approve -> payInvoice -> release; save the 3 tx hashes for the submission.
