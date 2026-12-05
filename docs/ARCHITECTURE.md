# Architecture
Payer --approve--> tUSD8 (real, 0x4565...3483)
Payer --payInvoice--> AevumSplitPay [ESCROW: status Funded]
Merchant --release--> splits --> Payee A (bps share) / Payee B (remainder)
Merchant --refund--> Payer | anyone --refund after expiry--> Payer
States: Open -> Funded -> Released | Refunded ; Open -> Cancelled. No other transitions exist.
Invariants (all tested): splits sum to 10000 at creation; escrow balance == sum of Funded
invoice amounts; release pays out exactly the funded amount; an invoice is funded at most once.
