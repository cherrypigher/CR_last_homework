export function parseFen(text: string): number {
  const match = /^([0-9]+)(?:\.([0-9]{1,2}))?$/.exec(text.trim());
  if (!match) {
    return 0;
  }

  const fen = Number(match[1] + (match[2] ?? '').padEnd(2, '0'));
  return Number.isSafeInteger(fen) && fen > 0 ? fen : 0;
}

export function formatFen(fen: number | bigint): string {
  const signedDigits = fen.toString();
  const negative = signedDigits.startsWith('-');
  const digits = (negative ? signedDigits.slice(1) : signedDigits).padStart(3, '0');
  return (negative ? '−¥' : '¥') + digits.slice(0, -2) + '.' + digits.slice(-2);
}

export function dateKey(date: Date): string {
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const day = date.getDate().toString().padStart(2, '0');
  return date.getFullYear().toString() + '-' + month + '-' + day;
}

export function dateFromKey(key: string): Date {
  return new Date(Number(key.slice(0, 4)), Number(key.slice(5, 7)) - 1, Number(key.slice(8, 10)));
}
