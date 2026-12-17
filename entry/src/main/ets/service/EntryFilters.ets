import { Category, EntryKind, LedgerEntry } from '../model/Ledger';

export class EntryFilters {
  month: string = '';
  kind?: EntryKind = undefined;
  categoryId: number = 0;
  keyword: string = '';
}

export function hasEntryFilters(filters: EntryFilters): boolean {
  return filters.month !== '' || filters.kind !== undefined || filters.categoryId !== 0 || filters.keyword !== '';
}

export function entryMonths(entries: LedgerEntry[], selectedMonth: string = ''): string[] {
  const months = new Set<string>();
  if (selectedMonth) {
    months.add(selectedMonth);
  }
  for (const entry of entries) {
    months.add(entry.occurredOn.slice(0, 7));
  }
  return Array.from(months).sort().reverse();
}

export function filterEntries(entries: LedgerEntry[], categories: Category[], filters: EntryFilters): LedgerEntry[] {
  const keyword = filters.keyword.trim().toLowerCase();
  const categoryNames = new Map<number, string>();
  if (keyword) {
    for (const category of categories) {
      categoryNames.set(category.id, category.name.toLowerCase());
    }
  }

  return entries.filter((entry: LedgerEntry) => {
    if (filters.month && entry.occurredOn.slice(0, 7) !== filters.month) {
      return false;
    }
    if (filters.kind !== undefined && entry.kind !== filters.kind) {
      return false;
    }
    if (filters.categoryId !== 0 && entry.categoryId !== filters.categoryId) {
      return false;
    }
    return !keyword || entry.remark.toLowerCase().includes(keyword) ||
      (categoryNames.get(entry.categoryId) ?? '').includes(keyword);
  });
}
