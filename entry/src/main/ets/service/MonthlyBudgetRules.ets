export enum BudgetStatus {
  Unset = '未设置',
  Normal = '正常',
  NearLimit = '接近上限',
  UsedUp = '已用完',
  Exceeded = '已超支'
}

export interface BudgetUsage {
  amountFen: number;
  spentFen: bigint;
  status: BudgetStatus;
  progress: number;
}

export function budgetUsage(amountFen: number, spentFen: bigint): BudgetUsage {
  if (amountFen === 0) {
    return { amountFen, spentFen, status: BudgetStatus.Unset, progress: 0 };
  }
  const limit = BigInt(amountFen);
  if (spentFen >= limit) {
    const status = spentFen === limit ? BudgetStatus.UsedUp : BudgetStatus.Exceeded;
    return { amountFen, spentFen, status, progress: 100 };
  }
  const status = spentFen * BigInt(5) >= limit * BigInt(4) ? BudgetStatus.NearLimit : BudgetStatus.Normal;
  return { amountFen, spentFen, status, progress: Number(spentFen) / amountFen * 100 };
}
