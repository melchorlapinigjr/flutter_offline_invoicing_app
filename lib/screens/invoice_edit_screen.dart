import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/business_profile_repository.dart';
import '../data/client_repository.dart';
import '../data/invoice_repository.dart';
import '../models/business_profile.dart';
import '../models/client.dart';
import '../models/invoice.dart';
import '../models/line_item.dart';
import 'client_edit_screen.dart';

class _LineItemFormRow {
  static final _amountFormat = NumberFormat('#,##0.00');

  _LineItemFormRow({String description = '', double qty = 1, double amount = 0})
      : descriptionController = TextEditingController(text: description),
        qtyController = TextEditingController(text: qty == 0 ? '' : qty.toString()),
        amountController = TextEditingController(text: amount == 0 ? '' : _amountFormat.format(amount));

  final TextEditingController descriptionController;
  final TextEditingController qtyController;
  final TextEditingController amountController;

  double get qty => double.tryParse(qtyController.text.trim().replaceAll(',', '')) ?? 0;
  double get amount => double.tryParse(amountController.text.trim().replaceAll(',', '')) ?? 0;
  double get total => qty * amount;

  void dispose() {
    descriptionController.dispose();
    qtyController.dispose();
    amountController.dispose();
  }
}

class InvoiceEditScreen extends StatefulWidget {
  const InvoiceEditScreen({super.key, this.invoice, this.duplicateFrom});

  final Invoice? invoice;

  /// When set (and [invoice] is null), pre-fills a new invoice with this
  /// invoice's client, line items, and settings, but a fresh invoice number
  /// and today's date instead of the original's.
  final Invoice? duplicateFrom;

  @override
  State<InvoiceEditScreen> createState() => _InvoiceEditScreenState();
}

class _InvoiceEditScreenState extends State<InvoiceEditScreen> {
  final _businessProfileRepository = BusinessProfileRepository();
  final _clientRepository = ClientRepository();
  final _invoiceRepository = InvoiceRepository();
  final _formKey = GlobalKey<FormState>();
  final _dateFormat = DateFormat('dd MMMM yyyy');
  final _amountFormat = NumberFormat('#,##0.00');

  bool _loading = true;
  BusinessProfile? _profile;
  List<Client> _clients = [];

  late final TextEditingController _invoiceNumberController;
  DateTime _invoiceDate = DateTime.now();
  late final TextEditingController _paymentTermsController;
  int? _selectedClientId;
  bool _isPerHour = false;
  final List<_LineItemFormRow> _lineItems = [];

  bool get _isEditing => widget.invoice != null;

  @override
  void initState() {
    super.initState();
    _paymentTermsController = TextEditingController();
    _invoiceNumberController = TextEditingController();
    _load();
  }

  Future<void> _load() async {
    final profile = await _businessProfileRepository.get();
    final clients = await _clientRepository.getAll();

    if (widget.invoice != null) {
      final invoice = widget.invoice!;
      _invoiceNumberController.text = invoice.invoiceNumber;
      _invoiceDate = invoice.invoiceDate;
      _paymentTermsController.text = invoice.paymentTermsDays.toString();
      _selectedClientId = invoice.clientId;
      _isPerHour = invoice.isPerHour;
      for (final item in invoice.lineItems) {
        _lineItems.add(_LineItemFormRow(description: item.description, qty: item.qty, amount: item.amount));
      }
    } else if (widget.duplicateFrom != null) {
      final source = widget.duplicateFrom!;
      _invoiceNumberController.text = _incrementInvoiceNumber(source.invoiceNumber);
      _paymentTermsController.text = source.paymentTermsDays.toString();
      _selectedClientId = source.clientId;
      _isPerHour = source.isPerHour;
      for (final item in source.lineItems) {
        _lineItems.add(_LineItemFormRow(description: item.description, qty: item.qty, amount: item.amount));
      }
    } else {
      _invoiceNumberController.text = await _businessProfileRepository.reserveNextInvoiceNumber();
      _paymentTermsController.text = profile.paymentTermsDays.toString();
      _lineItems.add(_LineItemFormRow());
    }

    setState(() {
      _profile = profile;
      _clients = clients;
      _loading = false;
    });
  }

  /// Returns [invoiceNumber] with its trailing numeric portion incremented by one,
  /// preserving any prefix and zero-padding (e.g. "INV-0007" -> "INV-0008").
  String _incrementInvoiceNumber(String invoiceNumber) {
    final match = RegExp(r'(\d+)(\D*)$').firstMatch(invoiceNumber);
    if (match == null) return invoiceNumber;
    final digits = match.group(1)!;
    final suffix = match.group(2)!;
    final prefix = invoiceNumber.substring(0, match.start);
    final next = (int.parse(digits) + 1).toString().padLeft(digits.length, '0');
    return '$prefix$next$suffix';
  }

