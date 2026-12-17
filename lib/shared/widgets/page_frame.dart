import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_header.dart';

/// Shared FieldLog hero header and padded page content.
class PageFrame extends StatelessWidget {
  /// Creates a page frame with body title and connection header.
  const PageFrame({
    required this.title,
    required this.child,
    this.eyebrow,
    this.subtitle,
    this.onBack,
    this.showAppHeader = true,
    super.key,
  });

  final String title;
  final Widget child;
  final String? eyebrow;
  final String? subtitle;
  final VoidCallback? onBack;
  final bool showAppHeader;

  /// Keeps the hero panel pinned while its screen content scrolls.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
        decoration: const BoxDecoration(
          color: headerNavy,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showAppHeader)
              AppHeader(onBack: onBack)
            else if (onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  tooltip: 'Back',
                ),
              ),
            if (eyebrow != null) ...[
              const SizedBox(height: 22),
              Text(
                eyebrow!.toUpperCase(),
                style: const TextStyle(
                  color: headerMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .4,
                ),
              ),
            ] else
              const SizedBox(height: 22),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                height: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: const TextStyle(
                  color: Color(0xffcbd5e1),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: child,
        ),
      ),
    ],
  );
}
