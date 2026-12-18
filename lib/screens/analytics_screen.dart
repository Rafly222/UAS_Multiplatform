import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/currency_formatter.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik & Analisis Keuangan'),
        elevation: 0,
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          final income = provider.totalIncome;
          final expense = provider.totalExpense;
          final balance = provider.balance;
          final categoryExpenses = provider.categoryExpenses;
          final totalFlow = income + expense;

          final incomeRatio = totalFlow > 0 ? (income / totalFlow) : 0.5;
          final expenseRatio = totalFlow > 0 ? (expense / totalFlow) : 0.5;

          return RefreshIndicator(
            onRefresh: () async => await provider.loadTransactions(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Ringkasan Arus Kas (Cash Flow Overview)
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan Arus Kas',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.arrow_downward,
                                        size: 14, color: Colors.green),
                                    SizedBox(width: 4),
                                    Text('Total Masuk',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  Formatters.formatRupiah(income),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.arrow_upward,
                                        size: 14, color: Colors.red),
                                    SizedBox(width: 4),
                                    Text('Total Keluar',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  Formatters.formatRupiah(expense),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Progress Bar Arus Kas (Hijau Masuk vs Merah Keluar)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            height: 12,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: (incomeRatio * 100).round(),
                                  child: Container(color: Colors.green),
                                ),
                                Expanded(
                                  flex: (expenseRatio * 100).round(),
                                  child: Container(color: Colors.redAccent),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pemasukan: ${(incomeRatio * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
                            ),
                            Text(
                              'Pengeluaran: ${(expenseRatio * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Kartu Analisis Status Finansial
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.insights,
                              color: balance >= 0
                                  ? Colors.blue
                                  : Colors.orangeAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Insight & Kesehatan Keuangan',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: (balance >= 0
                                    ? Colors.blue
                                    : Colors.orange)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                balance >= 0
                                    ? Icons.check_circle_outline
                                    : Icons.warning_amber_rounded,
                                color: balance >= 0
                                    ? Colors.blue
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  income == 0 && expense == 0
                                      ? 'Belum ada data untuk dinilai. Tambahkan transaksi untuk melihat wawasan.'
                                      : expense > income
                                          ? 'Pengeluaran Anda melebihi pemasukan! Waspadai defisit dan tunda pos pengeluaran sekunder.'
                                          : expense / (income == 0 ? 1 : income) <= 0.5
                                              ? 'Hebat! Anda menghemat lebih dari 50% pemasukan. Pertahankan kebiasaan positif ini.'
                                              : 'Kondisi finansial Anda stabil. Tetap catat seluruh pengeluaran harian.',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Distribusi Pengeluaran Berdasarkan Kategori
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran per Kategori',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (categoryExpenses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'Belum ada data pengeluaran',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          )
                        else
                          ...categoryExpenses.entries.map((entry) {
                            final catName = entry.key;
                            final catAmount = entry.value;
                            final percentage =
                                expense > 0 ? (catAmount / expense) : 0.0;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        catName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        '${Formatters.formatRupiah(catAmount)} (${(percentage * 100).toStringAsFixed(1)}%)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.grey[300]
                                              : Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: percentage,
                                      minHeight: 8,
                                      backgroundColor: isDark
                                          ? Colors.grey[800]
                                          : Colors.grey[200],
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFE53935),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
