// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {ILeanSphincs} from "../lib/lean-sphincs/evm/src/ILeanSphincs.sol";
import {LeanSphincs} from "../lib/lean-sphincs/evm/src/LeanSphincs.sol";

/// @notice A call needs both the owner as msg.sender and a leanSPHINCS signature by the PQ key over the
///         EIP-712 digest of Execute(to, value, data, nonce), domain {name: "BridgeKeyPQAccountPOC", version: "0.1", chainId, this}.
///         The signed leanSPHINCS message is that 32-byte digest followed by 8 zero bytes.
contract BridgeKeyPQAccount {
    bytes32 constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 constant EXECUTE_TYPEHASH = keccak256("Execute(address to,uint256 value,bytes data,uint256 nonce)");

    ILeanSphincs public immutable verifier;
    address public immutable owner;
    bytes20 public immutable pkP; // public key bytes 0..19
    bytes20 public immutable pkRoot; // public key bytes 20..39
    uint256 public nonce;

    error NotOwner();
    error BadPQSignature();

    constructor(address _owner, bytes20 _pkP, bytes20 _pkRoot, address verifierAddr) {
        owner = _owner;
        pkP = _pkP;
        pkRoot = _pkRoot;

        verifier = LeanSphincs.requireValidVerifier(verifierAddr);
    }

    receive() external payable {}

    function execute(address to, uint256 value, bytes calldata data, bytes calldata pqSig)
        external
        returns (bytes memory)
    {
        if (msg.sender != owner) revert NotOwner();

        bytes32 domain =
            keccak256(abi.encode(DOMAIN_TYPEHASH, keccak256("BridgeKeyPQAccountPOC"), keccak256("0.1"), block.chainid, address(this)));
        bytes32 m = keccak256(
            abi.encodePacked(
                "\x19\x01", domain, keccak256(abi.encode(EXECUTE_TYPEHASH, to, value, keccak256(data), nonce++))
            )
        );
        // pk = P || root (40 bytes). message = m || 8 zero bytes (40 bytes).
        // A wrong-length pqSig makes the verifier revert; a well-formed but invalid one returns false.
        if (!verifier.verify(abi.encodePacked(pkP, pkRoot), abi.encodePacked(m, bytes8(0)), pqSig)) revert BadPQSignature();

        (bool ok, bytes memory ret) = to.call{value: value}(data);
        if (!ok) {
            assembly {
                revert(add(ret, 0x20), mload(ret))
            }
        }
        return ret;
    }
}
