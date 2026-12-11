import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/academic_resource.dart';
import '../../data/models/contribution.dart';
import '../../data/models/subject_offering.dart';
import '../../shared/widgets/student_page.dart';
import '../saved/saved_session.dart';
import 'academic_selection.dart';

class ContributionPage extends StatelessWidget {
  const ContributionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SavedSession.of(context);
    final user = session.auth.userId;
    return StudentPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StudyHeading('Knowledge is better ', 'shared.'),
          const SizedBox(height: 12),
          const Text(
            'Contribute notes, past papers or lab material to help other students.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 28),
          if (user == null)
            const StudentSignIn(
              message:
                  'Sign in to submit a PDF and follow its moderation status.',
            )
          else
            _ContributionForm(key: ValueKey(user)),
        ],
      ),
    );
  }
}

class _ContributionForm extends StatefulWidget {
  const _ContributionForm({super.key});

  @override
  State<_ContributionForm> createState() => _ContributionFormState();
}

class _ContributionFormState extends State<_ContributionForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _rights = TextEditingController();
  final _year = TextEditingController();
  final _examType = TextEditingController();
  SubjectOffering? _course;
  AcademicResourceType? _type;
  ResourceFormat? _format;
  String? _unit;
  bool _declared = false;
  bool _solved = false;
  bool _hovering = false;
  bool _choosing = false;
  String? _progress;
  String? _error;
  String? _fileError;
  ({UploadRequest request, Uint8List bytes})? _file;
  ContributionEntry? _submitted;
  UploadTicket? _uploadedTicket;
  int _formVersion = 0;

  @override
  void dispose() {
    _title.dispose();
    _rights.dispose();
    _year.dispose();
    _examType.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Enter a value.' : null;

  Future<void> _choose() => _selectFile(() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: false,
      withReadStream: true,
    );
    final file = selection?.files.single;
    if (file == null) return null;
    return (
      name: file.name,
      size: file.size,
      stream: file.readStream ?? file.xFile.openRead(),
    );
  });

  Future<void> _selectFile(
    Future<({String name, int size, Stream<List<int>> stream})?> Function()
    selection,
  ) async {
    if (_choosing || _progress != null) return;
    setState(() {
      _choosing = true;
      _fileError = null;
    });
    try {
      final selected = await selection();
      if (selected == null || !mounted) return;
      if (!selected.name.toLowerCase().endsWith('.pdf') ||
          selected.size < 5 ||
          selected.size > UploadRequest.maxBytes) {
        throw const FormatException('Choose a PDF up to 20 MB.');
      }
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in selected.stream) {
        if (buffer.length + chunk.length > selected.size) {
          throw const FormatException('The file size changed.');
        }
        buffer.add(chunk);
      }
      final bytes = buffer.takeBytes();
      if (bytes.length != selected.size ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw const FormatException('The selected file is not a valid PDF.');
      }
      if (!mounted) return;
      setState(() {
        _file = (
          request: UploadRequest(
            fileName: selected.name,
            sizeBytes: selected.size,
          ),
          bytes: bytes,
        );
        _uploadedTicket = null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _fileError = error is FormatException
              ? error.message
              : 'Could not open that file. Try browsing for a PDF.',
        );
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _submit() async {
    if (_progress != null || _choosing) return;
    final valid = _form.currentState!.validate();
    final file = _file;
    setState(() {
      _error = !_declared
          ? 'Confirm the rights declaration before submitting.'
          : null;
      _fileError = file == null ? 'Select a PDF before submitting.' : null;
    });
    if (!valid || file == null || !_declared) return;
    final repository = SavedSession.of(context).contributions;
    final exam = _type == AcademicResourceType.pyq
        ? ExamDetails(
            int.parse(_year.text.trim()),
            _examType.text.trim(),
            _solved,
          )
        : null;
    setState(() => _progress = 'Preparing private upload…');
    try {
      var ticket = _uploadedTicket;
      if (ticket == null || !ticket.expiresAt.isAfter(DateTime.now())) {
        ticket = await repository.createUpload(file.request);
        if (!mounted) return;
        setState(() => _progress = 'Simulating PDF upload…');
        await repository.uploadPdf(ticket, Stream.value(file.bytes));
        _uploadedTicket = ticket;
      }
      if (!mounted) return;
      setState(() => _progress = 'Submitting for moderation…');
      final entry = await repository.submit(
        SubmissionRequest(
          uploadId: ticket.uploadId,
          title: _title.text.trim(),
          courseId: _course!.id,
          type: _type!,
          format: _format!,
          rightsDeclaration: _declared,
          rightsBasis: _rights.text.trim(),
          unitIds: [?_unit],
        ),
        exam: exam,
      );
      if (mounted) {
        setState(() {
          _submitted = entry;
          _file = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Could not submit the resource. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  void _startAgain() {
    _title.clear();
    _rights.clear();
    _year.clear();
    _examType.clear();
    setState(() {
      _formVersion++;
      _submitted = null;
      _uploadedTicket = null;
      _course = null;
      _unit = null;
      _type = null;
      _format = null;
      _declared = false;
      _solved = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted case final entry?) {
      return StudentSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: AppColors.accent,
              size: 30,
            ),
            const SizedBox(height: 12),
            Text(
              'Submitted for moderation',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '“${entry.request.title}” is awaiting review. You can track its status on your profile.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => context.go('/profile'),
                  child: const Text('View my contributions'),
                ),
                OutlinedButton(
                  onPressed: _startAgain,
                  child: const Text('Submit another'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final course = _course;
    final working = _progress != null;
    return StudentSurface(
      child: Form(
        key: _form,
        child: AbsorbPointer(
          absorbing: working,
          child: FocusScope(
            descendantsAreFocusable: !working,
            child: Column(
              key: ValueKey(_formVersion),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  validator: _required,
                  decoration: const InputDecoration(
                    labelText: 'Resource title',
                  ),
                ),
                const SizedBox(height: 18),
                AcademicSelection(
                  onCourse: (value) => setState(() {
                    _course = value;
                    _unit = null;
                    if (value?.hasLab != true &&
                        _type == AcademicResourceType.lab) {
                      _type = null;
                    }
                  }),
                ),
                const SizedBox(height: 16),
                StudyFields(
                  children: [
                    StudySelect(
                      label: 'Resource type',
                      value: _type,
                      required: true,
                      options: {
                        AcademicResourceType.notes: 'Notes',
                        AcademicResourceType.pyq: 'PYQ',
                        if (course?.hasLab == true)
                          AcademicResourceType.lab: 'Lab',
                      },
                      onChanged: (value) => setState(() => _type = value),
                    ),
                    StudySelect(
                      label: 'Content format',
                      value: _format,
                      required: true,
                      options: const {
                        ResourceFormat.handwritten: 'Handwritten',
                        ResourceFormat.typed: 'Typed',
                        ResourceFormat.scanned: 'Scanned',
                      },
                      onChanged: (value) => setState(() => _format = value),
                    ),
                    if (course != null && _type != null)
                      StudySelect(
                        label: 'Syllabus unit (optional)',
                        value: _unit ?? '',
                        options: {
                          '': 'No specific unit',
                          for (final index in course.syllabus.asMap().keys)
                            course.unitId(index): 'Unit ${index + 1}',
                        },
                        onChanged: (value) =>
                            setState(() => _unit = value == '' ? null : value),
                      ),
                    if (_type == AcademicResourceType.pyq) ...[
                      TextFormField(
                        controller: _year,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Exam year',
                        ),
                        validator: (value) {
                          final year = int.tryParse(value?.trim() ?? '');
                          return year == null ||
                                  year < 1900 ||
                                  year > DateTime.now().year
                              ? 'Enter a valid exam year.'
                              : null;
                        },
                      ),
                      TextFormField(
                        controller: _examType,
                        validator: _required,
                        decoration: const InputDecoration(
                          labelText: 'Exam type',
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _solved,
                        onChanged: (value) =>
                            setState(() => _solved = value ?? false),
                        title: const Text('Includes solutions'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 22),
                _uploadArea(),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _rights,
                  validator: _required,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Rights basis',
                    hintText: 'For example, I created these notes.',
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _declared,
                  onChanged: (value) =>
                      setState(() => _declared = value ?? false),
                  title: const Text('I have the right to share this PDF.'),
                ),
                if (_error case final error?)
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 14),
                if (_progress case final progress?) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 10),
                  Text(progress, semanticsLabel: progress),
                ] else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: _choosing ? null : _submit,
                      child: const Text('Submit for review'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _uploadArea() {
    final file = _file;
    return DropTarget(
      enable: !_choosing && _progress == null,
      onDragEntered: (_) => setState(() => _hovering = true),
      onDragExited: (_) => setState(() => _hovering = false),
      onDragDone: (details) {
        setState(() => _hovering = false);
        if (details.files.length != 1) {
          setState(() => _fileError = 'Drop one PDF at a time.');
          return;
        }
        final dropped = details.files.single;
        _selectFile(
          () async => (
            name: dropped.name,
            size: await dropped.length(),
            stream: dropped.openRead(),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: _hovering ? AppColors.accent : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(10),
          color: AppColors.background,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.accent),
            const SizedBox(height: 8),
            Text(file?.request.fileName ?? 'Drop a PDF here'),
            Text(
              file == null
                  ? 'PDF, up to 20 MB'
                  : '${(file.request.sizeBytes / 1024).toStringAsFixed(1)} KB',
              style: const TextStyle(color: AppColors.muted),
            ),
            if (_fileError case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_choosing) const LinearProgressIndicator(),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _choosing ? null : _choose,
                  child: Text(file == null ? 'Browse files' : 'Replace PDF'),
                ),
                if (file != null)
                  TextButton(
                    onPressed: _choosing
                        ? null
                        : () => setState(() {
                            _file = null;
                            _fileError = null;
                            _uploadedTicket = null;
                          }),
                    child: const Text('Remove PDF'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
