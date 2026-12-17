import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../cubit/visit_cubit.dart';
import '../../../sync/domain/sync_engine.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/page_frame.dart';
import '../../../../shared/widgets/visit_widgets.dart';

/// Lists visits waiting to sync with errors and retry-all action.
class UnsyncedScreen extends StatelessWidget {
  /// Creates the unsynced list.
  const UnsyncedScreen({super.key});

  /// Builds pending visits and retry controls.
  @override
  Widget build(BuildContext context) => BlocBuilder<VisitCubit, VisitState>(
    builder: (context, s) {
      final rows = s.visits.where((v) => !v.synced).toList();
      return PageFrame(
        eyebrow: 'Safe on this phone',
        title: '${rows.length} visit${rows.length == 1 ? '' : 's'} waiting',
        subtitle: 'It uploads automatically. Nothing is lost.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rows.isEmpty)
              const EmptyState(text: 'Everything is synced.')
            else
              ...rows.map((v) => VisitTile(visit: v)),
            if (rows.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final result = await context.read<VisitCubit>().sync(
                      force: true,
                    );
                    final completed =
                        result.status == SyncStatus.online &&
                        result.visits.every((visit) => visit.synced);
                    await Fluttertoast.showToast(
                      msg: completed
                          ? 'Sync complete'
                          : 'Sync could not finish. Your logs are still safe.',
                      toastLength: Toast.LENGTH_SHORT,
                      gravity: ToastGravity.BOTTOM,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: headerNavy,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: const Text('Sync Now'),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
