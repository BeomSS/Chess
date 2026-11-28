import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/app_settings.dart';
import '../../../l10n/app_strings.dart';
import '../../../shared/layout/responsive_layout.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';

/// Modal settings sheet accessible from both Home and Game screens.
class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(
        maxWidth: ResponsiveLayout.modalSheetMaxWidth,
      ),
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.accentSlate.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.settingsSheetTitle,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: p.inkPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.themeSectionTitle,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: p.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: AppThemePreference.values.map((pref) {
                final selected = settings.themePreference == pref;
                final icon = switch (pref) {
                  AppThemePreference.system => Icons.brightness_auto_rounded,
                  AppThemePreference.light => Icons.light_mode_rounded,
                  AppThemePreference.dark => Icons.dark_mode_rounded,
                };
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: pref == AppThemePreference.values.last ? 0 : 8,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => notifier.setThemePreference(pref),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? p.primaryButtonBg : p.subtleSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? p.primaryButtonBg : p.cardBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              size: 16,
                              color: selected
                                  ? p.primaryButtonFg
                                  : p.inkPrimary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                s.themePreferenceLabel(pref),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? p.primaryButtonFg
                                      : p.inkPrimary,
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
            const Divider(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.showLegalMovesTitle),
              subtitle: Text(s.showLegalMovesSubtitle),
              value: settings.showLegalMoves,
              onChanged: notifier.toggleShowLegalMoves,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.showCoordinatesTitle),
              subtitle: Text(s.showCoordinatesSubtitle),
              value: settings.showCoordinates,
              onChanged: notifier.toggleShowCoordinates,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.autoFlipLocal2pTitle),
              subtitle: Text(s.autoFlipLocal2pSubtitle),
              value: settings.autoFlipLocal2p,
              onChanged: notifier.toggleAutoFlipLocal2p,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.soundEffectsTitle),
              subtitle: Text(s.soundEffectsSubtitle),
              value: settings.soundEnabled,
              onChanged: notifier.toggleSoundEnabled,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.hapticFeedbackTitle),
              subtitle: Text(s.hapticFeedbackSubtitle),
              value: settings.hapticEnabled,
              onChanged: notifier.toggleHapticEnabled,
            ),
            const Divider(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(s.resetStatsDialogTitle),
                      content: Text(s.resetStatsDialogContent),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(s.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(s.resetAction),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref.read(statsProvider.notifier).resetAll();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.resetStatsDone)),
                      );
                    }
                  }
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: p.dangerCrimson,
                ),
                label: Text(
                  s.resetStatsButton,
                  style: TextStyle(color: p.dangerCrimson),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
