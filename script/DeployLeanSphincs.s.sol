// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Script, console} from "forge-std/Script.sol";
import {LeanSphincs} from "../lib/lean-sphincs/evm/src/LeanSphincs.sol";

/// @notice Deploys the prebuilt leanSPHINCS verifier through the canonical CREATE2 factory, so its
///         address is the same on every chain. If it is already deployed, no transaction is sent.
contract DeployLeanSphincs is Script {
    string constant INITCODE_PATH = "lib/lean-sphincs/evm/bytecode/leansphincs_initcode.hex";
    bytes32 constant SALT = bytes32(0);

    function run() external returns (address verifier) {
        bytes memory initcode = vm.parseBytes(vm.readFile(INITCODE_PATH));
        verifier = vm.computeCreate2Address(SALT, keccak256(initcode), CREATE2_FACTORY);

        if (verifier.code.length == 0) {
            require(CREATE2_FACTORY.code.length != 0, "CREATE2 factory not deployed on this chain");

            vm.broadcast();
            (bool ok,) = CREATE2_FACTORY.call(bytes.concat(SALT, initcode));
            require(ok, "CREATE2 deployment failed");
        } else {
            console.log("Already deployed");
        }

        // Runs in simulation, so a wrong bytecode file reverts before anything is broadcast.
        LeanSphincs.requireValidVerifier(verifier);
        console.log("LeanSphincs verifier:", verifier);
    }
}
