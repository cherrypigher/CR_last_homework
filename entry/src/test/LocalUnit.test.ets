import { describe, it, expect } from '@ohos/hypium';
import { dateFromKey, dateKey, formatFen, parseFen } from '../main/ets/service/LedgerRules';
import { Category, EntryKind, LedgerEntry } from '../main/ets/model/Ledger';
import { EntryFilters, entryMonths, filterEntries } from '../main/ets/service/EntryFilters';

import { editableAmount, hasDraftChanges } from '../main/ets/service/EntryFormRules';
import { summarizeLedger } from '../main/ets/service/LedgerOverview';
import { shiftMonth, summarizeMonth } from '../main/ets/service/MonthlyStatistics';
import { budgetUsage, BudgetStatus } from '../main/ets/service/MonthlyBudgetRules';

function makeEntry(id: number, kind: EntryKind, categoryId: number, date: string, remark: string): LedgerEntry {
  return { id, kind, amountFen: 1200, accountId: 1, categoryId, occurredOn: date, remark };
}

const categories: Category[] = [
  { id: 1, name: '餐饮', kind: EntryKind.Expense },
  { id: 2, name: '交通', kind: EntryKind.Expense },
  { id: 9, name: '工资', kind: EntryKind.Income },
  { id: 8, name: '其他', kind: EntryKind.Expense },
  { id: 11, name: '其他', kind: EntryKind.Income }
];

const entries: LedgerEntry[] = [
  makeEntry(6, EntryKind.Expense, 1, '2026-12-17', 'Lunch at school'),
  makeEntry(5, EntryKind.Expense, 2, '2026-12-17', 'Lunch trip'),
  makeEntry(4, EntryKind.Income, 9, '2026-12-16', 'Lunch subsidy'),
  makeEntry(3, EntryKind.Expense, 1, '2026-11-26', 'Lunch again'),
  makeEntry(2, EntryKind.Income, 11, '2026-11-26', ''),
  makeEntry(1, EntryKind.Expense, 8, '2026-11-26', '')
];

function matchingIds(filters: EntryFilters): string {
  return filterEntries(entries, categories, filters).map((entry: LedgerEntry) => entry.id).join(',');
}

