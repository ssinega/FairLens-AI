import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../services/firestore_service.dart';
import '../../services/backend_service.dart';
import '../widgets/sidebar.dart';

class NewAuditPage extends StatefulWidget {
  const NewAuditPage({super.key});
  @override
  State<NewAuditPage> createState() => _NewAuditPageState();
}

class _NewAuditPageState extends State<NewAuditPage> {
  int _step = 0;
  String? _template;
  PlatformFile? _file;
  List<String> _headers = [];
  String? _targetColumn;
  final Set<String> _sensitiveColumns = {};
  bool _submitting = false;
  String? _error;

  static const _templates = [
    {'id': 'hiring',     'icon': '🏢', 'title': 'Hiring',     'desc': 'Detect gender/race bias in recruitment datasets'},
    {'id': 'loan',       'icon': '🏦', 'title': 'Loan',       'desc': 'Audit credit scoring for fair lending compliance'},
    {'id': 'healthcare', 'icon': '🏥', 'title': 'Healthcare', 'desc': 'Check treatment equity across patient demographics'},
    {'id': 'custom',     'icon': '📁', 'title': 'Custom',     'desc': 'Any dataset with protected attributes'},
  ];

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv'], withData: true);
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    if (f.bytes == null) return;
    final csv = utf8.decode(f.bytes!);
    final rows = const CsvToListConverter().convert(csv, eol: '\n');
    final headers = rows.isNotEmpty ? rows.first.map((e) => e.toString()).toList() : <String>[];
    setState(() { _file = f; _headers = headers; _targetColumn = null; _sensitiveColumns.clear(); _error = null; });
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_file?.bytes == null) { setState(() => _error = 'Please select a CSV file'); return; }
    if (_targetColumn == null) { setState(() => _error = 'Please select a target column'); return; }
    if (_sensitiveColumns.isEmpty) { setState(() => _error = 'Please select at least one sensitive column'); return; }

    setState(() { _submitting = true; _error = null; });
    try {
      final csvBase64 = base64Encode(_file!.bytes!);
      final datasetName = _file!.name.replaceAll('.csv', '');
      final fs = context.read<FirestoreService>();
      final backend = context.read<BackendService>();
      final uid = user.uid;

      final auditId = await fs.createAudit({
        'userId':           uid,
        'datasetName':      datasetName,
        'targetColumn':     _targetColumn,
        'sensitiveColumns': _sensitiveColumns.toList(),
        'industryTemplate': _template ?? 'custom',
        'status':           AppConstants.statusProcessing,
        'createdAt':        DateTime.now(),
      });

      if (!mounted) return;
      context.go('/report/$auditId');

      await backend.analyzeDataset(
        auditId: auditId,
        userId: uid,
        csvBase64: csvBase64,
        targetColumn: _targetColumn!,
        sensitiveColumns: _sensitiveColumns.toList(),
        datasetName: datasetName,
        industryTemplate: _template ?? 'custom',
      );
    } catch (e) {
      if (mounted) setState(() { _error = '$e'; _submitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 900;
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      body: Row(children: [
        if (isWide) const AppSidebar(currentRoute: '/new-audit'),
        Expanded(child: Column(children: [
          // Header + stepper
          Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.cardBorder))),
            child: Column(children: [
              const Text('New Fairness Audit', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (i) {
                final done = i < _step;
                final active = i == _step;
                final color = done || active ? AppTheme.accentGreen : AppTheme.textSecondary;
                final labels = ['Template', 'Upload & Configure', 'Review & Analyze'];
                return Row(children: [
                  if (i > 0) Container(width: 48, height: 2, color: done ? AppTheme.accentGreen : AppTheme.cardBorder),
                  Column(children: [
                    Container(width: 32, height: 32, decoration: BoxDecoration(
                      shape: BoxShape.circle, color: done ? AppTheme.accentGreen : active ? AppTheme.accentGreen.withOpacity(0.15) : AppTheme.cardSurface,
                      border: Border.all(color: color, width: 2)),
                      child: Center(child: done
                        ? const Icon(Icons.check_rounded, color: Colors.black, size: 16)
                        : Text('${i + 1}', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)))),
                    const SizedBox(height: 4),
                    Text(labels[i], style: TextStyle(color: color, fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.normal)),
                  ]),
                ]);
              })),
            ])),

          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              if (_step == 0) _Step1(templates: _templates, selected: _template, onSelect: (t) => setState(() => _template = t)),
              if (_step == 1) _Step2(file: _file, headers: _headers, target: _targetColumn, sensitive: _sensitiveColumns,
                onPick: _pickFile, onTarget: (v) => setState(() => _targetColumn = v), onToggle: (v) => setState(() { if (_sensitiveColumns.contains(v)) _sensitiveColumns.remove(v); else _sensitiveColumns.add(v); })),
              if (_step == 2) _Step3(template: _template, file: _file, target: _targetColumn, sensitive: _sensitiveColumns),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppTheme.accentRed.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Text('❌ $_error', style: const TextStyle(color: AppTheme.accentRed))),
              ],
              const SizedBox(height: 24),
              // Navigation buttons
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (_step > 0) OutlinedButton(onPressed: () => setState(() => _step--), child: const Text('← Back')),
                const SizedBox(width: 12),
                if (_step < 2)
                  ElevatedButton(
                    onPressed: (_step == 0 && _template == null) ? null : () {
                      if (_step == 0) setState(() => _step = 1);
                      else if (_step == 1 && _file != null) setState(() => _step = 2);
                      else if (_step == 1) setState(() => _error = 'Please pick a CSV file first');
                    },
                    child: const Text('Next →'),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Icon(Icons.play_arrow_rounded),
                    label: Text(_submitting ? 'Submitting...' : 'Run Fairness Audit'),
                  ),
              ]),
            ]),
          )),
        ])),
      ]),
    );
  }
}

