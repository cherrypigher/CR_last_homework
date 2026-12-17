import { EntryKind, LedgerEntry } from '../model/Ledger';
import { summarizeMonth } from './MonthlyStatistics';

export interface LedgerOverview {
  balanceFen: bigint;
  incomeFen: bigint;
  expenseFen: bigint;
  netFen: bigint;
  recent: LedgerEntry[];
}

// Use the same date and ID order as the ledger snapshot shown in Transactions.
export function summarizeLedger(entries: LedgerEntry[], month: string): LedgerOverview {
  let balanceFen = BigInt(0);
  for (const entry of entries) {
    const amount = BigInt(entry.amountFen);
    balanceFen += entry.kind === EntryKind.Income ? amount : -amount;
  }
  const monthly = summarizeMonth(entries, month);
  return {
    balanceFen,
    incomeFen: monthly.incomeFen,
    expenseFen: monthly.expenseFen,
    netFen: monthly.netFen,
    recent: entries.slice(0, 5)
  };
}
