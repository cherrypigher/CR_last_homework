import { EntryKind, LedgerEntry } from '../model/Ledger';
import { dateKey } from './LedgerRules';

export interface CategoryExpense {
  categoryId: number;
  amountFen: bigint;
  shareTenths: number;
}

export interface MonthlyStatistics {
  entryCount: number;
  incomeFen: bigint;
  expenseFen: bigint;
  netFen: bigint;
  categories: CategoryExpense[];
}

export function shiftMonth(month: string, offset: number): string {
  const year = Number(month.slice(0, 4));
  const monthIndex = Number(month.slice(5, 7)) - 1;
  return dateKey(new Date(year, monthIndex + offset, 1)).slice(0, 7);
}

export function summarizeMonth(entries: LedgerEntry[], month: string): MonthlyStatistics {
  let entryCount = 0;
  let incomeFen = BigInt(0);
  let expenseFen = BigInt(0);
  const expenseByCategory = new Map<number, bigint>();
  for (const entry of entries) {
    if (!entry.occurredOn.startsWith(month + '-')) {
      continue;
    }
    entryCount += 1;
    const amount = BigInt(entry.amountFen);
    if (entry.kind === EntryKind.Income) {
      incomeFen += amount;
    } else {
      expenseFen += amount;
      const previous = expenseByCategory.get(entry.categoryId) ?? BigInt(0);
      expenseByCategory.set(entry.categoryId, previous + amount);
    }
  }

  const categories: CategoryExpense[] = [];
  expenseByCategory.forEach((amountFen: bigint, categoryId: number) => {
    // Round the percentage to tenths while the amount and divisor are still exact integers.
    const shareTenths = Number((amountFen * BigInt(1000) + expenseFen / BigInt(2)) / expenseFen);
    categories.push({ categoryId, amountFen, shareTenths });
  });
  categories.sort((first: CategoryExpense, second: CategoryExpense) => {
    if (first.amountFen === second.amountFen) {
      return first.categoryId - second.categoryId;
    }
    return first.amountFen > second.amountFen ? -1 : 1;
  });
  return { entryCount, incomeFen, expenseFen, netFen: incomeFen - expenseFen, categories };
}
