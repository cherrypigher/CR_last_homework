import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { Account, Category, EntryDraft, EntryKind, LedgerEntry, LedgerSnapshot } from '../model/Ledger';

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

  private constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  static async open(context: common.UIAbilityContext): Promise<LedgerRepository> {
    const store = await relationalStore.getRdbStore(context, {
      name: 'lifeledger.db',
      securityLevel: relationalStore.SecurityLevel.S1
    });
    if (store.version === 0) {
      await LedgerRepository.createInitialSchema(store);
    }
    return new LedgerRepository(store);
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

    const entryRows = await this.store.querySql(
      'SELECT id, kind, amount_fen, category_id, account_id, occurred_on, remark ' +
      'FROM ledger_entries ORDER BY occurred_on DESC, id DESC');
    try {
      while (entryRows.goToNextRow()) {
        entries.push({
          id: entryRows.getLong(0),
          kind: entryRows.getString(1) === EntryKind.Income ? EntryKind.Income : EntryKind.Expense,
          amountFen: entryRows.getLong(2),
          categoryId: entryRows.getLong(3),
          accountId: entryRows.getLong(4),
          occurredOn: entryRows.getString(5),
          remark: entryRows.getString(6)
        });
      }
    } finally {
      entryRows.close();
    }

    return { accounts, categories, entries };
  }

  async add(draft: EntryDraft): Promise<LedgerEntry> {
    const values: relationalStore.ValuesBucket = {
      kind: draft.kind,
      amount_fen: draft.amountFen,
      category_id: draft.categoryId,
      account_id: draft.accountId,
      occurred_on: draft.occurredOn,
      remark: draft.remark
    };
    const id = await this.store.insert('ledger_entries', values);
    return {
      id,
      kind: draft.kind,
      amountFen: draft.amountFen,
      categoryId: draft.categoryId,
      accountId: draft.accountId,
      occurredOn: draft.occurredOn,
      remark: draft.remark
    };
  }
}
