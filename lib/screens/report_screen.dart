import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/invoice_repository.dart';
import '../models/invoice.dart';
import '../models/invoice_summary.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _invoiceRepository = InvoiceRepository();
  final _amountFormat = NumberFormat('#,##0.00');

  late Future<List<Invoice>> _invoicesFuture;

  @override
  void initState() {
    super.initState();
    _invoicesFuture = _invoiceRepository.getAll();
  }

  Future<void> _refresh() async {
    setState(() {
      _invoicesFuture = _invoiceRepository.getAll();
    });
  }

  Color _statusColor(InvoiceStatus status) {
    final colorScheme = Theme.of(context).colorScheme;
    return switch (status) {
      InvoiceStatus.paid => Colors.green,
      InvoiceStatus.overdue => colorScheme.error,
      InvoiceStatus.outstanding => colorScheme.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Invoice>>(
          future: _invoicesFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final invoices = snapshot.data!;
            if (invoices.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No invoices yet.')),
                ],
              );
            }

            final summary = InvoiceSummary.from(invoices, DateTime.now());
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                for (final currency in summary.currencies)
                  _buildCurrencySection(summary, currency),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCurrencySection(InvoiceSummary summary, String currency) {
    final data = summary.forCurrency(currency);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              currency,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _summaryTile(
                  'Outstanding',
                  data.outstanding,
                  currency,
                  InvoiceStatus.outstanding,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryTile(
                  'Overdue',
                  data.overdue,
                  currency,
                  InvoiceStatus.overdue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryTile(
                  'Paid',
                  data.paid,
                  currency,
                  InvoiceStatus.paid,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryTile(String label, Bucket bucket, String currency, InvoiceStatus status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label · ${bucket.count}',
            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '$currency ${_amountFormat.format(bucket.total)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
