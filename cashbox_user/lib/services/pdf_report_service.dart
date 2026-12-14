import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/customer_model.dart';
import '../models/transaction_model.dart';

class PdfReportService {
  static Future<pw.ThemeData> _banglaTheme() async {
    final regular = await PdfGoogleFonts.hindSiliguriRegular();
    final bold = await PdfGoogleFonts.hindSiliguriBold();
    return pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static Future<void> shareCustomerStatement({
    required String shopName,
    String shopPhone = '',
    required CustomerModel customer,
    required List<TransactionModel> transactions,
  }) async {
    final theme = await _banglaTheme();
    final doc = pw.Document(theme: theme);
    final dfRow = DateFormat('dd MMMM yyyy | hh:mm a');
    final dfShort = DateFormat('dd MMM yyyy');

    final teal = PdfColor.fromHex('#0F766E');
    final gold = PdfColor.fromHex('#F59E0B');
    final green = PdfColor.fromHex('#15803D');
    final red = PdfColor.fromHex('#DC2626');
    final greenBg = PdfColor.fromHex('#ECFDF5');
    final redBg = PdfColor.fromHex('#FEF2F2');
    final borderGrey = PdfColor.fromHex('#E2E8F0');
    final textMuted = PdfColor.fromHex('#475569');

    final asc = transactions.reversed.toList();
    double running = 0;
    double sumGot = 0;
    double sumGave = 0;
    final rows = <Map<String, dynamic>>[];

    for (final tx in asc) {
      final isGive = tx.category == 'due_give';
      if (isGive) {
        sumGave += tx.amount;
        running += tx.amount;
      } else {
        sumGot += tx.amount;
        running -= tx.amount;
      }
      rows.add({'tx': tx, 'running': running});
    }

    final isRec = customer.balance > 0;
    final isPay = customer.balance < 0;
    final netLabel = isRec
        ? 'সর্বমোট পাবোঃ'
        : isPay
            ? 'সর্বমোট দিবোঃ'
            : 'সর্বমোট পরিশোধিতঃ';
    final netColor = isRec ? red : (isPay ? green : teal);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          // Brand Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Container(
                width: 26,
                height: 26,
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  color: teal,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'CB',
                  style: pw.TextStyle(
                    color: gold,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                'CashBox (ক্যাশবক্স)',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: teal,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Divider(color: borderGrey),
          pw.SizedBox(height: 10),

          // Shop & Customer 2-column Metadata
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(shopName,
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  if (shopPhone.isNotEmpty)
                    pw.Text(shopPhone, style: pw.TextStyle(fontSize: 11, color: textMuted)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    '${customer.name} (${customer.typeLabelBn})',
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                  ),
                  if (customer.phone.isNotEmpty)
                    pw.Text(customer.phone, style: pw.TextStyle(fontSize: 11, color: textMuted)),
                  pw.Text(dfShort.format(DateTime.now()),
                      style: pw.TextStyle(fontSize: 10, color: textMuted)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),

          // Net Summary & Due Date
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(netLabel, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              pw.Text(
                '${customer.balance.abs().toStringAsFixed(0)} ৳',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 13,
                  color: netColor,
                ),
              ),
            ],
          ),
          if (customer.dueDate != null) ...[
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('বাকী পরিশোধের তারিখঃ', style: pw.TextStyle(fontSize: 11, color: textMuted)),
                pw.Text(dfShort.format(customer.dueDate!),
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ],
          pw.SizedBox(height: 14),

          // 4-Column Table Header
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F8FAFC'),
              border: pw.Border(
                top: pw.BorderSide(color: borderGrey),
                bottom: pw.BorderSide(color: borderGrey),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text('বাকির ইতিহাস',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('নিয়েছি',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 11, color: green)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('দিয়েছি',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 11, color: red)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text('ব্যালেন্স',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                ),
              ],
            ),
          ),

          // Ledger Rows
          ...rows.map((r) {
            final tx = r['tx'] as TransactionModel;
            final run = r['running'] as double;
            final isGive = tx.category == 'due_give';
            return pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: borderGrey, width: 0.6)),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 4,
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(dfRow.format(tx.createdAt),
                              style: const pw.TextStyle(fontSize: 10)),
                          if (tx.note.isNotEmpty)
                            pw.Text('নোট: ${tx.note}',
                                style: pw.TextStyle(fontSize: 9.5, color: textMuted)),
                        ],
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Container(
                      color: greenBg,
                      padding: const pw.EdgeInsets.symmetric(vertical: 10),
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        !isGive ? '${tx.amount.toStringAsFixed(0)} ৳' : '',
                        style: pw.TextStyle(
                            color: green, fontWeight: pw.FontWeight.bold, fontSize: 10.5),
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Container(
                      color: redBg,
                      padding: const pw.EdgeInsets.symmetric(vertical: 10),
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        isGive ? '${tx.amount.toStringAsFixed(0)} ৳' : '',
                        style: pw.TextStyle(
                            color: red, fontWeight: pw.FontWeight.bold, fontSize: 10.5),
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8),
                      child: pw.Text(
                        '${run.abs().toStringAsFixed(0)} ৳',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10.5),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Total Footer Row
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: teal, width: 1.2)),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text('মোটঃ',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    '${sumGot.toStringAsFixed(0)} ৳',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 11, color: green),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    '${sumGave.toStringAsFixed(0)} ৳',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 11, color: red),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    '${(sumGave - sumGot).abs().toStringAsFixed(0)} ৳',
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 11, color: netColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  static Future<void> shareShopSummary({
    required String shopName,
    required List<CustomerModel> customers,
    required List<TransactionModel> transactions,
  }) async {
    final theme = await _banglaTheme();
    final doc = pw.Document(theme: theme);
    final teal = PdfColor.fromHex('#0F766E');
    final gold = PdfColor.fromHex('#F59E0B');

    final receivable = customers
        .where((c) => c.balance > 0)
        .fold<double>(0, (s, c) => s + c.balance);
    final payable = customers
        .where((c) => c.balance < 0)
        .fold<double>(0, (s, c) => s + c.balance.abs());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: teal,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '$shopName — বাকির খাতা রিপোর্ট',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'CashBox (ক্যাশবক্স)',
                      style: pw.TextStyle(color: gold, fontSize: 11),
                    ),
                  ],
                ),
                pw.Text(
                  DateFormat('dd MMM yyyy').format(DateTime.now()),
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('মোট পাবো: ${receivable.toStringAsFixed(0)} ৳',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              pw.Text('মোট দিবো: ${payable.toStringAsFixed(0)} ৳',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: teal),
            headers: ['নাম', 'ধরন', 'মোবাইল', 'অবস্থা', 'টাকা (৳)'],
            data: customers
                .map((c) => [
                      c.name,
                      c.typeLabelBn,
                      c.phone.isEmpty ? '-' : c.phone,
                      c.balance > 0 ? 'পাবো' : (c.balance < 0 ? 'দিবো' : 'পরিশোধিত'),
                      c.balance.abs().toStringAsFixed(0),
                    ])
                .toList(),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }
}
