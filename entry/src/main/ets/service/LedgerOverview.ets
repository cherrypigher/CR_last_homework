import { EntryKind, LedgerEntry } from '../model/Ledger';

export interface LedgerOverview {
  balanceFen: bigint;
  incomeFen: bigint;
  expenseFen: bigint;
  netFen: bigint;
  recent: LedgerEntry[];
}

// Use the same date and ID order as the ledger snapshot shown in Transactions.
export function summarizeLedger(entries: LedgerEntry[], month: string): LedgerOverview {
  let balance = BigInt(0);
  let income = BigInt(0);
  let expense = BigInt(0);
  for (const entry of entries) {
    const amount = BigInt(entry.amountFen);
    const inMonth = entry.occurredOn.slice(0, 7) === month;
    if (entry.kind === EntryKind.Income) {
      balance += amount;
      if (inMonth) {
        income += amount;
      }
    } else {
      balance -= amount;
      if (inMonth) {
        expense += amount;
      }
    }
  }
  return { balanceFen: balance, incomeFen: income, expenseFen: expense, netFen: income - expense, recent: entries.slice(0, 5) };
}
