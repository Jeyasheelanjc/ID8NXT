import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../app/theme/app_colors.dart';
import '../../features/visits/data/models/visit.dart';

/// Reusable summary card showing visit and synced counts.
class SummaryCard extends StatelessWidget {
  /// Creates a visit summary.
  const SummaryCard({required this.total, required this.synced, super.key});
  final int total, synced;

  /// Builds the summary card.
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: _metric(context, Icons.list_alt_outlined, '$total', 'Total'),
          ),
          _divider(),
          Expanded(
            child: _metric(
              context,
              Icons.check_circle_outline,
              '$synced',
              'Synced',
              color: successGreen,
            ),
          ),
          _divider(),
          Expanded(
            child: _metric(
              context,
              Icons.schedule,
              '${total - synced}',
              'Unsynced',
              color: warningAmber,
            ),
          ),
        ],
      ),
    ),
  );

  /// Builds one summary metric.
  Widget _metric(
    BuildContext context,
    IconData icon,
    String value,
    String label, {
    Color? color,
  }) => Column(
    children: [
      Icon(icon, color: color ?? const Color(0xff434655), size: 20),
      const SizedBox(height: 6),
      Text(
        value,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: color ?? const Color(0xff1a1b23),
        ),
      ),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: Color(0xff434655)),
      ),
    ],
  );

  /// Builds a vertical divider between summary metrics.
  Widget _divider() =>
      Container(width: 1, height: 48, color: const Color(0xffe0e1f4));
}

/// Reusable two-column selector for the four visit outcomes.
class OutcomeSelector extends StatelessWidget {
  /// Creates an outcome selector.
  const OutcomeSelector({
    required this.value,
    required this.onChanged,
    super.key,
  });
  final String value;
  final ValueChanged<String> onChanged;
  static const options = [
    ('order_placed', 'Order placed', Icons.check_circle_outline),
    ('follow_up', 'Follow up', Icons.event_repeat_outlined),
    ('no_order', 'No order', Icons.remove_shopping_cart_outlined),
    ('shop_closed', 'Shop closed', Icons.storefront_outlined),
  ];

  /// Builds the selectable outcome cards.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final selected = value == option.$1;
        return SizedBox(
          width: (constraints.maxWidth - 10) / 2,
          child: Material(
            color: selected ? const Color(0xffedf1ff) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(option.$1),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? brandBlue : const Color(0xffc4c5d7),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      option.$3,
                      size: 20,
                      color: selected ? brandBlue : const Color(0xff434655),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        option.$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );
}

/// Reusable two-column filter selector for the reports page.
class FilterOptionGrid extends StatelessWidget {
  /// Creates a selected two-column filter grid.
  const FilterOptionGrid({
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;

  /// Builds accessible filter buttons with selected-state styling.
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: options.map((option) {
      final selected = option.$1 == value;
      return ChoiceChip(
        label: Text(option.$2),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onChanged(option.$1),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xffe9e4d8),
        side: BorderSide(
          color: selected ? headerNavy : const Color(0xffe3ded3),
        ),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: headerNavy,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      );
    }).toList(),
  );
}

/// Reusable visit card with sync status and error details.
class VisitTile extends StatelessWidget {
  /// Creates a visit row.
  const VisitTile({required this.visit, this.onRetry, super.key});
  final Visit visit;
  final VoidCallback? onRetry;

  /// Builds visit details and status chip.
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            height: 118,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (visit.photo != null)
                    PhotoPreview(name: visit.photo!, height: 118)
                  else
                    const ColoredBox(
                      color: Color(0xfff1eee7),
                      child: Icon(
                        Icons.storefront_outlined,
                        color: Color(0xff78808b),
                        size: 31,
                      ),
                    ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: SyncStatusChip(synced: visit.synced),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    visit.shop,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: headerNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${visit.outcome.replaceAll('_', ' ')} · ${DateFormat.jm().format(visit.createdAt.toLocal())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xff68717d),
                      fontSize: 12,
                    ),
                  ),
                  if (visit.note.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      visit.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                  if (visit.error != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      visit.error!.replaceFirst('Exception: ', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: errorRed, fontSize: 11),
                    ),
                    if (onRetry != null)
                      TextButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh, size: 15),
                        label: const Text('Retry now'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 30),
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Resolves and displays a visit photo stored by filename in app documents.
class PhotoPreview extends StatelessWidget {
  /// Creates a photo preview with the stored image filename.
  const PhotoPreview({required this.name, required this.height, super.key});
  final String name;
  final double height;

  /// Loads the photo from the app's private photos directory.
  @override
  Widget build(BuildContext context) => FutureBuilder<Directory>(
    future: getApplicationDocumentsDirectory(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return SizedBox(height: height);
      return Image.file(
        File(p.join(snapshot.data!.path, 'photos', name)),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => SizedBox(
          height: height,
          child: const ColoredBox(color: Color(0xfff1eee7)),
        ),
      );
    },
  );
}

/// Reusable icon and text sync status chip.
class SyncStatusChip extends StatelessWidget {
  /// Creates a sync status chip.
  const SyncStatusChip({required this.synced, super.key});
  final bool synced;

  /// Builds the status label.
  @override
  Widget build(BuildContext context) {
    final color = synced ? const Color(0xff157f3b) : const Color(0xff9a5a20);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            synced ? Icons.check_circle : Icons.schedule,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            synced ? 'Synced' : 'Waiting',
            style: TextStyle(
              color: color,
              fontSize: 9,
              height: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable network connection banner.
class ConnectionBanner extends StatelessWidget {
  /// Creates a connectivity banner.
  const ConnectionBanner({super.key});

  /// Builds the offline notice.
  @override
  Widget build(BuildContext context) => const Card(
    color: Color(0xfffff2e5),
    child: ListTile(
      leading: Icon(Icons.wifi_off, color: Color(0xffb45309)),
      title: Text('You are offline'),
      subtitle: Text('Visits save on this device and sync when connected.'),
    ),
  );
}

/// Reusable empty state message.
class EmptyState extends StatelessWidget {
  /// Creates an empty state.
  const EmptyState({required this.text, super.key});
  final String text;

  /// Builds the empty state.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(
      child: Column(
        children: [
          const Icon(
            Icons.assignment_outlined,
            size: 40,
            color: Colors.black38,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}
