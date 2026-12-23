// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Script, console} from "forge-std/Script.sol";
import {LeanSphincs} from "../lib/lean-sphincs/evm/src/LeanSphincs.sol";
import {BridgeKeyPQAccount} from "../src/BridgeKeyPQAccount.sol";

/// @notice Deploys BridgeKeyPQAccount from bytecode/BridgeKeyPQAccount_initcode.hex through the canonical
///         CREATE2 factory. The same owner, key and verifier give the same address on every chain.
/// @dev Environment variables:
///      OWNER          address allowed to call execute
///      PQ_PUBLIC_KEY  40-byte leanSPHINCS public key, P || root, 0x-prefixed
///      VERIFIER       optional, defaults to the address used by DeployLeanSphincs
contract DeployBridgeKeyPQAccount is Script {
    string constant INITCODE_PATH = "bytecode/BridgeKeyPQAccount_initcode.hex";
    address constant DEFAULT_VERIFIER = 0x65af858d458f0ddD3191473930570205fA8c065F;
    bytes32 constant SALT = bytes32(0);

    function run() external returns (address payable account) {
        address owner = vm.envAddress("OWNER");
        bytes memory pk = vm.envBytes("PQ_PUBLIC_KEY");
        address verifier = vm.envOr("VERIFIER", DEFAULT_VERIFIER);

        require(owner != address(0), "OWNER is the zero address");
        require(pk.length == LeanSphincs.PUBLIC_KEY_BYTES, "PQ_PUBLIC_KEY must be 40 bytes");
        require(verifier.code.length != 0, "Verifier not deployed");
        LeanSphincs.requireValidVerifier(verifier);

        bytes32 secondHalf;
        assembly {
            secondHalf := mload(add(pk, 52)) // skip the length word and the first 20 bytes
        }
        bytes20 pkP = bytes20(pk);
        bytes20 pkRoot = bytes20(secondHalf);

        bytes memory initcode =
            bytes.concat(vm.parseBytes(vm.readFile(INITCODE_PATH)), abi.encode(owner, pkP, pkRoot, verifier));
        account = payable(vm.computeCreate2Address(SALT, keccak256(initcode), CREATE2_FACTORY));

        if (account.code.length == 0) {
            require(CREATE2_FACTORY.code.length != 0, "CREATE2 factory not deployed on this chain");

            vm.broadcast();
            (bool ok,) = CREATE2_FACTORY.call(bytes.concat(SALT, initcode));
            require(ok, "CREATE2 deployment failed");
        } else {
            console.log("Already deployed");
        }

        // Runs in simulation, so a bad bytecode file reverts before anything is broadcast.
        BridgeKeyPQAccount a = BridgeKeyPQAccount(account);
        require(a.owner() == owner, "owner mismatch");
        require(a.pkP() == pkP && a.pkRoot() == pkRoot, "public key mismatch");
        require(address(a.verifier()) == verifier, "verifier mismatch");

        console.log("BridgeKeyPQAccount:", account);
        console.log("Owner:", owner);
        console.log("Verifier:", verifier);
    }
}
