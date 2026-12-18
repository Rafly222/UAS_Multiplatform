import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../services/receipt_service.dart';
import '../utils/currency_formatter.dart';

class AddEditTransactionScreen extends StatefulWidget {
  final TransactionModel? transactionToEdit;
  final String? initialType;

  const AddEditTransactionScreen({
    super.key,
    this.transactionToEdit,
    this.initialType,
  });

  @override
  State<AddEditTransactionScreen> createState() => _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _type; // 'income' or 'expense'
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late TextEditingController _notesController;
  late DateTime _selectedDate;
  late String _selectedCategory;
  String? _receiptPath;
  bool _isPickingImage = false;
  bool _isSaving = false;

  final List<String> _expenseCategories = [
    'Makanan & Minuman',
    'Transportasi',
    'Pendidikan',
    'Belanja',
    'Tagihan',
    'Hiburan',
    'Kesehatan',
    'Lainnya',
  ];

  final List<String> _incomeCategories = [
    'Gaji / Kiriman',
    'Investasi',
    'Bonus & Hadiah',
    'Penjualan',
    'Lainnya',
  ];

  List<String> get _currentCategories =>
      _type == 'income' ? _incomeCategories : _expenseCategories;

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    _type = edit?.type ?? widget.initialType ?? 'expense';
    _titleController = TextEditingController(text: edit?.title ?? '');
    _amountController = TextEditingController(
      text: edit != null ? edit.amount.toStringAsFixed(0) : '',
    );
    _notesController = TextEditingController(text: edit?.notes ?? '');
    _selectedDate = edit?.date ?? DateTime.now();
    _receiptPath = edit?.receiptPath;

    final cats = _currentCategories;
    if (edit != null && cats.contains(edit.category)) {
      _selectedCategory = edit.category;
    } else {
      _selectedCategory = cats.first;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String newType) {
    if (_type != newType) {
      setState(() {
        _type = newType;
        _selectedCategory = _currentCategories.first;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// Mengambil foto bukti transaksi secara asinkron dari Kamera atau Galeri
  Future<void> _pickReceipt(ImageSource source) async {
    setState(() => _isPickingImage = true);

    final result = await ReceiptService.instance.pickReceiptImage(source);

    if (!mounted) return;
    setState(() => _isPickingImage = false);

    if (result.status == ReceiptPickStatus.success && result.filePath != null) {
      setState(() => _receiptPath = result.filePath);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto bukti transaksi berhasil dilampirkan.'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (result.status == ReceiptPickStatus.permissionPermanentlyDenied) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Izin Akses Diperlukan'),
          content: Text(result.message ?? 'Aktifkan izin di Pengaturan Aplikasi.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                openAppSettings();
              },
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
    } else if (result.status != ReceiptPickStatus.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Gagal mengambil gambar.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  /// Proses penyimpanan asinkron ke SQLite via Provider
  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0.0;
    final notes = _notesController.text.trim();

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nominal harus lebih besar dari 0'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final provider = Provider.of<TransactionProvider>(context, listen: false);
    bool success;

    if (widget.transactionToEdit == null) {
      // Tambah transaksi baru (Async insert)
      final newTx = TransactionModel(
        title: title,
        amount: amount,
        type: _type,
        category: _selectedCategory,
        date: _selectedDate,
        notes: notes,
        receiptPath: _receiptPath,
      );
      success = await provider.addTransaction(newTx);
    } else {
      // Edit transaksi lama (Async update)
      final updatedTx = widget.transactionToEdit!.copyWith(
        title: title,
        amount: amount,
        type: _type,
        category: _selectedCategory,
        date: _selectedDate,
        notes: notes,
        receiptPath: _receiptPath,
        clearReceipt: _receiptPath == null,
      );
      success = await provider.updateTransaction(updatedTx);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.transactionToEdit == null
                ? 'Transaksi berhasil ditambahkan!'
                : 'Transaksi berhasil diperbarui!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.transactionToEdit != null;
    final isExpense = _type == 'expense';

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah Transaksi' : 'Tambah Transaksi'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Segmented Button: Tipe Transaksi
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'expense',
                    label: Text('Pengeluaran'),
                    icon: Icon(Icons.arrow_upward, color: Colors.redAccent),
                  ),
                  ButtonSegment<String>(
                    value: 'income',
                    label: Text('Pemasukan'),
                    icon: Icon(Icons.arrow_downward, color: Colors.greenAccent),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (Set<String> newSelection) {
                  _onTypeChanged(newSelection.first);
                },
                style: ButtonStyle(
                  visualDensity: VisualDensity.comfortable,
                  shape: WidgetStateProperty.all(
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Input Nominal
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Nominal (Rp)',
                  hintText: 'Contoh: 50000',
                  prefixIcon: Icon(
                    Icons.payments,
                    color: isExpense ? Colors.redAccent : Colors.green,
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nominal wajib diisi';
                  }
                  if (double.tryParse(val.replaceAll('.', '').replaceAll(',', '')) == null) {
                    return 'Masukkan angka yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Input Judul
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Judul / Keterangan',
                  hintText: isExpense ? 'Contoh: Makan Siang' : 'Contoh: Gaji Bulanan',
                  prefixIcon: const Icon(Icons.title),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Judul transaksi wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Pilihan Kategori Dropdown
              DropdownButtonFormField<String>(
                key: ValueKey('$_type-$_selectedCategory'),
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: const Icon(Icons.category),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: _currentCategories.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategory = val);
                },
              ),
              const SizedBox(height: 16),

              // Pemilih Tanggal
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tanggal Transaksi',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(Formatters.formatDate(_selectedDate)),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Input Catatan (Opsional)
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Catatan Tambahan (Opsional)',
                  hintText: 'Contoh: Bersama teman sekelas / Bayar via QRIS',
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 18),

              // Seksi Bukti Transaksi (Kamera & Galeri - Device Capabilities)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Bukti Transaksi / Struk (Opsional)',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        if (_receiptPath != null)
                          TextButton.icon(
                            onPressed: () => setState(() => _receiptPath = null),
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            label: const Text('Hapus', style: TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_isPickingImage)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_receiptPath != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: kIsWeb
                            ? Image.network(
                                _receiptPath!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox(
                                  height: 80,
                                  child: Center(child: Text('Gambar tidak dapat dimuat')),
                                ),
                              )
                            : Image.file(
                                File(_receiptPath!),
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox(
                                  height: 80,
                                  child: Center(child: Text('Berkas foto tidak ditemukan')),
                                ),
                              ),
                      ),
                    if (_receiptPath != null) const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isPickingImage
                                ? null
                                : () => _pickReceipt(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Kamera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isPickingImage
                                ? null
                                : () => _pickReceipt(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Galeri'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Tombol Simpan (dengan status proses asinkron)
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveTransaction,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving
                      ? 'Menyimpan...'
                      : (isEditing ? 'Perbarui Transaksi' : 'Simpan Transaksi'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: isExpense ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
