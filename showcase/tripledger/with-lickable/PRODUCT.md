---
schema_version: 1
app_name: "TripLedger"
min_ios_version: "26.0"
platforms: ["ios", "ipados"]
targets_ipad: true
targets_iphone_duo: false
offline_posture: "offline-first"
---

# TripLedger — Product Charter

## Purpose & Audience
TripLedger is a calm, offline-first shared trip expense ledger and settlement calculator for small groups traveling together. It eliminates spreadsheet friction by tracking shared expenses in one place, computing each traveler's fair share and net standing live, and minimizing the number of transfers required to settle up at the end of a trip.

## Data & Connectivity Posture
- **Offline posture:** Offline-first local store (`offline-first`). All trip expenses, splits, balances, and settlements compute instantaneously on-device with zero network dependency.
- **Sync visibility rule:** Quiet by default — never display persistent offline banners or connectivity status badges in navigation bars.

## Core User Flows
1. **Review Trip Overview & Expenses:** Inspect total spend, your personal share and net balance, filter expenses by category or payer, search by title or notes, and delete expenses with confirmation and full Undo restoration.
2. **Audit Balances & Settle Up:** Compare what each traveler paid versus their fair share with a proportional balance bar, inspect minimum simplified settlements, and record a settlement to update all balances live.
3. **Inspect Expense Details:** Open any expense to review its full receipt metadata, notes, and exact itemized per-person split, or delete it cleanly.
4. **Log a Shared Expense:** Present a modal form to record a new expense with either Equal Split or validated Custom Amounts, guarding unsaved edits against accidental dismissal.
