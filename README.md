## Usage

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Format

```shell
$ forge fmt
```

### Gas Snapshots

```shell
$ forge snapshot
```

### Anvil

```shell
$ anvil
```

### Generate bytecode

Requires Node.js. Compiles `src/BridgeKeyPQAccount.sol` and writes plain hex files to `bytecode/`:

```shell
$ node script/build-bytecode.js
```

| File | Contents |
| --- | --- |
| `bytecode/BridgeKeyPQAccount.hex` | Runtime bytecode, with immutables left as zeros |
| `bytecode/BridgeKeyPQAccount_initcode.hex` | Creation bytecode, without constructor arguments |

Run it again after every contract change. The account deploy script uses the initcode file as is and does not detect that it is out of date.

### Deploy

Both scripts deploy through the CREATE2 factory `0x4e59b44847b379578588920cA78FbF26c0B4956C` with a zero salt, so the address does not depend on the deploying wallet or, on standard EVM chains, on the chain. The factory must exist on the target chain, and the chain must support `PUSH0` (Shanghai or later).

Import a deployer key once:

```shell
$ cast wallet import deployer --interactive
```

Omit `--broadcast` from the commands below for a dry run. If the contract is already deployed, the scripts send no transaction and print its address.

#### 1. leanSPHINCS verifier

```shell
$ forge script script/DeployLeanSphincs.s.sol --rpc-url <your_rpc_url> --account deployer --broadcast
```

Expected address: `0x65af858d458f0ddD3191473930570205fA8c065F`

#### 2. BridgeKeyPQAccount

```shell
$ OWNER=<owner_address> PQ_PUBLIC_KEY=<public_key> \
    forge script script/DeployBridgeKeyPQAccount.s.sol --rpc-url <your_rpc_url> --account deployer --broadcast
```

| Variable | Description |
| --- | --- |
| `OWNER` | Address allowed to call `execute` |
| `PQ_PUBLIC_KEY` | 40-byte leanSPHINCS public key (`P \|\| root`), `0x`-prefixed hex |
| `VERIFIER` | Optional. Verifier address, defaults to the one above |

The account address depends on the owner, public key, verifier and bytecode.

> **Warning:** The owner and public key cannot be changed after deployment. If either is wrong, funds sent to the account are stuck.

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
