import 'package:flutter/material.dart';
import '../models/app_options.dart';
import '../models/journal_item.dart';

/// نافذة تفاصيل وتعديل فاتورة دفتر اليومية.
Future<void> showJournalDetailsDialog({
  required BuildContext context,
  required JournalItem journal,
  required String currentEmployeeDeviceName,
  required ValueChanged<JournalItem> onUpdate,
  required ValueChanged<String> onDelete,
}) async {
  final clientNameCtrl = TextEditingController(text: journal.clientName);
  final jPaidCtrl =
      TextEditingController(text: journal.paidAmount.toStringAsFixed(0));
  final jNotesCtrl = TextEditingController(text: journal.notes);
  final empCtrl = TextEditingController(
    text: journal.employeeName.isNotEmpty
        ? journal.employeeName
        : currentEmployeeDeviceName,
  );

  final List<InvoiceProduct> editProducts = List.from(
    journal.products.map(
      (p) => InvoiceProduct(
        productName: p.productName,
        price: p.price,
        quantity: p.quantity,
      ),
    ),
  );

  final addEditProdName = TextEditingController();
  final addEditProdPrice = TextEditingController();
  final addEditProdQty = TextEditingController(text: '1');

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDState) {
        final double total = editProducts.fold(0.0, (sum, p) => sum + p.total);
        final double paid = double.tryParse(jPaidCtrl.text) ?? 0.0;
        double remaining = total - paid;
        if (remaining < 0) remaining = 0;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.receipt_long, color: kPrimaryColor),
                    SizedBox(width: 8),
                    Text(
                      'تفاصيل وتعديل الفاتورة',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kPrimaryColor,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete_sweep, color: Colors.red),
                  tooltip: 'حذف الفاتورة',
                  onPressed: () {
                    onDelete(journal.id);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('🗑️ تم حذف الفاتورة بنجاح'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  },
                ),
              ],
            ),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'التوقيت: ${journal.formattedDateTime}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.indigo.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'معرف: #${journal.id.substring(journal.id.length > 6 ? journal.id.length - 6 : 0)}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: kPrimaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: clientNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم العميل',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: empCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الموظف / الجهاز المسؤول',
                        prefixIcon: Icon(Icons.badge),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'إدارة منتجات الفاتورة:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: kPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: addEditProdName,
                                  decoration: const InputDecoration(
                                    labelText: 'اسم المنتج أو الخدمة',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: addEditProdPrice,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'السعر',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 1,
                                child: TextField(
                                  controller: addEditProdQty,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'الكمية',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle,
                                  color: kPrimaryColor,
                                  size: 28,
                                ),
                                onPressed: () {
                                  if (addEditProdName.text.trim().isEmpty ||
                                      addEditProdPrice.text.trim().isEmpty) {
                                    return;
                                  }
                                  final double pPrice =
                                      double.tryParse(addEditProdPrice.text) ??
                                          0.0;
                                  final int pQty =
                                      int.tryParse(addEditProdQty.text) ?? 1;
                                  setDState(() {
                                    editProducts.add(
                                      InvoiceProduct(
                                        productName:
                                            addEditProdName.text.trim(),
                                        price: pPrice,
                                        quantity: pQty,
                                      ),
                                    );
                                    addEditProdName.clear();
                                    addEditProdPrice.clear();
                                    addEditProdQty.text = '1';
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 100,
                            child: editProducts.isEmpty
                                ? const Center(
                                    child: Text(
                                      'لا توجد منتجات في الفاتورة',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: editProducts.length,
                                    itemBuilder: (context, index) {
                                      final ep = editProducts[index];
                                      return ListTile(
                                        dense: true,
                                        title: Text(
                                          '${ep.productName} (الكمية: ${ep.quantity})',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${ep.total.toStringAsFixed(0)} ج.م',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.teal,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete,
                                                color: Colors.red,
                                                size: 18,
                                              ),
                                              onPressed: () => setDState(
                                                () =>
                                                    editProducts.removeAt(index),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: jPaidCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'المبلغ المدفوع (ج.م)',
                        prefixIcon: Icon(Icons.payment),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setDState(() {}),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: jNotesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات الفاتورة',
                        prefixIcon: Icon(Icons.note),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الإجمالي: ${total.toStringAsFixed(0)} ج.م',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: kPrimaryColor,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'المدفوع: ${paid.toStringAsFixed(0)} ج.م',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'المتبقي: ${remaining.toStringAsFixed(0)} ج.م',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (clientNameCtrl.text.trim().isEmpty ||
                      editProducts.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('يرجى التأكد من اسم العميل والمنتجات!'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  String payStatus = 'مدفوع';
                  if (paid >= total) {
                    payStatus = 'مدفوع';
                  } else if (paid > 0) {
                    payStatus = 'جزئي';
                  } else {
                    payStatus = 'غير مدفوع';
                  }

                  journal.clientName = clientNameCtrl.text.trim();
                  journal.products = editProducts;
                  journal.totalPrice = total;
                  journal.paidAmount = paid;
                  journal.remainingAmount = remaining;
                  journal.paymentStatus = payStatus;
                  journal.notes = jNotesCtrl.text.trim();
                  journal.employeeName = empCtrl.text.trim().isNotEmpty
                      ? empCtrl.text.trim()
                      : currentEmployeeDeviceName;
                  journal.isOfflinePending = true;

                  onUpdate(journal);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('✅ تم حفظ وتحديث الفاتورة بنجاح ومزامنتها'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                child: const Text('حفظ التعديلات'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
