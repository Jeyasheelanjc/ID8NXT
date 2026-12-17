import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/visit_cubit.dart';
import '../../../../shared/widgets/page_frame.dart';
import '../../../../shared/widgets/visit_widgets.dart';
import '../../domain/visit_date_filter.dart';

/// Shows today's visits and aggregate sync state.
class TodayScreen extends StatelessWidget {
  /// Creates today's visit screen.
  const TodayScreen({super.key});

  /// Builds today's summary and visit cards.
  @override
  Widget build(BuildContext context) => BlocBuilder<VisitCubit, VisitState>(
    builder: (context, state) {
      final now = DateTime.now();
      final today = VisitDateFilter.forLocalDay(state.visits, now);
      final synced = today.where((visit) => visit.synced).length;
      final pending = today.length - synced;
      return PageFrame(
        eyebrow: DateFormat('EEE, d MMM').format(now),
        title: '${today.length} stop${today.length == 1 ? '' : 's'} today',
        subtitle: '$synced synced · $pending saved on phone, waiting to upload',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (today.isEmpty)
              const EmptyState(
                text: 'No visits today. Add your first shop visit.',
              )
            else
              ...today.map((v) => VisitTile(visit: v)),
          ],
        ),
      );
    },
  );
}
