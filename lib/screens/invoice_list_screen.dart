import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/client_repository.dart';
import '../data/invoice_repository.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../services/invoice_pdf_service.dart';
import 'invoice_edit_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final _invoiceRepository = InvoiceRepository();
  final _clientRepository = ClientRepository();
  final _dateFormat = DateFormat('dd MMM yyyy');
  final _amountFormat = NumberFormat('#,##0.00');

  late Future<_InvoiceListData> _dataFuture;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _dataFuture = _loadData();
  }

  Future<_InvoiceListData> _loadData() async {
    final invoices = await _invoiceRepository.getAll();
    final clients = await _clientRepository.getAll();
    final clientsById = {for (final client in clients) client.id: client};
    return _InvoiceListData(invoices: invoices, clientsById: clientsById);
  }

  Future<void> _openEditor([Invoice? invoice]) async {
    Invoice? full = invoice;
    if (invoice != null) {
      full = await _invoiceRepository.getById(invoice.id!);
    }
    if (!mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => InvoiceEditScreen(invoice: full)),
    );
    if (changed == true) setState(_refresh);
  }

  Future<void> _delete(Invoice invoice) async {
    await _invoiceRepository.delete(invoice.id!);
    setState(_refresh);
  }

  Future<void> _sharePdf(Invoice invoice, Client? client) async {
    final full = await _invoiceRepository.getById(invoice.id!);
    if (full == null || client == null) return;
    await InvoicePdfService().shareInvoice(full, client);
  }

  Future<void> _downloadPdf(Invoice invoice, Client? client) async {
    final full = await _invoiceRepository.getById(invoice.id!);
    if (full == null || client == null) return;
    final pdfService = InvoicePdfService();
    final file = await pdfService.savePdf(full, client);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved to ${file.path}'),
        action: pdfService.canOpenContainingFolder
            ? SnackBarAction(label: 'Open Folder', onPressed: () => pdfService.openContainingFolder(file))
            : null,
      ),
    );
  }

  Future<void> _duplicate(Invoice invoice) async {
    final full = await _invoiceRepository.getById(invoice.id!);
    if (full == null) return;
    if (!mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => InvoiceEditScreen(duplicateFrom: full)),
    );
    if (changed == true) setState(_refresh);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invoices')),
      body: FutureBuilder<_InvoiceListData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          if (data.invoices.isEmpty) {
            return const Center(child: Text('No invoices yet. Tap + to create one.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: data.invoices.length,
            itemBuilder: (context, index) {
              final invoice = data.invoices[index];
              final client = data.clientsById[invoice.clientId];
              final isOverdue = invoice.dueDate.isBefore(DateTime.now());
              final colorScheme = Theme.of(context).colorScheme;
              final accentColor = isOverdue ? colorScheme.error : colorScheme.primary;

              return Dismissible(
                key: ValueKey(invoice.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colorScheme.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Icon(Icons.delete, color: colorScheme.onError),
                ),
                onDismissed: (_) => _delete(invoice),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  color: colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openEditor(invoice),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 6, color: accentColor),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          invoice.invoiceNumber,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          client?.name ?? 'Unknown client',
                                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${_dateFormat.format(invoice.invoiceDate)} · Due ${_dateFormat.format(invoice.dueDate)}',
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                color: isOverdue ? colorScheme.error : colorScheme.onSurfaceVariant,
                                                fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${invoice.currency} ${_amountFormat.format(invoice.totalDue)}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      PopupMenuButton<_RowAction>(
                                        icon: const Icon(Icons.more_vert),
                                        onSelected: (action) => switch (action) {
                                          _RowAction.share => _sharePdf(invoice, client),
                                          _RowAction.download => _downloadPdf(invoice, client),
                                          _RowAction.duplicate => _duplicate(invoice),
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(value: _RowAction.share, child: Text('Share PDF')),
                                          PopupMenuItem(value: _RowAction.download, child: Text('Download PDF')),
                                          PopupMenuItem(value: _RowAction.duplicate, child: Text('Duplicate')),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'invoice_list_fab',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _InvoiceListData {
  _InvoiceListData({required this.invoices, required this.clientsById});

  final List<Invoice> invoices;
  final Map<int?, Client> clientsById;
}

enum _RowAction { share, download, duplicate }
