export enum EntryKind {
  Income = 'income',
  Expense = 'expense'
}

export interface Account {
  id: number;
  name: string;
}

export interface Category {
  id: number;
  name: string;
  kind: EntryKind;
}

export interface EntryDraft {
  kind: EntryKind;
  amountFen: number;
  categoryId: number;
  accountId: number;
  occurredOn: string;
  remark: string;
  voucherName?: string;
}

export interface LedgerEntry extends EntryDraft {
  id: number;
}

export interface MonthlyBudget {
  month: string;
  amountFen: number;
}

export interface LedgerSnapshot {
  accounts: Account[];
  categories: Category[];
  entries: LedgerEntry[];
  budgets: MonthlyBudget[];
}
