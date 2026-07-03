import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/business_profile_repository.dart';
import '../models/business_profile.dart';
import '../models/client.dart';
import '../models/invoice.dart';

class InvoicePdfService {
  final _businessProfileRepository = BusinessProfileRepository();
  final _dateFormat = DateFormat('dd MMMM yyyy');

  Future<pw.Document> buildPdf(Invoice invoice, Client client) async {
    final profile = await _businessProfileRepository.get();
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildHeader(invoice, profile),
            pw.SizedBox(height: 24),
            _buildBillTo(client),
            pw.SizedBox(height: 24),
            _buildLineItemsTable(invoice),
            if (invoice.totalDue != 0) ...[
              pw.SizedBox(height: 16),
              _buildTotal(invoice),
            ],
            pw.SizedBox(height: 32),
            _buildPaymentDetails(invoice),
          ],
        ),
      ),
    );

    return doc;
  }

  Future<void> shareInvoice(Invoice invoice, Client client) async {
    final doc = await buildPdf(invoice, client);
    final fileName = await _buildFileName(invoice);
    await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
  }

  /// Saves the invoice PDF to a location the user can browse to outside the
  /// share sheet: the real Downloads folder on macOS, or an app-accessible
  /// external folder on Android (public Downloads needs MediaStore/extra
  /// permissions, out of scope for this offline-only app).
  Future<File> savePdf(Invoice invoice, Client client) async {
    final doc = await buildPdf(invoice, client);
    final bytes = await doc.save();

    Directory? directory;
    if (Platform.isMacOS) {
      directory = await getDownloadsDirectory();
    } else if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory();
    }
    directory ??= await getApplicationDocumentsDirectory();

    final fileName = await _buildFileName(invoice);
    final file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<String> _buildFileName(Invoice invoice) async {
    final profile = await _businessProfileRepository.get();
    final businessName = profile.businessName.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (businessName.isEmpty) return '${invoice.invoiceNumber}.pdf';
    return '$businessName - ${invoice.invoiceNumber}.pdf';
  }

  /// Reveals [file] in the platform file browser. Only macOS has a reliable,
  /// dependency-free way to do this (`open -R`); Android has no equivalent
  /// without extra plugins/permissions, so callers should check
  /// [canOpenContainingFolder] before offering this action.
  bool get canOpenContainingFolder => Platform.isMacOS;

  Future<void> openContainingFolder(File file) async {
    if (!Platform.isMacOS) return;
    await Process.run('open', ['-R', file.path]);
  }

  Future<void> printInvoice(Invoice invoice, Client client) async {
    final doc = await buildPdf(invoice, client);
    await Printing.layoutPdf(onLayout: (_) => doc.save());
  }

  pw.Widget _buildHeader(Invoice invoice, BusinessProfile profile) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(profile.businessName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              if (profile.address.isNotEmpty) pw.Text(profile.address),
              if (profile.cityStatePostcode.isNotEmpty) pw.Text(profile.cityStatePostcode),
              if (profile.country.isNotEmpty) pw.Text(profile.country),
              if (profile.email.isNotEmpty) pw.Text('Email: ${profile.email}'),
            ],
          ),
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('INVOICE', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Invoice Number: ${invoice.invoiceNumber}'),
            pw.Text('Invoice Date: ${_dateFormat.format(invoice.invoiceDate)}'),
            pw.Text(
              'Due Date: ${_dateFormat.format(invoice.dueDate)} (${invoice.paymentTermsDays} Days)',
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildBillTo(Client client) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Bill To', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text(client.name),
        if (client.companyName.isNotEmpty) pw.Text(client.companyName),
        if (client.address.isNotEmpty) pw.Text(client.address),
        if (client.cityState.isNotEmpty || client.country.isNotEmpty)
          pw.Text([client.cityState, client.country].where((s) => s.isNotEmpty).join(', ')),
      ],
    );
  }

  pw.Widget _buildLineItemsTable(Invoice invoice) {
    final showAmounts = invoice.totalDue != 0;
    final qtyLabel = invoice.isPerHour ? 'Hours' : 'Qty / Hours';

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      columnWidths: showAmounts
          ? const {
              0: pw.FlexColumnWidth(5),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(2),
            }
          : const {
              0: pw.FlexColumnWidth(5),
              1: pw.FlexColumnWidth(2),
            },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _cell('Description', bold: true),
            _cell(qtyLabel, bold: true),
            if (showAmounts) ...[
              _cell('Amount (${invoice.currency})', bold: true),
              _cell('Total', bold: true),
            ],
          ],
        ),
        for (final item in invoice.lineItems)
          pw.TableRow(
            children: [
              _cell(item.description),
              _cell(item.qty.toStringAsFixed(item.qty == item.qty.roundToDouble() ? 0 : 2)),
              if (showAmounts) ...[
                _cell(item.amount.toStringAsFixed(2)),
                _cell(item.total.toStringAsFixed(2)),
              ],
            ],
          ),
      ],
    );
  }

  pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
    );
  }

  pw.Widget _buildTotal(Invoice invoice) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Text('Total Due: ', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.Text(
          '${invoice.currency} ${invoice.totalDue.toStringAsFixed(2)}',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  pw.Widget _buildPaymentDetails(Invoice invoice) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Payment Details', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        if (invoice.bankName.isNotEmpty) pw.Text('Bank Name: ${invoice.bankName}'),
        if (invoice.accountName.isNotEmpty) pw.Text('Account Name: ${invoice.accountName}'),
        if (invoice.bsbSwift.isNotEmpty) pw.Text('BSB / SWIFT: ${invoice.bsbSwift}'),
        if (invoice.accountNumber.isNotEmpty) pw.Text('Account Number: ${invoice.accountNumber}'),
        if (invoice.wisePaypal.isNotEmpty) pw.Text('Wise / PayPal: ${invoice.wisePaypal}'),
        pw.Text('Currency: ${invoice.currency}'),
      ],
    );
  }
}
