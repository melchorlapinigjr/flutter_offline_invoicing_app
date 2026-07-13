import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/business_profile_repository.dart';
import '../data/reminder_settings_repository.dart';
import '../models/business_profile.dart';
import '../models/reminder_settings.dart';
import '../services/notification_service.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _repository = BusinessProfileRepository();
  final _reminderSettingsRepository = ReminderSettingsRepository();
  final _formKey = GlobalKey<FormState>();

  bool _loading = true;
  int _id = 1;

  final _businessNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityStatePostcodeController = TextEditingController();
  final _countryController = TextEditingController();
  final _emailController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _bsbSwiftController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _wisePaypalController = TextEditingController();
  final _currencyController = TextEditingController();
  final _paymentTermsController = TextEditingController();

  ReminderFrequency _reminderFrequency = ReminderFrequency.none;
  DateTime _reminderDateTime = DateTime(2000, 1, 1, 9);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _repository.get();
    final reminderSettings = await _reminderSettingsRepository.get();
    _id = profile.id;
    _businessNameController.text = profile.businessName;
    _addressController.text = profile.address;
    _cityStatePostcodeController.text = profile.cityStatePostcode;
    _countryController.text = profile.country;
    _emailController.text = profile.email;
    _bankNameController.text = profile.bankName;
    _accountNameController.text = profile.accountName;
    _bsbSwiftController.text = profile.bsbSwift;
    _accountNumberController.text = profile.accountNumber;
    _wisePaypalController.text = profile.wisePaypal;
    _currencyController.text = profile.currency;
    _paymentTermsController.text = profile.paymentTermsDays.toString();
    _reminderFrequency = reminderSettings.frequency;
    _reminderDateTime = reminderSettings.dateTime;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final current = await _repository.get();
    final profile = BusinessProfile(
      id: _id,
      businessName: _businessNameController.text.trim(),
      address: _addressController.text.trim(),
      cityStatePostcode: _cityStatePostcodeController.text.trim(),
      country: _countryController.text.trim(),
      email: _emailController.text.trim(),
      bankName: _bankNameController.text.trim(),
      accountName: _accountNameController.text.trim(),
      bsbSwift: _bsbSwiftController.text.trim(),
      accountNumber: _accountNumberController.text.trim(),
      wisePaypal: _wisePaypalController.text.trim(),
      currency: _currencyController.text.trim().isEmpty ? 'USD' : _currencyController.text.trim(),
      paymentTermsDays: int.tryParse(_paymentTermsController.text.trim()) ?? 14,
      nextInvoiceNumber: current.nextInvoiceNumber,
    );
    await _repository.save(profile);

    final reminderSettings = ReminderSettings(frequency: _reminderFrequency, dateTime: _reminderDateTime);
    await _reminderSettingsRepository.save(reminderSettings);
    if (_reminderFrequency != ReminderFrequency.none) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enable notifications in system settings to receive invoice reminders')),
        );
      }
    }
    await NotificationService.instance.scheduleReminder(reminderSettings);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business profile saved')),
      );
    }
  }

  Future<void> _pickReminderDateTime() async {
    var baseDate = _reminderDateTime;
    if (_reminderFrequency != ReminderFrequency.daily) {
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: _reminderDateTime,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (pickedDate == null) return;
      baseDate = pickedDate;
    }
    if (!mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderDateTime.hour, minute: _reminderDateTime.minute),
    );
    if (pickedTime == null) return;
    setState(() {
      _reminderDateTime = DateTime(baseDate.year, baseDate.month, baseDate.day, pickedTime.hour, pickedTime.minute);
    });
  }

  String get _reminderTileTitle => switch (_reminderFrequency) {
        ReminderFrequency.daily => 'Reminder time',
        ReminderFrequency.weekly => 'Reminder day & time',
        ReminderFrequency.monthly => 'Reminder date & time',
        ReminderFrequency.none => '',
      };

  String get _reminderSubtitle {
    final time = TimeOfDay(hour: _reminderDateTime.hour, minute: _reminderDateTime.minute).format(context);
    return switch (_reminderFrequency) {
      ReminderFrequency.daily => time,
      ReminderFrequency.weekly => '${DateFormat('EEEE').format(_reminderDateTime)} at $time',
      ReminderFrequency.monthly => 'Day ${_reminderDateTime.day} at $time',
      ReminderFrequency.none => '',
    };
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _addressController.dispose();
    _cityStatePostcodeController.dispose();
    _countryController.dispose();
    _emailController.dispose();
    _bankNameController.dispose();
    _accountNameController.dispose();
    _bsbSwiftController.dispose();
    _accountNumberController.dispose();
    _wisePaypalController.dispose();
    _currencyController.dispose();
    _paymentTermsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Business Profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('Business Details'),
            _textField(_businessNameController, 'Business Name', required: true),
            _textField(_addressController, 'Address'),
            _textField(_cityStatePostcodeController, 'City, State, Postcode'),
            _textField(_countryController, 'Country'),
            _textField(_emailController, 'Email'),
            const SizedBox(height: 24),
            _sectionTitle('Payment Details'),
            _textField(_bankNameController, 'Bank Name'),
            _textField(_accountNameController, 'Account Name'),
            _textField(_bsbSwiftController, 'BSB / SWIFT'),
            _textField(_accountNumberController, 'Account Number'),
            _textField(_wisePaypalController, 'Wise / PayPal (if applicable)'),
            const SizedBox(height: 24),
            _sectionTitle('Invoice Defaults'),
            _textField(_currencyController, 'Currency (e.g. USD)', required: true),
            _textField(
              _paymentTermsController,
              'Default Payment Terms (days)',
              keyboardType: const TextInputType.numberWithOptions(),
              required: true,
            ),
            const SizedBox(height: 24),
            _sectionTitle('Invoice Reminders'),
            DropdownButtonFormField<ReminderFrequency>(
              value: _reminderFrequency,
              decoration: const InputDecoration(
                labelText: 'Remind me to create an invoice',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: ReminderFrequency.none, child: Text('None')),
                DropdownMenuItem(value: ReminderFrequency.daily, child: Text('Daily')),
                DropdownMenuItem(value: ReminderFrequency.weekly, child: Text('Weekly')),
                DropdownMenuItem(value: ReminderFrequency.monthly, child: Text('Monthly')),
              ],
              onChanged: (value) => setState(() => _reminderFrequency = value ?? ReminderFrequency.none),
            ),
            if (_reminderFrequency != ReminderFrequency.none) ...[
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_reminderTileTitle),
                subtitle: Text(_reminderSubtitle),
                trailing: const Icon(Icons.access_time),
                onTap: _pickReminderDateTime,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        validator: required
            ? (value) => (value == null || value.trim().isEmpty) ? '$label is required' : null
            : null,
      ),
    );
  }
}
