// interact-testnet.ts
// Simple interaction script for the deployed shared wallet contract

const CONTRACT_ADDRESS = "ST3NCAP02VXT1TYFVTGV38V5EJS9G2AMGB9FWXR8B";
const CONTRACT_NAME = "shared-wallet";
const FULL_CONTRACT_ID = `${CONTRACT_ADDRESS}.${CONTRACT_NAME}`;

console.log("=== Shared Wallet Contract Interaction Guide ===");
console.log(`Contract ID: ${FULL_CONTRACT_ID}`);
console.log();

console.log("1. Check if you're an owner:");
console.log(`(contract-call? '${FULL_CONTRACT_ID} check-is-owner tx-sender)`);
console.log();

console.log("2. Get current wallet balance:");
console.log(`(contract-call? '${FULL_CONTRACT_ID} get-balance)`);
console.log();

console.log("3. Get pending transactions:");
console.log(`(contract-call? '${FULL_CONTRACT_ID} get-pending-transactions)`);
console.log();

console.log("4. Propose a transaction (1 STX to recipient):");
console.log(`(contract-call? '${FULL_CONTRACT_ID} send-transaction 'RECIPIENT_ADDRESS u1000000)`);
console.log();

console.log("5. Approve a transaction (replace TX_ID with actual ID):");
console.log(`(contract-call? '${FULL_CONTRACT_ID} approve-transaction u0)`);
console.log();

console.log("6. Execute an approved transaction:");
console.log(`(contract-call? '${FULL_CONTRACT_ID} execute-transaction u0)`);
console.log();

console.log("7. Cancel a pending transaction:");
console.log(`(contract-call? '${FULL_CONTRACT_ID} cancel-transaction u0)`);
console.log();

console.log("=== Current Wallet Owners ===");
console.log("Owner 1 (Deployer): ST3NCAP02VXT1TYFVTGV38V5EJS9G2AMGB9FWXR8B");
console.log("Owner 2: ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5");
console.log();

console.log("=== To interact with testnet ===");
console.log("1. Use Stacks CLI or Hiro Web Wallet");
console.log("2. Connect to Stacks Testnet");
console.log("3. Use the contract calls above");
console.log("4. Make sure you have testnet STX for fees");