  int get _paymentTermsDays => int.tryParse(_paymentTermsController.text.trim()) ?? 14;

  DateTime get _dueDate => _invoiceDate.add(Duration(days: _paymentTermsDays));

  double _lineTotal(_LineItemFormRow row) => _isPerHour ? row.total : row.amount;

  double get _totalDue => _lineItems.fold(0, (sum, item) => sum + _lineTotal(item));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _invoiceDate = picked);
  }

  Future<void> _addClient() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ClientEditScreen()),
    );
    if (changed == true) {
      final clients = await _clientRepository.getAll();
      setState(() {
        _clients = clients;
        _selectedClientId = clients.last.id;
      });
    }
  }

  void _addLineItem() {
    setState(() => _lineItems.add(_LineItemFormRow()));
  }

  void _removeLineItem(int index) {
    setState(() => _lineItems.removeAt(index).dispose());
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a client')),
      );
      return;
    }
    final invoiceNumber = _invoiceNumberController.text.trim();
    final numberTaken = await _invoiceRepository.isInvoiceNumberTaken(
      invoiceNumber,
      excludingId: widget.invoice?.id,
    );
    if (numberTaken) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoice number "$invoiceNumber" is already in use')),
        );
      }
      return;
    }
    final profile = _profile!;
    final lineItems = _lineItems
        .where((row) => row.descriptionController.text.trim().isNotEmpty)
        .map((row) => LineItem(
              description: row.descriptionController.text.trim(),
              qty: row.qty,
              amount: row.amount,
            ))
        .toList();

    final invoice = Invoice(
      id: widget.invoice?.id,
      invoiceNumber: invoiceNumber,
      invoiceDate: _invoiceDate,
      paymentTermsDays: _paymentTermsDays,
      clientId: _selectedClientId!,
      currency: profile.currency,
      bankName: profile.bankName,
      accountName: profile.accountName,
      bsbSwift: profile.bsbSwift,
      accountNumber: profile.accountNumber,
      wisePaypal: profile.wisePaypal,
      isPerHour: _isPerHour,
      isPaid: widget.invoice?.isPaid ?? false,
      lineItems: lineItems,
    );

    if (_isEditing) {
      await _invoiceRepository.update(invoice);
    } else {
      await _invoiceRepository.create(invoice);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _paymentTermsController.dispose();
    _invoiceNumberController.dispose();
    for (final row in _lineItems) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Invoice' : 'New Invoice')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _invoiceNumberController,
              decoration: const InputDecoration(labelText: 'Invoice Number', border: OutlineInputBorder()),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Invoice Date'),
              subtitle: Text(_dateFormat.format(_invoiceDate)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            TextFormField(
              controller: _paymentTermsController,
              keyboardType: const TextInputType.numberWithOptions(),
              decoration: const InputDecoration(labelText: 'Payment Terms (days)', border: OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Due Date'),
              subtitle: Text(_dateFormat.format(_dueDate)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _selectedClientId,
                    decoration: const InputDecoration(labelText: 'Bill To (Client)', border: OutlineInputBorder()),
                    items: _clients
                        .map((client) => DropdownMenuItem(value: client.id, child: Text(client.name)))
                        .toList(),
                    onChanged: (value) => setState(() => _selectedClientId = value),
                  ),
                ),
                IconButton(onPressed: _addClient, icon: const Icon(Icons.person_add)),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bill by hour'),
              subtitle: Text(_isPerHour ? 'Line items are billed in hours' : 'Line items are billed by quantity'),
              value: _isPerHour,
              onChanged: (value) => setState(() => _isPerHour = value),
            ),
            const SizedBox(height: 16),
            Text('Invoice Details', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._lineItems.asMap().entries.map((entry) => _buildLineItemRow(entry.key, entry.value)),
            TextButton.icon(
              onPressed: _addLineItem,
              icon: const Icon(Icons.add),
              label: const Text('Add line item'),
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Due', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '${_profile!.currency} ${_amountFormat.format(_totalDue)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save Invoice')),
          ],
        ),
      ),
    );
  }

  Widget _buildLineItemRow(int index, _LineItemFormRow row) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: TextFormField(
              controller: row.descriptionController,
              decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: row.qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _isPerHour ? 'Hours' : 'Qty / Hours',
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: row.amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _isPerHour ? 'Amount (${_profile!.currency})' : 'Invoice Amount (${_profile!.currency})',
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          IconButton(
            onPressed: _lineItems.length > 1 ? () => _removeLineItem(index) : null,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}
