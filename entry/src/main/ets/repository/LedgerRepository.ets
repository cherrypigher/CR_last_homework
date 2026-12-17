import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { Account, Category, EntryDraft, EntryKind, LedgerEntry, LedgerSnapshot, MonthlyBudget } from '../model/Ledger';

import { VoucherFiles } from '../service/VoucherFiles';

const SELECT_ENTRIES = 'SELECT id, kind, amount_fen, category_id, account_id, occurred_on, remark, ' +
  'voucher_name FROM ledger_entries';

const ACCOUNTS: Account[] = [
  { id: 1, name: '现金' },
  { id: 2, name: '银行卡' },
  { id: 3, name: '微信' },
  { id: 4, name: '支付宝' }
];

const CATEGORIES: Category[] = [
  { id: 1, name: '餐饮', kind: EntryKind.Expense },
  { id: 2, name: '交通', kind: EntryKind.Expense },
  { id: 3, name: '购物', kind: EntryKind.Expense },
  { id: 4, name: '住房', kind: EntryKind.Expense },
  { id: 5, name: '娱乐', kind: EntryKind.Expense },
  { id: 6, name: '医疗', kind: EntryKind.Expense },
  { id: 7, name: '学习', kind: EntryKind.Expense },
  { id: 8, name: '其他', kind: EntryKind.Expense },
  { id: 9, name: '工资', kind: EntryKind.Income },
  { id: 10, name: '兼职', kind: EntryKind.Income },
  { id: 11, name: '其他', kind: EntryKind.Income }
];

export class LedgerRepository {
  private store: relationalStore.RdbStore;

  private vouchers: VoucherFiles;

  private constructor(store: relationalStore.RdbStore, filesDir: string) {
    this.store = store;
    this.vouchers = new VoucherFiles(filesDir);
  }

  static async open(context: common.UIAbilityContext): Promise<LedgerRepository> {
    const store = await relationalStore.getRdbStore(context, {
      name: 'lifeledger.db',
      securityLevel: relationalStore.SecurityLevel.S1
    });
    if (store.version === 0) {
      await LedgerRepository.createInitialSchema(store);
    }
    if (store.version < 2) {
      await store.executeSql('CREATE TABLE IF NOT EXISTS monthly_budgets (' +
        "month TEXT NOT NULL PRIMARY KEY CHECK(month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'), " +
        'amount_fen INTEGER NOT NULL CHECK(amount_fen BETWEEN 1 AND 9007199254740991))');
      store.version = 2;
    }
    if (store.version < 3) {
      await LedgerRepository.addVoucherColumn(store);
      store.version = 3;
    }
    return new LedgerRepository(store, context.filesDir);
  }

  private static async addVoucherColumn(store: relationalStore.RdbStore): Promise<void> {
    // The schema change may already be committed if the process stopped before updating the version.
    const columns = await store.querySql('PRAGMA table_info(ledger_entries)');
    try {
      while (columns.goToNextRow()) {
        if (columns.getString(1) === 'voucher_name') {
          return;
        }
      }
    } finally {
      columns.close();
    }
    await store.executeSql("ALTER TABLE ledger_entries ADD COLUMN voucher_name TEXT NOT NULL DEFAULT ''");
  }

  private static async createInitialSchema(store: relationalStore.RdbStore): Promise<void> {
    const transaction = await store.createTransaction();
    try {
      await transaction.execute('CREATE TABLE IF NOT EXISTS accounts (' +
        'id INTEGER PRIMARY KEY, name TEXT NOT NULL)');
      await transaction.execute('CREATE TABLE IF NOT EXISTS categories (' +
        "id INTEGER PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL CHECK(kind IN ('income', 'expense')))");
      await transaction.execute('CREATE TABLE IF NOT EXISTS ledger_entries (' +
        "id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL CHECK(kind IN ('income', 'expense')), " +
        'amount_fen INTEGER NOT NULL CHECK(amount_fen BETWEEN 1 AND 9007199254740991), ' +
        'category_id INTEGER NOT NULL REFERENCES categories(id), account_id INTEGER NOT NULL REFERENCES accounts(id), ' +
        'occurred_on TEXT NOT NULL, remark TEXT NOT NULL)');

      for (const account of ACCOUNTS) {
        await transaction.execute('INSERT OR IGNORE INTO accounts (id, name) VALUES (?, ?)',
          [account.id, account.name]);
      }
      for (const category of CATEGORIES) {
        await transaction.execute('INSERT OR IGNORE INTO categories (id, name, kind) VALUES (?, ?, ?)',
          [category.id, category.name, category.kind]);
      }
      await transaction.commit();
    } catch (error) {
      await transaction.rollback();
      throw new Error('Unable to initialize the ledger schema: ' + JSON.stringify(error));
    }
    store.version = 1;
  }

