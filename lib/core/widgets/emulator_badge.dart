import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/bilingual.dart';

const bool kUseFirebaseEmulators = bool.fromEnvironment(
  'USE_FIREBASE_EMULATORS',
);

/// Compact pill badge shown in AppBars when running against the Local Firebase Emulator.
class EmulatorEnvironmentBadge extends StatelessWidget {
  const EmulatorEnvironmentBadge({
    super.key,
    this.showLiveLabel = false,
  });

  final bool showLiveLabel;

  @override
  Widget build(BuildContext context) {
    if (!kUseFirebaseEmulators && !showLiveLabel) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final isEmulator = kUseFirebaseEmulators && kDebugMode;
    final bgColor = isEmulator
        ? Colors.amber.shade200
        : scheme.primaryContainer;
    final fgColor = isEmulator
        ? Colors.brown.shade900
        : scheme.onPrimaryContainer;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isEmulator ? Colors.amber.shade800 : scheme.primary,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isEmulator ? Icons.science_outlined : Icons.cloud_done_outlined,
            size: 14,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            isEmulator
                ? tr(context, en: 'LOCAL EMULATOR', ms: 'EMULATOR LOKAL')
                : tr(
                    context,
                    en: 'LIVE: siswaworks',
                    ms: 'LANGSUNG: siswaworks',
                  ),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
