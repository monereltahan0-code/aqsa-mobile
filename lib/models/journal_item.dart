import 'package:intl/intl.dart' as intl;

/// نموذج بند/منتج داخل فاتورة دفتر اليومية.
class InvoiceProduct {
  String productName;
  double price;
  int quantity;

  InvoiceProduct({
    required this.productName,
    required this.price,
    required this.quantity,
  });

  double get total => price * quantity;

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'price': price,
        'quantity': quantity,
      };

  static double _parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? fallback;
  }

  static int _parseInt(dynamic value, [int fallback = 1]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? fallback;
  }

  factory InvoiceProduct.fromJson(Map<String, dynamic> map) {
    return InvoiceProduct(
      productName: map['productName']?.toString() ?? '',
      price: _parseDouble(map['price']),
      quantity: _parseInt(map['quantity'], 1),
    );
  }
}

/// نموذج قيد / فاتورة دفتر اليومية.
class JournalItem {
  String id;
  List<InvoiceProduct> products;
  double totalPrice;
  double paidAmount;
  double remainingAmount;
  String clientName;
  String paymentStatus;
  String notes;
  String employeeName;
  DateTime date;
  bool isOfflinePending;

  JournalItem({
    required this.id,
    required this.products,
    required this.totalPrice,
    required this.paidAmount,
    required this.remainingAmount,
    required this.clientName,
    required this.paymentStatus,
    this.notes = '',
    this.employeeName = '',
    required this.date,
    this.isOfflinePending = false,
  });

  String get formattedDateTime {
    try {
      return intl.DateFormat('yyyy/MM/dd hh:mm a', 'ar').format(date);
    } catch (_) {
      return intl.DateFormat('yyyy/MM/dd hh:mm a').format(date);
    }
  }

  static double _parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim()) ?? fallback;
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value?.toString().trim().toLowerCase() == 'true';
  }

  Map<String, dynamic> toJson() => {
        'id': id.toString(),
        'products': products.map((e) => e.toJson()).toList(),
        'totalPrice': totalPrice,
        'paidAmount': paidAmount,
        'remainingAmount': remainingAmount,
        'client_name': clientName,
        'payment_status': paymentStatus,
        'notes': notes,
        'employee_name': employeeName,
        'created_at': date.toIso8601String(),
        'isOfflinePending': isOfflinePending,
      };

  factory JournalItem.fromJson(Map<String, dynamic> map) {
    DateTime parsedDate = DateTime.now();
    if (map['created_at'] != null &&
        map['created_at'].toString().trim().isNotEmpty) {
      parsedDate =
          DateTime.tryParse(map['created_at'].toString().trim()) ??
              DateTime.now();
    }

    List<InvoiceProduct> prods = [];
    if (map['products'] is List) {
      prods = (map['products'] as List)
          .whereType<Map>()
          .map((e) => InvoiceProduct.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final double fallbackTotal = prods.fold(0.0, (sum, p) => sum + p.total);
    final double total = map['totalPrice'] != null
        ? _parseDouble(map['totalPrice'], fallbackTotal)
        : fallbackTotal;
    final String paymentStatus = map['payment_status']?.toString() ?? 'مدفوع';
    final double fallbackPaid = paymentStatus == 'مدفوع' ? total : 0.0;
    final double paid = map['paidAmount'] != null
        ? _parseDouble(map['paidAmount'], fallbackPaid)
        : fallbackPaid;
    final double remaining = map['remainingAmount'] != null
        ? _parseDouble(map['remainingAmount'], total - paid)
        : (total - paid);

    return JournalItem(
      id: map['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      products: prods,
      totalPrice: total,
      paidAmount: paid,
      remainingAmount: remaining,
      clientName:
          (map['client_name'] ?? map['clientName'])?.toString() ?? 'عميل',
      paymentStatus: paymentStatus,
      notes: map['notes']?.toString() ?? '',
      employeeName: map['employee_name']?.toString() ?? 'موبايل المحل',
      date: parsedDate,
      isOfflinePending: _parseBool(map['isOfflinePending']),
    );
  }
}
