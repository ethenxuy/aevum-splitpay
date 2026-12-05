// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {AevumSplitPay} from "../src/AevumSplitPay.sol";
// Minimal Script base (avoids forge-std dependency for offline builds)
abstract contract ScriptBase { function run() external virtual returns (address); }
contract Deploy is ScriptBase {
    address public constant TUSD8_AEVUM = 0x456569838f1d43009A91ebA4263147Afd7233483;
    function run() external override returns (address) {
        // With forge script + --broadcast + private key env, deployment is done via:
        //   forge create src/AevumSplitPay.sol:AevumSplitPay --rpc-url aevum_testnet --legacy --private-key $DEPLOYER_PRIVATE_KEY --constructor-args 0x456569838f1d43009A91ebA4263147Afd7233483
        // This script documents the canonical constructor arg; see docs/DEPLOY.md for the exact, tested commands.
        AevumSplitPay deployed = new AevumSplitPay(TUSD8_AEVUM);
        return address(deployed);
    }
}
