#!/usr/bin/env node
// Compiles src/BridgeKeyPQAccount.sol with forge and writes plain hex (no 0x, no trailing newline):
//   bytecode/BridgeKeyPQAccount.hex           runtime bytecode, immutables left as zeros
//   bytecode/BridgeKeyPQAccount_initcode.hex  creation bytecode, without constructor arguments
// Usage: node script/build-bytecode.js
"use strict";

const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");

const CONTRACT = "BridgeKeyPQAccount";
const ROOT = path.resolve(__dirname, "..");
const ARTIFACT = path.join(ROOT, "out", `${CONTRACT}.sol`, `${CONTRACT}.json`);
const OUT_DIR = path.join(ROOT, "bytecode");

function writeHex(fileName, object) {
  const hex = object.replace(/^0x/, "");
  // Also rejects unlinked library placeholders (__$...$__).
  if (!/^([0-9a-f]{2})+$/i.test(hex)) throw new Error(`${fileName}: empty or invalid bytecode`);
  fs.writeFileSync(path.join(OUT_DIR, fileName), hex);
  console.log(`bytecode/${fileName}  ${hex.length / 2} bytes`);
}

execFileSync("forge", ["build", `src/${CONTRACT}.sol`], { cwd: ROOT, stdio: "inherit" });

const artifact = JSON.parse(fs.readFileSync(ARTIFACT, "utf8"));
fs.mkdirSync(OUT_DIR, { recursive: true });
writeHex(`${CONTRACT}.hex`, artifact.deployedBytecode.object);
writeHex(`${CONTRACT}_initcode.hex`, artifact.bytecode.object);