class _Step1 extends StatelessWidget {
  final List<Map<String, String>> templates;
  final String? selected;
  final void Function(String) onSelect;
  const _Step1({required this.templates, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Select Industry Template', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    const Text('Choose the template that best matches your use case.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
    const SizedBox(height: 24),
    Wrap(spacing: 16, runSpacing: 16, children: templates.map((t) {
      final isSelected = selected == t['id'];
      return GestureDetector(
        onTap: () => onSelect(t['id']!),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 220,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.accentGreen.withOpacity(0.1) : AppTheme.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? AppTheme.accentGreen : AppTheme.cardBorder, width: isSelected ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t['icon']!, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 10),
            Text(t['title']!, style: TextStyle(color: isSelected ? AppTheme.accentGreen : AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 4),
            Text(t['desc']!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4)),
            if (isSelected) ...[const SizedBox(height: 10), const Icon(Icons.check_circle_rounded, color: AppTheme.accentGreen, size: 18)],
          ]),
        ),
      );
    }).toList()),
  ]);
}

class _Step2 extends StatelessWidget {
  final PlatformFile? file;
  final List<String> headers;
  final String? target;
  final Set<String> sensitive;
  final VoidCallback onPick;
  final void Function(String?) onTarget;
  final void Function(String) onToggle;
  const _Step2({required this.file, required this.headers, required this.target, required this.sensitive, required this.onPick, required this.onTarget, required this.onToggle});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Upload Dataset', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
    const SizedBox(height: 20),
    // Upload zone
    GestureDetector(
      onTap: onPick,
      child: Container(
        width: double.infinity, padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: file != null ? AppTheme.accentGreen.withOpacity(0.05) : AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: file != null ? AppTheme.accentGreen : AppTheme.cardBorder, style: BorderStyle.solid, width: file != null ? 2 : 1),
        ),
        child: Column(children: [
          Icon(file != null ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              color: file != null ? AppTheme.accentGreen : AppTheme.textSecondary, size: 40),
          const SizedBox(height: 12),
          Text(file != null ? file!.name : 'Click to upload CSV file',
              style: TextStyle(color: file != null ? AppTheme.accentGreen : AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
          if (file != null) Text('${(file!.size / 1024).toStringAsFixed(1)} KB', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          if (file == null) const Text('Supports CSV up to 50MB', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ]),
      ),
    ),
    if (headers.isNotEmpty) ...[
      const SizedBox(height: 24),
      const Text('Target Column (outcome to audit)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: target,
        hint: const Text('Select target column'),
        items: headers.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
        onChanged: onTarget,
        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
        dropdownColor: AppTheme.cardSurface,
        style: const TextStyle(color: AppTheme.textPrimary),
      ),
      const SizedBox(height: 20),
      const Text('Sensitive Columns (protected attributes)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.cardBorder)),
        child: Wrap(spacing: 8, runSpacing: 8,
          children: headers.where((h) => h != target).map((h) {
            final sel = sensitive.contains(h);
            return FilterChip(
              label: Text(h),
              selected: sel,
              onSelected: (_) => onToggle(h),
              selectedColor: AppTheme.accentGreen.withOpacity(0.2),
              checkmarkColor: AppTheme.accentGreen,
              labelStyle: TextStyle(color: sel ? AppTheme.accentGreen : AppTheme.textSecondary, fontSize: 12),
              backgroundColor: AppTheme.overlayDark,
              side: BorderSide(color: sel ? AppTheme.accentGreen : AppTheme.cardBorder),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppTheme.accentBlue.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.accentBlue.withOpacity(0.2))),
        child: const Row(children: [
          Icon(Icons.lock_rounded, color: AppTheme.accentBlue, size: 16),
          SizedBox(width: 10),
          Expanded(child: Text('Your data is encoded and sent directly to the analysis API. It is never stored permanently.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.4))),
        ])),
    ],
  ]);
}

class _Step3 extends StatelessWidget {
  final String? template;
  final PlatformFile? file;
  final String? target;
  final Set<String> sensitive;
  const _Step3({required this.template, required this.file, required this.target, required this.sensitive});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Review & Confirm', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
    const SizedBox(height: 20),
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.cardBorder)),
      child: Column(children: [
        _Row('Industry Template', template?.toUpperCase() ?? '—'),
        const Divider(color: AppTheme.cardBorder),
        _Row('Dataset File', file?.name ?? '—'),
        const Divider(color: AppTheme.cardBorder),
        _Row('File Size', file != null ? '${(file!.size / 1024).toStringAsFixed(1)} KB' : '—'),
        const Divider(color: AppTheme.cardBorder),
        _Row('Target Column', target ?? '—'),
        const Divider(color: AppTheme.cardBorder),
        _Row('Sensitive Columns', sensitive.isEmpty ? '—' : sensitive.join(', ')),
      ]),
    ),
    const SizedBox(height: 20),
    Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppTheme.accentGreen.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3))),
      child: const Row(children: [
        Icon(Icons.info_outline_rounded, color: AppTheme.accentGreen, size: 18),
        SizedBox(width: 12),
        Expanded(child: Text('Analysis takes 30-90 seconds. You\'ll be taken to the report page automatically. Powered by Google Gemini AI.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4))),
      ])),
  ]);
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(children: [
      SizedBox(width: 160, child: Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
      Expanded(child: Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13))),
    ]),
  );
}