export default function localUnitTest() {
  describe('LedgerAmount', () => {
    it('stores decimal yuan as exact integer fen', 0, () => {
      expect(parseFen('12.3')).assertEqual(1230);
      expect(parseFen(' 8.09 ')).assertEqual(809);
      expect(parseFen('0.01')).assertEqual(1);
      expect(parseFen('90071992547409.91')).assertEqual(Number.MAX_SAFE_INTEGER);
    });

    it('rejects amounts which cannot be stored as positive exact fen', 0, () => {
      for (const amount of ['', '0.00', '-3', '1.005', '1e2', '90071992547409.92']) {
        expect(parseFen(amount)).assertEqual(0);
      }
    });

    it('shows both fen digits when displaying saved amounts', 0, () => {
      expect(formatFen(5)).assertEqual('¥0.05');
      expect(formatFen(1000)).assertEqual('¥10.00');
    });
  });

  describe('MonthlyBudget', () => {
    it('distinguishes the four spending boundaries for a 1000 yuan budget', 0, () => {
      expect(budgetUsage(100000, BigInt(79900)).status).assertEqual(BudgetStatus.Normal);
      expect(budgetUsage(100000, BigInt(80000)).status).assertEqual(BudgetStatus.NearLimit);
      expect(budgetUsage(100000, BigInt(100000)).status).assertEqual(BudgetStatus.UsedUp);
      expect(budgetUsage(100000, BigInt(100100)).status).assertEqual(BudgetStatus.Exceeded);
    });

    it('classifies exact cents before rounding display and caps only the progress bar', 0, () => {
      expect(budgetUsage(100000, BigInt(79999)).status).assertEqual(BudgetStatus.Normal);
      expect(budgetUsage(100000, BigInt(99999)).status).assertEqual(BudgetStatus.NearLimit);
      const exceeded = budgetUsage(100000, BigInt(100001));
      expect(exceeded.status).assertEqual(BudgetStatus.Exceeded);
      expect(exceeded.progress).assertEqual(100);
      expect(budgetUsage(0, BigInt(500)).status).assertEqual(BudgetStatus.Unset);
      expect(budgetUsage(50, BigInt(0)).progress).assertEqual(0);
    });
  });

  describe('LedgerMonthlyStatistics', () => {
    it('moves between adjacent months even at a year boundary', 0, () => {
      expect(shiftMonth('2026-12', 1)).assertEqual('2027-01');
      expect(shiftMonth('2027-01', -1)).assertEqual('2026-12');
      expect(shiftMonth('2027-03', -1)).assertEqual('2027-02');
    });

    it('groups only expenses from the selected month and ranks them by amount', 0, () => {
      const first = makeEntry(7, EntryKind.Expense, 1, '2026-12-17', '');
      const second = makeEntry(8, EntryKind.Expense, 1, '2026-12-18', '');
      const summary = summarizeMonth(entries.concat(first, second), '2026-12');
      expect(summary.entryCount).assertEqual(5);
      expect(formatFen(summary.incomeFen)).assertEqual('¥12.00');
      expect(formatFen(summary.expenseFen)).assertEqual('¥48.00');
      expect(formatFen(summary.netFen)).assertEqual('−¥36.00');
      expect(summary.categories.length).assertEqual(2);
      expect(summary.categories[0].categoryId).assertEqual(1);
      expect(formatFen(summary.categories[0].amountFen)).assertEqual('¥36.00');
      expect(summary.categories[0].shareTenths).assertEqual(750);
      expect(summary.categories[1].categoryId).assertEqual(2);
      expect(summary.categories[1].shareTenths).assertEqual(250);
    });

    it('keeps exact amounts and rounds a category share to one decimal place', 0, () => {
      const cafeteria = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', '');
      const bus = makeEntry(2, EntryKind.Expense, 2, '2026-12-17', '');
      cafeteria.amountFen = Number.MAX_SAFE_INTEGER;
      bus.amountFen = 2;
      const exact = summarizeMonth([cafeteria, bus], '2026-12');
      expect(formatFen(exact.expenseFen)).assertEqual('¥90071992547409.93');
      cafeteria.amountFen = 2;
      bus.amountFen = 1;
      const thirds = summarizeMonth([bus, cafeteria], '2026-12');
      expect(thirds.categories[0].shareTenths).assertEqual(667);
      expect(thirds.categories[1].shareTenths).assertEqual(333);
    });

    it('reflects both affected months when an expense moves and reports empty months', 0, () => {
      const trip = makeEntry(1, EntryKind.Expense, 2, '2026-12-17', '');
      const salary = makeEntry(2, EntryKind.Income, 9, '2026-11-17', '');
      expect(summarizeMonth([trip, salary], '2026-12').categories[0].shareTenths).assertEqual(1000);
      expect(summarizeMonth([trip, salary], '2026-11').categories.length).assertEqual(0);
      trip.occurredOn = '2026-11-17';
      const oldMonth = summarizeMonth([trip, salary], '2026-12');
      expect(oldMonth.entryCount).assertEqual(0);
      expect(formatFen(oldMonth.expenseFen)).assertEqual('¥0.00');
      expect(oldMonth.categories.length).assertEqual(0);
      const newMonth = summarizeMonth([trip, salary], '2026-11');
      expect(newMonth.entryCount).assertEqual(2);
      expect(formatFen(newMonth.expenseFen)).assertEqual('¥12.00');
      expect(formatFen(newMonth.netFen)).assertEqual('¥0.00');
      expect(newMonth.categories[0].categoryId).assertEqual(2);
    });
  });

  describe('LedgerHomeOverview', () => {
    it('separates the all-account balance from the selected month and preserves the five newest entries', 0, () => {
      const overview = summarizeLedger(entries, '2026-12');
      expect(overview.balanceFen.toString()).assertEqual('-2400');
      expect(overview.incomeFen.toString()).assertEqual('1200');
      expect(overview.expenseFen.toString()).assertEqual('2400');
      expect(overview.netFen.toString()).assertEqual('-1200');
      expect(overview.recent.map((entry: LedgerEntry) => entry.id).join(',')).assertEqual('6,5,4,3,2');
      expect(entries.length).assertEqual(6);
    });

    it('shows zero monthly totals when the selected month has no entries', 0, () => {
      const overview = summarizeLedger(entries, '2026-10');
      expect(overview.balanceFen.toString()).assertEqual('-2400');
      expect(overview.incomeFen.toString()).assertEqual('0');
      expect(overview.expenseFen.toString()).assertEqual('0');
      expect(overview.netFen.toString()).assertEqual('0');
      expect(summarizeLedger([], '2026-10').recent.length).assertEqual(0);
    });

    it('formats negative results and keeps exact cents above the safe integer range', 0, () => {
      const large = makeEntry(7, EntryKind.Income, 9, '2026-12-18', '');
      large.amountFen = Number.MAX_SAFE_INTEGER;
      const twoCents = makeEntry(8, EntryKind.Income, 9, '2026-12-19', '');
      twoCents.amountFen = 2;
      const overview = summarizeLedger([twoCents, large], '2026-12');
      expect(formatFen(overview.balanceFen)).assertEqual('¥90071992547409.93');
      expect(formatFen(-5)).assertEqual('−¥0.05');
      expect(formatFen(0)).assertEqual('¥0.00');
    });
  });

  describe('LedgerEntryEditing', () => {
    it('loads stored dates in local time and restores exact amounts for editing', 0, () => {
      expect(dateKey(dateFromKey('2028-02-29'))).assertEqual('2028-02-29');
      expect(editableAmount(5)).assertEqual('0.05');
      expect(parseFen(editableAmount(Number.MAX_SAFE_INTEGER))).assertEqual(Number.MAX_SAFE_INTEGER);
    });

    it('warns only when fields differ from the original draft', 0, () => {
      const original = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', 'Lunch');
      const draft = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', 'Lunch');
      expect(hasDraftChanges(original, draft, '12')).assertFalse();
      draft.occurredOn = '2026-11-17';
      expect(hasDraftChanges(original, draft, '12.00')).assertTrue();
      draft.occurredOn = original.occurredOn;
      draft.remark = 'Dinner';
      expect(hasDraftChanges(original, draft, '12.00')).assertTrue();
      draft.remark = original.remark;
      expect(hasDraftChanges(original, draft, '12.00')).assertFalse();
    });

    it('includes attaching, replacing and removing a voucher in unsaved changes', 0, () => {
      const original = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', 'Lunch');
      const draft = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', 'Lunch');
      draft.voucherName = 'voucher-1-1.jpg';
      expect(hasDraftChanges(original, draft, '12.00')).assertTrue();
      original.voucherName = 'voucher-1-1.jpg';
      expect(hasDraftChanges(original, draft, '12.00')).assertFalse();
      draft.voucherName = 'voucher-2-2.jpg';
      expect(hasDraftChanges(original, draft, '12.00')).assertTrue();
      draft.voucherName = '';
      expect(hasDraftChanges(original, draft, '12.00')).assertTrue();
    });

    it('counts invalid entered amounts as unsaved even for a new entry', 0, () => {
      const draft = makeEntry(1, EntryKind.Expense, 1, '2026-12-17', '');
      draft.amountFen = 0;
      expect(hasDraftChanges(draft, draft, '')).assertFalse();
      expect(hasDraftChanges(draft, draft, '0.00')).assertTrue();
    });

    it('keeps the selected month available after the final matching entry moves or is removed', 0, () => {
      expect(entryMonths([], '2026-12').join(',')).assertEqual('2026-12');
      expect(entryMonths(entries, '2026-10').join(',')).assertEqual('2026-12,2026-11,2026-10');
      expect(entryMonths(entries, '2026-11').join(',')).assertEqual('2026-12,2026-11');
    });
  });

  describe('LedgerEntryFilters', () => {
    it('keeps the date and ID order from the ledger when no filters are set', 0, () => {
      expect(matchingIds(new EntryFilters())).assertEqual('6,5,4,3,2,1');
    });

    it('offers each recorded month once, newest first', 0, () => {
      expect(entryMonths(entries.slice().reverse()).join(',')).assertEqual('2026-12,2026-11');
      expect(entryMonths([]).length).assertEqual(0);
    });

    it('combines month, type, category and a trimmed, case-insensitive remark search', 0, () => {
      const filters = new EntryFilters();
      filters.month = '2026-12';
      filters.kind = EntryKind.Expense;
      filters.categoryId = 1;
      filters.keyword = '  lUnCh  ';
      expect(matchingIds(filters)).assertEqual('6');
      filters.categoryId = 0;
      expect(matchingIds(filters)).assertEqual('6,5');
      filters.kind = undefined;
      expect(matchingIds(filters)).assertEqual('6,5,4');
      filters.month = '';
      expect(matchingIds(filters)).assertEqual('6,5,4,3');
    });

    it('matches category text and distinguishes categories with the same name by ID', 0, () => {
      const filters = new EntryFilters();
      filters.keyword = '餐饮';
      expect(matchingIds(filters)).assertEqual('6,3');
      filters.keyword = '其他';
      expect(matchingIds(filters)).assertEqual('2,1');
      filters.categoryId = 11;
      expect(matchingIds(filters)).assertEqual('2');
    });

    it('returns no matches for a missing keyword and ignores a whitespace-only keyword', 0, () => {
      const filters = new EntryFilters();
      filters.keyword = '未记录的备注';
      expect(matchingIds(filters)).assertEqual('');
      filters.keyword = '   ';
      expect(matchingIds(filters)).assertEqual('6,5,4,3,2,1');
    });
  });
}
