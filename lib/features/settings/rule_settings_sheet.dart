import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/match_rules.dart';
import '../../../l10n/app_strings.dart';
import '../../../shared/layout/responsive_layout.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/theme/app_theme.dart';

/// Modal bottom sheet for configuring Chess clock, Fischer increment, and undo limit.
class RuleSettingsSheet extends ConsumerWidget {
  const RuleSettingsSheet({super.key});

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
      builder: (_) => const RuleSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final rules = ref.watch(matchRulesProvider);
    final notifier = ref.read(matchRulesProvider.notifier);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
              s.ruleSheetTitle,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: p.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.ruleSheetSubtitle,
              style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
            ),
            const SizedBox(height: 16),

            // 1. Chess Clock (Initial Minutes + Fischer Increment)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.chessClockSwitchTitle,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: p.inkPrimary,
                ),
              ),
              subtitle: Text(s.chessClockSwitchSubtitle),
              value: rules.useTimeLimit,
              onChanged: notifier.toggleTimeLimit,
            ),
            if (rules.useTimeLimit) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(
                  color: p.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.clockPresetsLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: MatchRules.presets.map((preset) {
                        final isSelected =
                            rules.initialTimeMinutes == preset.minutes &&
                                rules.incrementSeconds ==
                                    preset.incrementSeconds;
                        return ChoiceChip(
                          label: Text(preset.shortLabel),
                          selected: isSelected,
                          onSelected: (_) => notifier.applyPreset(preset),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.initialMinutesLabel,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                          ),
                        ),
                        Text(
                          s.minutesShort(rules.initialTimeMinutes),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: p.accentGold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: rules.initialTimeMinutes.toDouble(),
                      min: MatchRules.minMinutes.toDouble(),
                      max: MatchRules.maxMinutes.toDouble(),
                      divisions: MatchRules.maxMinutes - MatchRules.minMinutes,
                      activeColor: p.accentGold,
                      onChanged: (v) =>
                          notifier.setInitialTimeMinutes(v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.incrementSecondsLabel,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                          ),
                        ),
                        Text(
                          s.secondsShort(rules.incrementSeconds),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: p.accentGold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: rules.incrementSeconds.toDouble(),
                      min: MatchRules.minIncrementSeconds.toDouble(),
                      max: MatchRules.maxIncrementSeconds.toDouble(),
                      divisions: MatchRules.maxIncrementSeconds -
                          MatchRules.minIncrementSeconds,
                      activeColor: p.accentGold,
                      onChanged: (v) => notifier.setIncrementSeconds(v.round()),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 24),

            // 2. Undo limit
            Text(
              s.undoLimitSectionTitle,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: p.inkPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: UndoLimit.values.map((limit) {
                final selected = rules.undoLimit == limit;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: limit == UndoLimit.values.last ? 0 : 6,
                    ),
                    child: InkWell(
                      onTap: () => notifier.setUndoLimit(limit),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? p.primaryButtonBg : p.subtleSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? p.primaryButtonBg : p.cardBorder,
                          ),
                        ),
                        child: Text(
                          s.undoLimitLabel(limit),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? p.primaryButtonFg : p.inkPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.confirm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
