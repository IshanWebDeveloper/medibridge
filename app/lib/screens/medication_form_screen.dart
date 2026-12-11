import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/medication.dart';
import '../providers/medication_provider.dart';
import '../utils/validators.dart';
import '../widgets/app_bar_title.dart';
import '../widgets/time_chips_field.dart';

/// One screen for add (id == null) and edit (id given). [prefill] fills
/// in a new medicine from a translated visit; the user still adds the times.
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({super.key, this.id, this.prefill});

  final String? id;
  final Medication? prefill;

  @override
  ConsumerState<MedicationFormScreen> createState() =>
      _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _purpose = TextEditingController();
  final _dose = TextEditingController();
  final _amount = TextEditingController();
  final _instructions = TextEditingController();
  List<String> _times = [];
  Medication? _existing;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    final meds = ref.read(medicationsProvider).value ?? [];
    _existing = meds.where((m) => m.id == widget.id).firstOrNull;
    final med = _existing ?? widget.prefill;
    if (med != null) {
      _name.text = med.name;
      _purpose.text = med.purpose;
      _dose.text = med.dose;
      _amount.text = med.amount;
      _instructions.text = med.instructions;
      _times = med.times;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _purpose.dispose();
    _dose.dispose();
    _amount.dispose();
    _instructions.dispose();
    super.dispose();
  }

  void _save() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();

    final existing = _existing;
    final med = Medication(
      id: existing?.id ?? '',
      name: _name.text.trim(),
      purpose: _purpose.text.trim(),
      dose: _dose.text.trim(),
      amount: _amount.text.trim(),
      instructions: _instructions.text.trim(),
      times: _times,
      startDate: existing?.startDate ?? DateUtils.dateOnly(DateTime.now()),
      visitId: existing?.visitId ?? widget.prefill?.visitId,
      confirmed: existing?.confirmed ?? true,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    ref.read(medicationActionsProvider.notifier).save(med);
    context.pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this medicine?'),
        content: const Text('Its reminders will stop.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    ref.read(medicationActionsProvider.notifier).delete(widget.id!);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This medicine no longer exists.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(
          icon: Icons.medication_outlined,
          text: _isEdit ? 'Edit medicine' : 'Add medicine',
        ),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(
                  _name,
                  'Name *',
                  hint: 'Metformin',
                  validator: (value) =>
                      validateRequired(value, 'the medicine name'),
                ),
                _field(_purpose, "What it's for", hint: 'Blood sugar'),
                _field(
                  _dose,
                  'Dose *',
                  hint: '500 mg',
                  validator: (value) => validateRequired(value, 'the dose'),
                ),
                _field(_amount, 'Amount per dose', hint: '1 tablet'),
                _field(_instructions, 'How to take it', hint: 'After meals'),
                TimeChipsField(
                  initialValue: _times,
                  onSaved: (times) => _times = times ?? [],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        validator: validator,
      ),
    );
  }
}
