import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../providers/wedding_provider.dart';
import '../models/expense_item.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../services/pdf_service.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String _selectedCategory = 'Semua';
  String _selectedPaymentStatus = 'Semua';

  final List<String> _categories = [
    'Semua',
    ...ExpenseItem.allCategories,
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<WeddingProvider>(
      builder: (context, provider, child) {
        var items = provider.expenses;

        // Filter Category
        if (_selectedCategory != 'Semua') {
          items = items.where((e) => e.category == _selectedCategory).toList();
        }

        // Filter Payment Status
        if (_selectedPaymentStatus == 'Lunas') {
          items = items.where((e) => e.status == PaymentStatus.paid).toList();
        } else if (_selectedPaymentStatus == 'DP') {
          items = items.where((e) => e.status == PaymentStatus.downPayment).toList();
        } else if (_selectedPaymentStatus == 'Belum Bayar') {
          items = items.where((e) => e.status == PaymentStatus.unpaid).toList();
        }

        final isOverBudget = provider.totalActualExpense > provider.totalBudget;
        final palette = provider.currentTheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Anggaran & Pengeluaran'),
            actions: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf_outlined, color: AppTheme.errorRed),
                tooltip: 'Ekspor PDF Anggaran',
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await PdfService().exportBudgetPdf(
                      context: context,
                      info: provider.weddingInfo,
                      expenses: provider.expenses,
                      totalBudget: provider.totalBudget,
                    );
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Gagal ekspor PDF: $e')),
                    );
                  }
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // 1. Budget Overview Card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Pengeluaran Riil',
                              style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.textMuted),
                            ),
                            Text(
                              Formatters.currency(provider.totalActualExpense),
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isOverBudget ? AppTheme.errorRed : AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Total Budget',
                              style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.textMuted),
                            ),
                            Text(
                              Formatters.currency(provider.totalBudget),
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: provider.budgetProgressPercentage,
                        minHeight: 8,
                        backgroundColor: AppTheme.cardBorder,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isOverBudget ? AppTheme.errorRed : palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSummaryItem(
                          'Total Terbayar',
                          Formatters.currency(provider.totalPaidExpense),
                          AppTheme.successGreen,
                        ),
                        _buildSummaryItem(
                          isOverBudget ? 'Defisit Budget' : 'Sisa Alokasi',
                          Formatters.currency(provider.remainingBudget.abs()),
                          isOverBudget ? AppTheme.errorRed : AppTheme.accentGold,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Filter Kategori (Horizontal)
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: palette.primary,
                        labelStyle: GoogleFonts.poppins(
                          color: isSelected ? Colors.white : AppTheme.textDark,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? palette.primary : AppTheme.cardBorder,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = cat;
                            });
                          }
                        },
                      ),
                    );
                  },
                ),
              ),

              // 3. Filter Status Pembayaran
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Text(
                      'Status: ',
                      style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(width: 8),
                    _buildPaymentStatusChip('Semua'),
                    const SizedBox(width: 6),
                    _buildPaymentStatusChip('Belum Bayar'),
                    const SizedBox(width: 6),
                    _buildPaymentStatusChip('DP'),
                    const SizedBox(width: 6),
                    _buildPaymentStatusChip('Lunas'),
                  ],
                ),
              ),

              const Divider(height: 1),

              // 4. Expenses List
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.receipt_long_outlined,
                                size: 48, color: AppTheme.textLight),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada pencatatan pengeluaran yang cocok.',
                              style: GoogleFonts.poppins(color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top Row: Title, Category, Status Badge
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.category,
                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _buildStatusBadge(item.status),
                                      PopupMenuButton<String>(
                                        icon: const Icon(Icons.more_vert, size: 20),
                                        padding: EdgeInsets.zero,
                                        onSelected: (val) {
                                          if (val == 'edit') {
                                            _showAddEditExpenseDialog(context, provider, item: item);
                                          } else if (val == 'delete') {
                                            provider.deleteExpenseItem(item.id);
                                          }
                                        },
                                        itemBuilder: (ctx) => [
                                          const PopupMenuItem(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(Icons.edit, size: 16),
                                                SizedBox(width: 8),
                                                Text('Edit'),
                                              ],
                                            ),
                                          ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                Icon(Icons.delete, color: AppTheme.errorRed, size: 16),
                                                SizedBox(width: 8),
                                                Text('Hapus', style: TextStyle(color: AppTheme.errorRed)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Financial Details (Cost, Paid, Remaining)
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.backgroundLight,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _buildPriceColumn(
                                          'Biaya Riil',
                                          Formatters.currency(item.actualCost > 0 ? item.actualCost : item.estimatedCost),
                                          AppTheme.textDark,
                                        ),
                                        _buildPriceColumn(
                                          'Terbayar',
                                          Formatters.currency(item.paidAmount),
                                          AppTheme.successGreen,
                                        ),
                                        _buildPriceColumn(
                                          'Sisa Tagihan',
                                          Formatters.currency(item.remainingAmount),
                                          item.remainingAmount > 0 ? AppTheme.warningOrange : AppTheme.textLight,
                                        ),
                                      ],
                                    ),
                                  ),

                                  if (item.notes.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      item.notes,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],

                                  if (item.hasInvoice) ...[
                                    const SizedBox(height: 10),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => _showInvoicePreviewDialog(context, item),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryRoseLight,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: AppTheme.primaryRose.withOpacity(0.35),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              item.isInvoiceImage
                                                  ? Icons.image_outlined
                                                  : Icons.picture_as_pdf_outlined,
                                              size: 16,
                                              color: AppTheme.primaryRoseDark,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                'Lihat Invoice: ${item.invoiceFileName}',
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.primaryRoseDark,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_budget',
            backgroundColor: palette.primary,
            icon: const Icon(Icons.add, color: Colors.white),
            label: Text(
              'Catat Pengeluaran',
              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            onPressed: () => _showAddEditExpenseDialog(context, provider),
          ),
        );
      },
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 11, color: AppTheme.textMuted)),
        Text(
          value,
          style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }

  Widget _buildPriceColumn(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: AppTheme.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(PaymentStatus status) {
    Color bg;
    Color text;
    switch (status) {
      case PaymentStatus.paid:
        bg = AppTheme.successGreen.withOpacity(0.15);
        text = AppTheme.successGreen;
        break;
      case PaymentStatus.downPayment:
        bg = AppTheme.warningOrange.withOpacity(0.15);
        text = AppTheme.warningOrange;
        break;
      case PaymentStatus.unpaid:
        bg = AppTheme.errorRed.withOpacity(0.15);
        text = AppTheme.errorRed;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.shortLabel,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: text,
        ),
      ),
    );
  }

  Widget _buildPaymentStatusChip(String status) {
    final isSelected = _selectedPaymentStatus == status;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaymentStatus = status;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryRoseLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryRose : AppTheme.cardBorder,
          ),
        ),
        child: Text(
          status,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppTheme.primaryRoseDark : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }

  void _showAddEditExpenseDialog(BuildContext context, WeddingProvider provider, {ExpenseItem? item}) {
    final isEditing = item != null;
    final titleController = TextEditingController(text: item?.title ?? '');
    final estimatedController = TextEditingController(
      text: item != null && item.estimatedCost > 0
          ? Formatters.thousands(item.estimatedCost)
          : '',
    );
    final actualController = TextEditingController(
      text: item != null && item.actualCost > 0
          ? Formatters.thousands(item.actualCost)
          : '',
    );
    final paidController = TextEditingController(
      text: item != null && item.paidAmount > 0
          ? Formatters.thousands(item.paidAmount)
          : '',
    );
    final notesController = TextEditingController(text: item?.notes ?? '');

    final rawCat = item?.category ??
        (_selectedCategory == 'Semua'
            ? ExpenseItem.allCategories.first
            : _selectedCategory);
    String selectedCategory =
        ExpenseItem.normalizeCategory(rawCat, title: item?.title ?? '');
    PaymentStatus selectedStatus = item?.status ?? PaymentStatus.unpaid;
    String? invoiceFileName = item?.invoiceFileName;
    String? invoiceBase64 = item?.invoiceBase64;
    Uint8List? invoicePreviewBytes = item?.invoiceBytes;
    String? uploadErrorText;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> pickInvoice() async {
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
                  withData: true,
                );
                if (result == null || result.files.isEmpty) return;
                final file = result.files.first;
                final bytes = file.bytes;
                if (bytes == null) {
                  setModalState(() {
                    uploadErrorText = 'Gagal membaca file invoice. Coba pilih ulang.';
                  });
                  return;
                }
                const maxBytes = 2 * 1024 * 1024; // 2 MB limit for local storage
                if (bytes.length > maxBytes) {
                  setModalState(() {
                    uploadErrorText = 'Ukuran file melebihi 2 MB. Kompres atau pilih file lebih kecil.';
                  });
                  return;
                }
                setModalState(() {
                  invoiceFileName = file.name;
                  invoiceBase64 = base64Encode(bytes);
                  invoicePreviewBytes = bytes;
                  uploadErrorText = null;
                });
              } catch (_) {
                setModalState(() {
                  uploadErrorText = 'Tidak dapat membuka pemilih file.';
                });
              }
            }

            final isImageFile = (invoiceFileName ?? '').toLowerCase().endsWith('.jpg') ||
                (invoiceFileName ?? '').toLowerCase().endsWith('.jpeg') ||
                (invoiceFileName ?? '').toLowerCase().endsWith('.png') ||
                (invoiceFileName ?? '').toLowerCase().endsWith('.webp');

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Edit Pengeluaran' : 'Catat Pengeluaran Baru',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pos Pengeluaran',
                        hintText: 'Misal: Katering, Dekorasi, atau Souvenir',
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: _categories
                          .where((c) => c != 'Semua')
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: estimatedController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Estimasi Biaya (Rp)',
                        hintText: 'Contoh: 7.000.000',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: actualController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Biaya Riil / Tagihan Akhir (Rp)',
                        hintText: 'Contoh: 7.000.000',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: paidController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Nominal Yang Sudah Dibayar (Rp)',
                        hintText: 'Contoh: 2.000.000',
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<PaymentStatus>(
                      value: selectedStatus,
                      decoration: const InputDecoration(labelText: 'Status Pembayaran'),
                      items: PaymentStatus.values
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedStatus = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Tambahan',
                        hintText: 'Jatuh tempo pelunasan, no invoice, dll',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Optional Invoice Upload Section
                    Text(
                      'Upload Invoice / Bukti Bayar (Opsional)',
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (invoiceFileName == null)
                      InkWell(
                        onTap: pickInvoice,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppTheme.backgroundLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.primaryRose.withOpacity(0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryRoseLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.upload_file_rounded,
                                  color: AppTheme.primaryRose,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pilih File Invoice (JPG, PNG, PDF)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      'Opsional • Maks. 2 MB (tersimpan lokal)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRoseLight.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.primaryRose.withOpacity(0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (isImageFile && invoicePreviewBytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  invoicePreviewBytes!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.picture_as_pdf_rounded,
                                  color: AppTheme.errorRed,
                                  size: 26,
                                ),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    invoiceFileName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  if (invoicePreviewBytes != null)
                                    Text(
                                      '${(invoicePreviewBytes!.length / 1024).toStringAsFixed(0)} KB',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Ganti file',
                              icon: const Icon(Icons.swap_horiz_rounded,
                                  size: 20, color: AppTheme.primaryRoseDark),
                              onPressed: pickInvoice,
                            ),
                            IconButton(
                              tooltip: 'Hapus invoice',
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 20, color: AppTheme.errorRed),
                              onPressed: () {
                                setModalState(() {
                                  invoiceFileName = null;
                                  invoiceBase64 = null;
                                  invoicePreviewBytes = null;
                                  uploadErrorText = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    if (uploadErrorText != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        uploadErrorText!,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppTheme.errorRed,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (titleController.text.trim().isEmpty) return;

                            final est = Formatters.parseCurrency(estimatedController.text);
                            final act = actualController.text.trim().isEmpty
                                ? est
                                : Formatters.parseCurrency(actualController.text, fallback: est);
                            final paid = Formatters.parseCurrency(paidController.text);

                            if (isEditing) {
                              provider.updateExpenseItem(
                                item.copyWith(
                                  title: titleController.text.trim(),
                                  category: selectedCategory,
                                  estimatedCost: est,
                                  actualCost: act,
                                  paidAmount: paid,
                                  status: selectedStatus,
                                  notes: notesController.text.trim(),
                                  invoiceFileName: invoiceFileName,
                                  invoiceBase64: invoiceBase64,
                                  clearInvoice: invoiceFileName == null,
                                ),
                              );
                            } else {
                              provider.addExpenseItem(
                                ExpenseItem(
                                  id: const Uuid().v4(),
                                  title: titleController.text.trim(),
                                  category: selectedCategory,
                                  estimatedCost: est,
                                  actualCost: act,
                                  paidAmount: paid,
                                  status: selectedStatus,
                                  notes: notesController.text.trim(),
                                  invoiceFileName: invoiceFileName,
                                  invoiceBase64: invoiceBase64,
                                ),
                              );
                            }
                            Navigator.pop(ctx);
                          },
                          child: Text(isEditing ? 'Simpan' : 'Tambah'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showInvoicePreviewDialog(BuildContext context, ExpenseItem item) {
    final bytes = item.invoiceBytes;
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.receipt_long_rounded,
                        color: AppTheme.primaryRose),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  item.invoiceFileName ?? '',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                if (item.isInvoiceImage && bytes != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: InteractiveViewer(
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.picture_as_pdf_rounded,
                            size: 48, color: AppTheme.errorRed),
                        const SizedBox(height: 10),
                        Text(
                          item.invoiceFileName ?? 'invoice.pdf',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        if (bytes != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Dokumen PDF tersimpan (${(bytes.length / 1024).toStringAsFixed(0)} KB)',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
