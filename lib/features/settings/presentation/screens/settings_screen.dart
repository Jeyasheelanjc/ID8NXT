import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/page_frame.dart';
import '../../../visits/presentation/cubit/visit_cubit.dart';

/// App preferences for automatic visit synchronization.
class SettingsScreen extends StatelessWidget {
  /// Creates the settings screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<VisitCubit, VisitState>(
    builder: (context, state) => PageFrame(
      eyebrow: 'Preferences',
      title: 'Settings',
      subtitle: 'Choose when saved logs are sent to the server.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Automatic sync',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xffe5e1d8)),
            ),
            child: RadioGroup<bool>(
              groupValue: state.autoSync,
              onChanged: (value) {
                if (value != null) {
                  context.read<VisitCubit>().setAutoSync(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile<bool>(
                    value: true,
                    title: const Text('Auto sync on'),
                    subtitle: const Text(
                      'Upload saved logs when a connection is available',
                    ),
                    activeColor: headerNavy,
                    dense: true,
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  RadioListTile<bool>(
                    value: false,
                    title: const Text('Auto sync off'),
                    subtitle: const Text(
                      'Sync logs manually from the Unsynced screen',
                    ),
                    activeColor: headerNavy,
                    dense: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xfff5f2eb),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: headerNavy),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    state.autoSync
                        ? 'Logs are saved on this phone first and sync automatically when online.'
                        : 'Logs stay on this phone until you choose Sync Now on the Unsynced screen.',
                    style: const TextStyle(height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
