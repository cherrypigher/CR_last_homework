import { describe, it, expect } from '@ohos/hypium';
import { formatFen, parseFen } from '../main/ets/service/LedgerRules';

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
}
