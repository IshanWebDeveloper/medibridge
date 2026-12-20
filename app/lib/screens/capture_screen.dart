import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/visit.dart';
import '../providers/visit_provider.dart';
import '../utils/validators.dart';
import '../widgets/app_drawer.dart';
import '../widgets/date_field.dart';
import '../widgets/tab_app_bar.dart';

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, this.kind = 'prescription'});

  final String kind;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  static const _kinds = {
    'prescription': 'Prescription',
    'lab': 'Lab report',
    'other': 'Other',
  };

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _doctor = TextEditingController();

  late String _kind;
  String? _photoPath;
  DateTime? _pickedDate;

  @override
  void initState() {
    super.initState();
    _kind = widget.kind;
  }

  @override
  void didUpdateWidget(CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) _kind = widget.kind;
  }

  @override
  void dispose() {
    _title.dispose();
    _doctor.dispose();
    super.dispose();
  }

  Future<void> _takePhoto({bool fromGallery = false}) async {
    final photos = ref.read(photoServiceProvider);
    final path = fromGallery
        ? await photos.pickFromGallery()
        : await photos.takePhoto();
    if (path == null || !mounted) return;
    setState(() => _photoPath = path);
  }

  void _save() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    if (_photoPath == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Take a photo first')));
      return;
    }
    form.save();

    final visit = Visit(
      id: '',
      title: _title.text.trim(),
      doctorName: _doctor.text.trim(),
      visitDate: _pickedDate!,
      kind: _kind,
      source: 'photo',
      status: 'waiting',
      localPath: _photoPath,
      notes: '',
      summary: '',
      watchFor: [],
      questions: [],
      medicines: [],
      createdAt: DateTime.now(),
    );
    ref.read(visitActionsProvider.notifier).save(visit);

    form.reset();
    setState(() {
      _photoPath = null;
      _kind = 'prescription';
    });
    context.go('/visits');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final photoPath = _photoPath;

    return Scaffold(
      appBar: const TabAppBar(
        icon: Icons.photo_camera_outlined,
        title: 'Capture',
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: _takePhoto,
                onLongPress: () => _takePhoto(fromGallery: true),
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  height: 200,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: photoPath == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_camera,
                              size: 48,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to take a photo',
                              style: text.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'Hold to choose from gallery',
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(File(photoPath), fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'What did you get?',
                style: text.titleSmall?.copyWith(color: scheme.primary),
              ),
              const SizedBox(height: 8),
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
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  hintText: 'Clinic visit 28 Nov',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => validateRequired(value, 'a title'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _doctor,
                decoration: const InputDecoration(
                  labelText: 'Doctor or lab (optional)',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              DateField(
                label: 'Date on the paper *',
                initialValue: DateTime.now(),
                onSaved: (value) => _pickedDate = value,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (photoPath != null) ...[
                    OutlinedButton(
                      onPressed: _takePhoto,
                      child: const Text('Retake'),
                    ),
                    const SizedBox(width: 16),
                  ],
                  FilledButton(
                    onPressed: _save,
                    child: const Text('Save visit'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Date starts as today; change it for an older paper. Saved on '
                'this phone, translate it from Visits when you are online.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
