import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_colors.dart';
import '../../features/sync/domain/sync_engine.dart';
import '../../features/visits/presentation/cubit/visit_cubit.dart';

/// Shared FieldLog brand and live connection indicator.
class AppHeader extends StatelessWidget {
  /// Creates the shared header.
  const AppHeader({this.onBack, super.key});

  final VoidCallback? onBack;

  /// Builds the logo, FieldLog name, and online/offline/syncing pill.
  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null) ...[
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          tooltip: 'Back',
        ),
        const SizedBox(width: 2),
      ],
      Container(
        width: 36,
        height: 36,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xffdfe7f1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Image.asset('assets/logo/id8nxt.png', fit: BoxFit.contain),
      ),
      const SizedBox(width: 10),
      const Text(
        'FieldLog',
        style: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      const Spacer(),
      BlocBuilder<VisitCubit, VisitState>(
        builder: (context, state) {
          final status = state.syncStatus;
          final color = switch (status) {
            SyncStatus.online => successGreen,
            SyncStatus.offline => const Color(0xff64748b),
            SyncStatus.syncing => brandBlue,
          };
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status == SyncStatus.syncing)
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )
                else
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                const SizedBox(width: 6),
                Text(
                  switch (status) {
                    SyncStatus.online => 'Online',
                    SyncStatus.offline => 'Offline',
                    SyncStatus.syncing => 'Syncing',
                  },
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ],
  );
}
