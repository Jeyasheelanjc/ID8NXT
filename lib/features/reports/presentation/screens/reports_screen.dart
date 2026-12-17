import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../../visits/presentation/cubit/visit_cubit.dart';
import '../../../visits/data/models/visit.dart';
import '../../../../shared/widgets/page_frame.dart';
import '../../../../shared/widgets/visit_widgets.dart';

/// Filters visits and shares a CSV or PDF report.
class ReportsScreen extends StatefulWidget {
  /// Creates the reports screen.
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  String outcome = 'all', sync = 'all';

  /// Shows editable date, outcome, and sync filters in a compact sheet.
  Future<void> _showFilters() async {
    var draftRange = range;
    var draftOutcome = outcome;
    var draftSync = sync;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => FractionallySizedBox(
          heightFactor: .88,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xffd5d2ca),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Filter visits',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext, false),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close filters',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Date range',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDateRangePicker(
                      context: sheetContext,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                      initialDateRange: draftRange,
                    );
                    if (selected != null) {
                      setSheetState(() => draftRange = selected);
                    }
                  },
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                    '${DateFormat.yMMMd().format(draftRange.start)} – ${DateFormat.yMMMd().format(draftRange.end)}',
                  ),
                ),
                const SizedBox(height: 18),
                Text('Outcome', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                FilterOptionGrid(
                  value: draftOutcome,
                  options: const [
                    ('all', 'All'),
                    ('order_placed', 'Order placed'),
                    ('follow_up', 'Follow up'),
                    ('no_order', 'No order'),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => draftOutcome = value),
                ),
                const SizedBox(height: 14),
                Text(
                  'Sync status',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                FilterOptionGrid(
                  value: draftSync,
                  options: const [
                    ('all', 'All'),
                    ('synced', 'Synced'),
                    ('waiting', 'Waiting'),
                  ],
                  onChanged: (value) => setSheetState(() => draftSync = value),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('Apply filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (apply == true && mounted) {
      setState(() {
        range = draftRange;
        outcome = draftOutcome;
        sync = draftSync;
      });
    }
  }

  /// Opens a focused export sheet for the currently filtered visits.
  Future<void> _showExport(List<Visit> rows) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Export report',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text('${rows.length} visits match the selected filters.'),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                _csv(rows);
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Save CSV'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                _pdf(rows);
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Save PDF'),
            ),
          ],
        ),
      ),
    );
  }

  /// Returns report visits matching the selected filters.
  List<Visit> _filter(List<Visit> values) => values
      .where(
        (v) =>
            !v.createdAt.isBefore(
              DateTime(
                range.start.year,
                range.start.month,
                range.start.day,
              ).toUtc(),
            ) &&
            v.createdAt.isBefore(
              DateTime(
                range.end.year,
                range.end.month,
                range.end.day + 1,
              ).toUtc(),
            ) &&
            (outcome == 'all' || v.outcome == outcome) &&
            (sync == 'all' || v.synced == (sync == 'synced')),
      )
      .toList();

  /// Escapes formula-leading spreadsheet cells.
  String _safe(String value) =>
      RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value;

  /// Exports filtered visit rows as CSV and opens the share sheet.
  Future<void> _csv(List<Visit> rows) async {
    final data = const ListToCsvConverter().convert([
      ['Shop', 'Outcome', 'Note', 'Created', 'Sync status'],
      ...rows.map(
        (v) => [
          _safe(v.shop),
          v.outcome,
          _safe(v.note),
          DateFormat('yyyy-MM-dd HH:mm').format(v.createdAt.toLocal()),
          v.synced ? 'Synced' : 'Waiting',
        ],
      ),
    ]);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'field_visits.csv'));
    await file.writeAsString(data);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Field visit report'),
    );
  }

  /// Exports filtered visits as a PDF and opens the share sheet.
  Future<void> _pdf(List<Visit> rows) async {
    final doc = pw.Document();
    final inter = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Inter-Variable.ttf'),
    );
    final tamil = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansTamil-Variable.ttf'),
    );
    doc.addPage(
      pw.MultiPage(
        theme: pw.ThemeData.withFont(
          base: inter,
          bold: inter,
          fontFallback: [tamil],
        ),
        build: (_) => [
          pw.Text(
            'Field Visit Report',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            '${DateFormat.yMMMd().format(range.start)} - ${DateFormat.yMMMd().format(range.end)}',
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: ['Shop', 'Outcome', 'Note', 'Created', 'Sync'],
            data: rows
                .map(
                  (v) => [
                    v.shop,
                    v.outcome,
                    v.note,
                    DateFormat(
                      'yyyy-MM-dd HH:mm',
                    ).format(v.createdAt.toLocal()),
                    v.synced ? 'Synced' : 'Waiting',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'field_visits.pdf'));
    await file.writeAsBytes(await doc.save());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Field visit report'),
    );
  }

  /// Builds report filters and export actions.
  @override
  Widget build(BuildContext context) => BlocBuilder<VisitCubit, VisitState>(
    builder: (context, s) {
      final rows = _filter(s.visits);
      final syncedCount = rows.where((visit) => visit.synced).length;
      final activeFilters = <String>[
        if (outcome != 'all') outcome.replaceAll('_', ' '),
        if (sync != 'all') sync,
      ];
      return PageFrame(
        eyebrow: 'Reports',
        title: '${rows.length} matching visit${rows.length == 1 ? '' : 's'}',
        subtitle:
            '${DateFormat.yMMMd().format(range.start)} – ${DateFormat.yMMMd().format(range.end)}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showFilters,
                    icon: const Icon(Icons.tune_rounded),
                    label: const Text('Filter'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _showExport(rows),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: const Text('Export'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${DateFormat.yMMMd().format(range.start)} – ${DateFormat.yMMMd().format(range.end)}${activeFilters.isEmpty ? '' : ' · ${activeFilters.join(' · ')}'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xff64748b)),
            ),
            const SizedBox(height: 14),
            Text(
              '$syncedCount synced · ${rows.length - syncedCount} waiting',
              style: const TextStyle(fontSize: 12, color: Color(0xff64748b)),
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              const EmptyState(text: 'No visits match these filters.')
            else
              ...rows.take(8).map((v) => VisitTile(visit: v)),
          ],
        ),
      );
    },
  );
}
