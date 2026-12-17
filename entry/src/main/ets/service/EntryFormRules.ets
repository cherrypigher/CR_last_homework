import { EntryDraft } from '../model/Ledger';
import { formatFen } from './LedgerRules';

export function editableAmount(amountFen: number): string {
  return formatFen(amountFen).slice(1);
}

export function hasDraftChanges(original: EntryDraft, draft: EntryDraft, amountText: string): boolean {
  return (draft.amountFen === 0 && amountText.trim() !== '') || original.amountFen !== draft.amountFen ||
    original.kind !== draft.kind || original.categoryId !== draft.categoryId || original.accountId !== draft.accountId ||
    original.occurredOn !== draft.occurredOn || original.remark !== draft.remark ||
    (original.voucherName ?? '') !== (draft.voucherName ?? '');
}
