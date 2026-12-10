import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/appointment.dart';
import '../models/visit.dart';
import '../providers/appointment_provider.dart';
import '../utils/validators.dart';
import '../widgets/app_bar_title.dart';
import '../widgets/date_field.dart';

/// One screen for add and edit.
class AppointmentFormScreen extends ConsumerStatefulWidget {
  const AppointmentFormScreen({super.key, this.id, this.fromVisit});

  final String? id;
  final Visit? fromVisit;

  @override
  ConsumerState<AppointmentFormScreen> createState() =>
      _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends ConsumerState<AppointmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _doctor = TextEditingController();
  final _place = TextEditingController();
  final _notes = TextEditingController();
  final _newQuestion = TextEditingController();
  DateTime? _dateTime;
  final List<Question> _questions = [];
  Appointment? _existing;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    final all = ref.read(appointmentsProvider).value ?? [];
    _existing = all.where((a) => a.id == widget.id).firstOrNull;
    final appointment = _existing;
    final visit = widget.fromVisit;
    if (appointment != null) {
      _dateTime = appointment.dateTime;
      _doctor.text = appointment.doctorName;
      _place.text = appointment.place;
      _notes.text = appointment.notes;
      _questions.addAll(appointment.questions);
    } else if (visit != null) {
      _doctor.text = visit.doctorName;
      for (final text in visit.questions) {
        _questions.add(Question(text: text, asked: false));
      }
    }
  }

  @override
  void dispose() {
    _doctor.dispose();
    _place.dispose();
    _notes.dispose();
    _newQuestion.dispose();
    super.dispose();
  }

  void _addQuestion() {
    final text = _newQuestion.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _questions.add(Question(text: text, asked: false));
    });
    _newQuestion.clear();
  }

  void _toggle(int index, bool asked) {
    setState(() {
      _questions[index] = Question(text: _questions[index].text, asked: asked);
    });
  }

  void _remove(int index) {
    setState(() {
      _questions.removeAt(index);
    });
  }

  void _save() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();

    final appointment = Appointment(
      id: _existing?.id ?? '',
      dateTime: _dateTime!,
      doctorName: _doctor.text.trim(),
      place: _place.text.trim(),
      notes: _notes.text.trim(),
      questions: _questions,
    );
    ref.read(appointmentActionsProvider.notifier).save(appointment);
    context.pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this appointment?'),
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
    ref.read(appointmentActionsProvider.notifier).delete(widget.id!);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This appointment no longer exists.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(
          icon: Icons.event_outlined,
          text: _isEdit ? 'Edit appointment' : 'New appointment',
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
                DateField(
                  label: 'Date and time *',
                  withTime: true,
                  initialValue: _dateTime,
                  onSaved: (value) => _dateTime = value,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _doctor,
                  decoration: const InputDecoration(
                    labelText: 'Doctor *',
                    hintText: 'Dr Perera',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      validateRequired(value, "the doctor's name"),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _place,
                  decoration: const InputDecoration(
                    labelText: 'Place',
                    hintText: 'Asiri Hospital, Colombo',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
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
                Text(
                  'Questions to ask',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _questions.length; i++)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _questions[i].asked,
                    onChanged: (asked) => _toggle(i, asked ?? false),
                    title: Text(
                      _questions[i].text,
                      style: _questions[i].asked
                          ? const TextStyle(
                              decoration: TextDecoration.lineThrough,
                            )
                          : null,
                    ),
                    secondary: IconButton(
                      tooltip: 'Remove question',
                      icon: const Icon(Icons.close),
                      onPressed: () => _remove(i),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newQuestion,
                        decoration: const InputDecoration(
                          hintText: 'Add a question',
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _addQuestion(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Add question',
                      icon: const Icon(Icons.add),
                      onPressed: _addQuestion,
                    ),
                  ],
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
