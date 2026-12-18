import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/models/transaction_model.dart';
import 'package:fintrack/utils/currency_formatter.dart';

void main() {
  group('TransactionModel Unit Tests', () {
    test('Model dapat diubah ke Map dan dikonversi kembali dari Map', () {
      final now = DateTime.now();
      final tx = TransactionModel(
        id: 1,
        title: 'Makan Siang',
        amount: 25000,
        type: 'expense',
        category: 'Makanan & Minuman',
        date: now,
        notes: 'Warung Nasi',
      );

      final map = tx.toMap();
      expect(map['title'], 'Makan Siang');
      expect(map['amount'], 25000.0);
      expect(map['type'], 'expense');
      expect(map['category'], 'Makanan & Minuman');

      final reconstructed = TransactionModel.fromMap(map);
      expect(reconstructed.id, 1);
      expect(reconstructed.title, 'Makan Siang');
      expect(reconstructed.amount, 25000.0);
      expect(reconstructed.isExpense, true);
      expect(reconstructed.isIncome, false);
    });

    test('CopyWith berfungsi dengan benar', () {
      final tx = TransactionModel(
        title: 'Gaji',
        amount: 3000000,
        type: 'income',
        category: 'Gaji',
        date: DateTime.now(),
      );

      final updated = tx.copyWith(title: 'Gaji Bulanan', amount: 3500000);
      expect(updated.title, 'Gaji Bulanan');
      expect(updated.amount, 3500000);
      expect(updated.type, 'income');
    });

    test('Formatters format rupiah dengan benar', () {
      final formatted = Formatters.formatRupiah(50000);
      expect(formatted.contains('50.000'), true);
      expect(formatted.startsWith('Rp'), true);
    });
  });
}
