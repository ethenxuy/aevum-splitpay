#!/usr/bin/env python3
"""AevumSplitPay CLI — no dependencies beyond stdlib. Talks JSON-RPC to Aevum testnet (or a local node).
Read-only commands work with no key. Write commands print the exact unsigned calldata / cast command
instead of handling private keys in Python — sign with `cast` / your wallet (testnet keys only).

Usage:
  python3 cli/splitpay.py status
  python3 cli/splitpay.py balance <address>
  python3 cli/splitpay.py invoice <SPLITPAY_ADDRESS> <id>
  python3 cli/splitpay.py erc681 <merchant_address> <amount_tusd8>
"""
import json, os, sys, urllib.request
RPC = os.environ.get("AEVUM_RPC_URL", "https://rpc-test.qday.info")
TUSD8 = os.environ.get("TUSD8_ADDRESS", "0x456569838f1d43009A91ebA4263147Afd7233483")
def rpc(method, params):
    req = urllib.request.Request(RPC, data=json.dumps({"jsonrpc":"2.0","id":1,"method":method,"params":params}).encode(), headers={"content-type":"application/json","User-Agent":"aevum-splitpay-cli/1.0"})
    with urllib.request.urlopen(req, timeout=20) as r: return json.load(r)["result"]
def call(to, data): return rpc("eth_call", [{"to":to,"data":data},"latest"])
def pad_addr(a): return a.lower().replace("0x","").rjust(64,"0")
def pad_uint(n): return hex(n)[2:].rjust(64,"0")
def main():
    if len(sys.argv)<2: print(__doc__); return
    cmd=sys.argv[1]
    if cmd=="status":
        print("chainId:", int(rpc("eth_chainId",[]),16), "(expect 44005)")
        print("block:", int(rpc("eth_blockNumber",[]),16))
        print("tUSD8 decimals:", int(call(TUSD8,"0x313ce567"),16))
    elif cmd=="balance":
        raw=int(call(TUSD8,"0x70a08231"+pad_addr(sys.argv[2])),16)
        print(f"{raw/1e6:.6f} tUSD8  ({raw} base units)")
    elif cmd=="erc681":
        amt=int(float(sys.argv[3])*1_000_000)
        print(f"ethereum:{TUSD8}@44005/transfer?address={sys.argv[2]}&uint256={amt}")
    elif cmd=="invoice":
        print("Use `cast call <SPLITPAY> 'getInvoice(uint256)(address,address,uint256,uint64,uint8,address[],uint16[],string)' <id> --rpc-url aevum_testnet` — see README.")
    else: print(__doc__)
if __name__=="__main__": main()
