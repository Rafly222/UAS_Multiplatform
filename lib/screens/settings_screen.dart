import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/currency_formatter.dart';
import 'receipt_gallery_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showEditProfileDialog(BuildContext context, TransactionProvider provider) {
    final nameController = TextEditingController(text: provider.userName);
    final budgetController = TextEditingController(
      text: provider.monthlyBudget.toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profil & Anggaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Pengguna',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Target Anggaran Bulanan (Rp)',
                prefixIcon: Icon(Icons.account_balance),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final budget = double.tryParse(budgetController.text) ?? 3000000.0;
              if (name.isNotEmpty) {
                await provider.updateUserProfile(name, budget);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profil dan preferensi berhasil disimpan!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showResetConfirmation(BuildContext context, TransactionProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Data SQLite?'),
        content: const Text(
          'Peringatan: Seluruh data transaksi di database SQLite akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await provider.resetAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Database SQLite berhasil dikosongkan.'
                          : 'Gagal mengosongkan database.',
                    ),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Hapus Permanen', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue),
            SizedBox(width: 8),
            Text('Tentang Aplikasi'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'FinTrack (Finance Tracker)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 4),
              Text('Versi: 1.0.0 (UTS Pemrograman Multiplatform)'),
              Divider(height: 20),
              Text(
                'Arsitektur & Konsep yang Diterapkan:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 6),
              Text('• Asynchronous Programming:\n  Implementasi Future, async, await untuk query database, pembacaan preferensi, dan penanganan loading state yang responsif.'),
              SizedBox(height: 6),
              Text('• Data Persistence 1 - SQLite:\n  Penyimpanan lokal terstruktur menggunakan package sqflite untuk CRUD data transaksi keuangan secara offline.'),
              SizedBox(height: 6),
              Text('• Data Persistence 2 - Shared Preferences:\n  Penyimpanan data key-value untuk pengaturan tema (Dark/Light mode), profil pengguna, target anggaran, dan preferensi privasi saldo.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        elevation: 0,
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          return ListView(
            children: [
              // Seksi Tampilan & Tema (Shared Preferences)
              _buildSectionHeader('Tampilan & Tema'),
              SwitchListTile(
                secondary: Icon(
                  themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: themeProvider.isDarkMode ? Colors.amber : Colors.blue,
                ),
                title: const Text('Mode Gelap (Dark Mode)'),
                subtitle: Text(
                  themeProvider.isDarkMode ? 'Tema gelap aktif' : 'Tema terang aktif',
                ),
                value: themeProvider.isDarkMode,
                onChanged: (val) {
                  // Asynchronous save to SharedPreferences
                  themeProvider.toggleTheme(val);
                },
              ),
              const Divider(),

              // Seksi Preferensi Pengguna (Shared Preferences)
              _buildSectionHeader('Preferensi Pengguna'),
              ListTile(
                leading: const Icon(Icons.person_outline, color: Colors.teal),
                title: const Text('Profil Pengguna'),
                subtitle: Text(provider.userName),
                trailing: const Icon(Icons.edit, size: 20),
                onTap: () => _showEditProfileDialog(context, provider),
              ),
              ListTile(
                leading: const Icon(Icons.track_changes, color: Colors.teal),
                title: const Text('Target Anggaran Bulanan'),
                subtitle: Text(Formatters.formatRupiah(provider.monthlyBudget)),
                trailing: const Icon(Icons.edit, size: 20),
                onTap: () => _showEditProfileDialog(context, provider),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.visibility_off_outlined, color: Colors.teal),
                title: const Text('Sembunyikan Saldo Utama'),
                subtitle: const Text('Menyamarkan angka saldo di kartu beranda'),
                value: provider.hideBalance,
                onChanged: (val) => provider.toggleHideBalance(),
              ),
              const Divider(),

              // Seksi Penyimpanan Basis Data (SQLite)
              _buildSectionHeader('Penyimpanan Data (SQLite)'),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: Colors.teal),
                title: const Text('Galeri Bukti Transaksi'),
                subtitle: const Text('Lihat semua foto struk yang tersimpan'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReceiptGalleryScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.storage, color: Colors.indigo),
                title: const Text('Status Database SQLite'),
                subtitle: Text('${provider.transactions.length} transaksi tersimpan lokal'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text(
                  'Hapus Seluruh Data SQLite',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text('Mengosongkan semua riwayat transaksi dari database'),
                onTap: () => _showResetConfirmation(context, provider),
              ),
              const Divider(),

              // Seksi Informasi Aplikasi
              _buildSectionHeader('Tentang & Bantuan'),
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.blue),
                title: const Text('Tentang FinTrack'),
                subtitle: const Text('Versi 1.0.0 • Dokumentasi UTS Pemrograman Multiplatform'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showAboutDialog(context),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