  async read(): Promise<LedgerSnapshot> {
    const accounts: Account[] = [];
    const categories: Category[] = [];
    const entries: LedgerEntry[] = [];

    const accountRows = await this.store.querySql('SELECT id, name FROM accounts ORDER BY id');
    try {
      while (accountRows.goToNextRow()) {
        accounts.push({ id: accountRows.getLong(0), name: accountRows.getString(1) });
      }
    } finally {
      accountRows.close();
    }

    const categoryRows = await this.store.querySql('SELECT id, name, kind FROM categories ORDER BY id');
    try {
      while (categoryRows.goToNextRow()) {
        categories.push({
          id: categoryRows.getLong(0),
          name: categoryRows.getString(1),
          kind: categoryRows.getString(2) === EntryKind.Income ? EntryKind.Income : EntryKind.Expense
        });
      }
    } finally {
      categoryRows.close();
    }

    const rows = await this.store.querySql(SELECT_ENTRIES + ' ORDER BY occurred_on DESC, id DESC');
    try {
      while (rows.goToNextRow()) {
        entries.push(LedgerRepository.readEntry(rows));
      }
    } finally {
      rows.close();
    }

    const budgets: MonthlyBudget[] = [];
    const budgetRows = await this.store.querySql('SELECT month, amount_fen FROM monthly_budgets');
    try {
      while (budgetRows.goToNextRow()) {
        budgets.push({ month: budgetRows.getString(0), amountFen: budgetRows.getLong(1) });
      }
    } finally {
      budgetRows.close();
    }
    return { accounts, categories, entries, budgets };
  }

  async saveBudget(budget: MonthlyBudget): Promise<void> {
    await this.store.executeSql('INSERT OR REPLACE INTO monthly_budgets (month, amount_fen) VALUES (?, ?)',
      [budget.month, budget.amountFen]);
  }

  async findById(id: number): Promise<LedgerEntry | undefined> {
    const rows = await this.store.querySql(SELECT_ENTRIES + ' WHERE id = ?', [id]);
    try {
      return rows.goToNextRow() ? LedgerRepository.readEntry(rows) : undefined;
    } finally {
      rows.close();
    }
  }

  private static readEntry(rows: relationalStore.ResultSet): LedgerEntry {
    return {
      id: rows.getLong(0),
      kind: rows.getString(1) === EntryKind.Income ? EntryKind.Income : EntryKind.Expense,
      amountFen: rows.getLong(2),
      categoryId: rows.getLong(3),
      accountId: rows.getLong(4),
      occurredOn: rows.getString(5),
      remark: rows.getString(6),
      voucherName: rows.getString(7)
    };
  }

  private static entryValues(draft: EntryDraft): relationalStore.ValuesBucket {
    return {
      kind: draft.kind,
      amount_fen: draft.amountFen,
      category_id: draft.categoryId,
      account_id: draft.accountId,
      occurred_on: draft.occurredOn,
      remark: draft.remark,
      voucher_name: draft.voucherName ?? ''
    };
  }

  async update(id: number, draft: EntryDraft): Promise<LedgerEntry> {
    const previousVoucher = (await this.findById(id))?.voucherName ?? '';
    const target = new relationalStore.RdbPredicates('ledger_entries').equalTo('id', id);
    if (await this.store.update(LedgerRepository.entryValues(draft), target) !== 1) {
      throw new Error('Ledger entry was not updated.');
    }
    if (previousVoucher !== (draft.voucherName ?? '')) {
      this.vouchers.remove(previousVoucher);
    }
    return LedgerRepository.withId(id, draft);
  }

  async remove(id: number): Promise<void> {
    const previousVoucher = (await this.findById(id))?.voucherName ?? '';
    const target = new relationalStore.RdbPredicates('ledger_entries').equalTo('id', id);
    if (await this.store.delete(target) === 1) {
      this.vouchers.remove(previousVoucher);
    }
  }

  async add(draft: EntryDraft): Promise<LedgerEntry> {
    const id = await this.store.insert('ledger_entries', LedgerRepository.entryValues(draft));
    return LedgerRepository.withId(id, draft);
  }

  private static withId(id: number, draft: EntryDraft): LedgerEntry {
    return {
      id,
      kind: draft.kind,
      amountFen: draft.amountFen,
      categoryId: draft.categoryId,
      accountId: draft.accountId,
      occurredOn: draft.occurredOn,
      remark: draft.remark,
      voucherName: draft.voucherName ?? ''
    };
  }
}
