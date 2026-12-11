import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/visit.dart';
import '../providers/visit_provider.dart';
import '../utils/validators.dart';
import '../widgets/app_bar_title.dart';
import '../widgets/date_field.dart';

/// Add a visit by hand (no photo, status "manual") or edit a visit's details.
class VisitFormScreen extends ConsumerStatefulWidget {
  const VisitFormScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState extends ConsumerState<VisitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _doctor = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _visitDate = DateUtils.dateOnly(DateTime.now());
  String _kind = 'prescription';
  Visit? _existing;

  bool get _isEdit => widget.id != null;

  static const _kinds = {
    'prescription': 'Prescription',
    'lab': 'Lab report',
    'other': 'Other',
  };

  @override
  void initState() {
    super.initState();
    final visits = ref.read(visitsProvider).value ?? [];
    _existing = visits.where((v) => v.id == widget.id).firstOrNull;
    final visit = _existing;
    if (visit != null) {
      _title.text = visit.title;
      _doctor.text = visit.doctorName;
      _notes.text = visit.notes;
      _visitDate = visit.visitDate;
      _kind = visit.kind;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _doctor.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();

    final old = _existing;
    final visit = Visit(
      id: old?.id ?? '',
      title: _title.text.trim(),
      doctorName: _doctor.text.trim(),
      visitDate: _visitDate!,
      kind: _kind,
      notes: _notes.text.trim(),
      source: old?.source ?? 'manual',
      // Filling in a failed visit by hand makes it "Typed in".
      status: old?.status == 'failed' ? 'manual' : old?.status ?? 'manual',
      localPath: old?.localPath,
      summary: old?.summary ?? '',
      watchFor: old?.watchFor ?? [],
      questions: old?.questions ?? [],
      medicines: old?.medicines ?? [],
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    ref.read(visitActionsProvider.notifier).save(visit);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This visit no longer exists.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(
          icon: Icons.description_outlined,
          text: _isEdit ? 'Edit visit' : 'New visit',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    hintText: 'Diabetes check-up',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => validateRequired(value, 'a title'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _doctor,
                  decoration: const InputDecoration(
                    labelText: 'Doctor',
                    hintText: 'Dr Perera',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),
                DateField(
                  label: 'Visit date *',
                  initialValue: _visitDate,
                  onSaved: (value) => _visitDate = value,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in _kinds.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: _kind == entry.key,
                        onSelected: (_) => setState(() => _kind = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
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
}
