import 'dart:convert';
import 'dart:typed_data';

enum PaymentStatus {
  unpaid,
  downPayment,
  paid,
}

extension PaymentStatusExtension on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'Belum Bayar';
      case PaymentStatus.downPayment:
        return 'DP (Down Payment)';
      case PaymentStatus.paid:
        return 'Lunas';
    }
  }

  String get shortLabel {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'Belum';
      case PaymentStatus.downPayment:
        return 'DP';
      case PaymentStatus.paid:
        return 'Lunas';
    }
  }
}

class ExpenseItem {
  static const List<String> allCategories = [
    'Venue',
    'Dekorasi',
    'Katering',
    'Busana',
    'MUA',
    'Foto',
    'Video',
    'Undangan',
    'Souvenir',
    'Mahar',
    'Seserahan',
    'Lainnya',
  ];

  /// Maps legacy combined categories (e.g. 'Venue & Dekorasi') safely into the new split categories.
  static String normalizeCategory(String raw, {String title = ''}) {
    if (allCategories.contains(raw)) return raw;
    final lowerTitle = title.toLowerCase();
    switch (raw) {
      case 'Venue & Dekorasi':
        return lowerTitle.contains('dekor') ? 'Dekorasi' : 'Venue';
      case 'Busana & MUA':
        return lowerTitle.contains('mua') || lowerTitle.contains('rias')
            ? 'MUA'
            : 'Busana';
      case 'Foto & Video':
        return lowerTitle.contains('video') && !lowerTitle.contains('foto')
            ? 'Video'
            : 'Foto';
      case 'Undangan & Souvenir':
        return lowerTitle.contains('souvenir') ? 'Souvenir' : 'Undangan';
      case 'Mahar & Seserahan':
        return lowerTitle.contains('seserahan') ? 'Seserahan' : 'Mahar';
      default:
        return 'Lainnya';
    }
  }

  final String id;
  final String title;
  final String category;
  final double estimatedCost;
  final double actualCost;
  final double paidAmount;
  final PaymentStatus status;
  final DateTime? dueDate;
  final String notes;
  final String? invoiceFileName;
  final String? invoiceBase64;

  ExpenseItem({
    required this.id,
    required this.title,
    required this.category,
    required this.estimatedCost,
    required this.actualCost,
    this.paidAmount = 0,
    this.status = PaymentStatus.unpaid,
    this.dueDate,
    this.notes = '',
    this.invoiceFileName,
    this.invoiceBase64,
  });

  double get remainingAmount =>
      (actualCost > 0 ? actualCost : estimatedCost) - paidAmount;

  bool get hasInvoice =>
      invoiceBase64 != null &&
      invoiceBase64!.isNotEmpty &&
      invoiceFileName != null &&
      invoiceFileName!.isNotEmpty;

  bool get isInvoiceImage {
    final name = (invoiceFileName ?? '').toLowerCase();
    return name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png') ||
        name.endsWith('.webp');
  }

  Uint8List? get invoiceBytes {
    if (!hasInvoice) return null;
    try {
      return base64Decode(invoiceBase64!);
    } catch (_) {
      return null;
    }
  }

  ExpenseItem copyWith({
    String? id,
    String? title,
    String? category,
    double? estimatedCost,
    double? actualCost,
    double? paidAmount,
    PaymentStatus? status,
    DateTime? dueDate,
    String? notes,
    String? invoiceFileName,
    String? invoiceBase64,
    bool clearInvoice = false,
  }) {
    return ExpenseItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      actualCost: actualCost ?? this.actualCost,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      invoiceFileName:
          clearInvoice ? null : (invoiceFileName ?? this.invoiceFileName),
      invoiceBase64:
          clearInvoice ? null : (invoiceBase64 ?? this.invoiceBase64),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'estimatedCost': estimatedCost,
      'actualCost': actualCost,
      'paidAmount': paidAmount,
      'status': status.index,
      'dueDate': dueDate?.toIso8601String(),
      'notes': notes,
      'invoiceFileName': invoiceFileName,
      'invoiceBase64': invoiceBase64,
    };
  }

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    final title = json['title'] ?? '';
    return ExpenseItem(
      id: json['id'],
      title: title,
      category: normalizeCategory(json['category'] ?? 'Lainnya', title: title),
      estimatedCost: (json['estimatedCost'] ?? 0.0).toDouble(),
      actualCost: (json['actualCost'] ?? 0.0).toDouble(),
      paidAmount: (json['paidAmount'] ?? 0.0).toDouble(),
      status: PaymentStatus.values[json['status'] ?? 0],
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
      notes: json['notes'] ?? '',
      invoiceFileName: json['invoiceFileName'],
      invoiceBase64: json['invoiceBase64'],
    );
  }
}
