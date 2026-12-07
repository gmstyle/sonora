import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/platform_utils.dart';
import '../../../domain/models/media_cache_size.dart';
import '../../../domain/models/media_quality.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/export_backup_use_case_provider.dart';
import '../../providers/import_backup_use_case_provider.dart';
import '../../providers/library_notifier.dart';
import '../../providers/settings_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/update_notifier.dart';
import '../../providers/youtube_account_provider.dart';
import '../library/providers/library_provider.dart';
import '../search/providers/search_provider.dart';
import '../../shared/widgets/ask_icon.dart';
import '../../shared/widgets/mobile_shared_top_bar.dart';
import '../../shared/widgets/sonora_logo.dart';
import '../../shared/widgets/update_dialog.dart';
import '../../shared/widgets/youtube_account_button.dart';
import 'settings_shared.dart';
import 'providers/settings_category_provider.dart';
import 'widgets/local_sync_panel.dart';
import '../../providers/sync_provider.dart';
import '../../providers/equalizer_provider.dart';
import '../../providers/ask_llm_provider.dart';
import '../../../core/theme/brand_accent.dart';
import '../../../core/theme/sonora_pulse_tokens.dart';
import '../../../domain/models/artwork_style.dart';
import '../../../domain/models/ask_chat_models.dart';
import '../player/widgets/equalizer_panel.dart';
import 'device_link_qr_panel.dart';
import 'device_link_scanner_screen.dart';

class SettingsScreenContent extends ConsumerWidget {
  const SettingsScreenContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final topPadding = MobileTopBarScope.hasSharedTopBar(context)
        ? MobileTopBarScope.fullTopInset(context) + 12
        : 12.0;
    final batteryDisabled = isAndroid
        ? ref.watch(batteryOptimizationProvider).asData?.value
        : null;

    final aiSubtitle = settings.askNotificationsEnabled
        ? '${l10n.aiSettingsSubtitle} · ${l10n.settingsAiPulseActiveHint}'
        : l10n.aiSettingsSubtitle;

    _MobileCategoryEntry entryFor(SettingsCategory category) {
      switch (category) {
        case SettingsCategory.ai:
          return _MobileCategoryEntry(
            category: category,
            subtitleOverride: aiSubtitle,
          );
        case SettingsCategory.background:
          return _MobileCategoryEntry(
            category: category,
            badgeText: batteryDisabled == null
                ? null
                : (batteryDisabled
                      ? l10n.settingsBackgroundOptimizedBadge
                      : l10n.settingsBackgroundRestrictedBadge),
            badgeWarning: batteryDisabled == false,
          );
        default:
          return _MobileCategoryEntry(category: category);
      }
    }

    final children = <Widget>[const _AccountHeroCard()];
    for (final group in SettingsCategoryGroup.values) {
      final categories = group.categories
          .where(
            (c) =>
                c != SettingsCategory.account &&
                (c != SettingsCategory.background || isAndroid),
          )
          .toList(growable: false);
      if (categories.isEmpty) continue;

      if (group == SettingsCategoryGroup.about) {
        children.add(const SizedBox(height: 18));
        children.add(
          const SupportSonoraCard(variant: SupportSonoraCardVariant.compact),
        );
        children.add(const SizedBox(height: 14));
      } else {
        children.add(const SizedBox(height: 18));
        children.add(_MobileGroupLabel(group.getTitle(context)));
      }

      children.add(
        _MobileCategoryGroupCard(
          items: [for (final category in categories) entryFor(category)],
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        kCompactContentPadding,
        topPadding,
        kCompactContentPadding,
        24 + bottomPadding,
      ),
      children: children,
    );
  }
}

void _openCategoryScreen(
  BuildContext context,
  WidgetRef ref,
  SettingsCategory category,
) {
  ref.read(settingsCategoryProvider.notifier).select(category);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => SettingsCategoryScreen(category: category),
    ),
  );
}

class _AccountHeroCard extends ConsumerWidget {
  const _AccountHeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final account = ref.watch(youtubeAccountProvider);
    final signedIn = account.signedIn;
    final info = signedIn
        ? ref.watch(youtubeAccountInfoProvider).asData?.value
        : null;

    final title = signedIn
        ? (info?.name ?? l10n.accountSignedIn)
        : l10n.accountSignIn;
    final subtitle = signedIn
        ? (info?.email ?? info?.channelHandle ?? l10n.settingsAccountManageHint)
        : l10n.settingsAccountTapToSignIn;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kSettingsSectionRadius),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: kCompactContentPadding,
          vertical: 6,
        ),
        leading: YoutubeAccountAvatar(size: 42, iconColor: cs.primary),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () =>
            _openCategoryScreen(context, ref, SettingsCategory.account),
      ),
    );
  }
}

class _MobileGroupLabel extends StatelessWidget {
  const _MobileGroupLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _MobileCategoryEntry {
  const _MobileCategoryEntry({
    required this.category,
    this.subtitleOverride,
    this.badgeText,
    this.badgeWarning = false,
  });

  final SettingsCategory category;
  final String? subtitleOverride;
  final String? badgeText;
  final bool badgeWarning;
}

class _MobileCategoryGroupCard extends ConsumerWidget {
  const _MobileCategoryGroupCard({required this.items});

  final List<_MobileCategoryEntry> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kSettingsSectionRadius),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: kCompactContentPadding,
                vertical: 4,
              ),
              leading: items[i].category.buildIcon(color: cs.primary),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      items[i].category.getTitle(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (items[i].badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: items[i].badgeWarning
                            ? cs.errorContainer.withValues(alpha: 0.7)
                            : cs.secondaryContainer,
                        borderRadius: BorderRadius.circular(
                          SonoraPulseTokens.radiusPill,
                        ),
                      ),
                      child: Text(
                        items[i].badgeText!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: items[i].badgeWarning
                              ? cs.onErrorContainer
                              : cs.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Text(
                items[i].subtitleOverride ??
                    items[i].category.getSubtitle(context),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => _openCategoryScreen(context, ref, items[i].category),
            ),
          ],
        ],
      ),
    );
  }
}

class SettingsCategoryScreen extends StatelessWidget {
  final SettingsCategory category;

  const SettingsCategoryScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(category.getTitle(context)),
        centerTitle: false,
      ),
      body: SettingsCategoryContent(
        category: category,
        bottomPadding: bottomPadding,
      ),
    );
  }
}

class SettingsCategoryContent extends ConsumerWidget {
  final SettingsCategory category;
  final double bottomPadding;

  /// Optional header rendered above the first section (category header).
  final Widget? header;

  /// Overrides the scroll padding. Defaults to the mobile stack padding.
  final EdgeInsetsGeometry? padding;

  /// Caps the content column and centers it when set (wide document form).
  final double? contentMaxWidth;

  /// Extra gap between section groups in the split layouts.
  final double sectionSpacing;

  const SettingsCategoryContent({
    super.key,
    required this.category,
    this.bottomPadding = 0.0,
    this.header,
    this.padding,
    this.contentMaxWidth,
    this.sectionSpacing = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final sections = _sections(ref, settings, notifier);
    final children = <Widget>[];

    if (header != null) children.add(header!);
    for (var i = 0; i < sections.length; i++) {
      if (sectionSpacing > 0 && (i > 0 || header != null)) {
        children.add(SizedBox(height: sectionSpacing));
      }
      children.add(sections[i]);
    }

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );

    return SingleChildScrollView(
      padding: padding ?? EdgeInsets.only(bottom: 32 + bottomPadding),
      child: contentMaxWidth == null
          ? column
          : Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentMaxWidth!),
                child: column,
              ),
            ),
    );
  }

  List<Widget> _sections(
    WidgetRef ref,
    Settings settings,
    SettingsNotifier notifier,
  ) {
    switch (category) {
      case SettingsCategory.appearance:
        return [_AppearanceSection(settings: settings, notifier: notifier)];
      case SettingsCategory.playback:
        return [
          _PlaybackSection(settings: settings, notifier: notifier),
          _ContentSection(settings: settings, notifier: notifier),
          _ConnectionSection(settings: settings, notifier: notifier, ref: ref),
        ];
      case SettingsCategory.downloads:
        return [_DownloadSection(settings: settings, notifier: notifier)];
      case SettingsCategory.ai:
        return [const _AiSection()];
      case SettingsCategory.background:
        return [if (isAndroid) const _BatterySection()];
      case SettingsCategory.account:
        return [const _AccountSection()];
      case SettingsCategory.privacy:
        return [
          _PrivacySection(settings: settings, notifier: notifier, ref: ref),
        ];
      case SettingsCategory.backup:
        return [_BackupSection(ref: ref), _LocalSyncSection(ref: ref)];
      case SettingsCategory.about:
        return [
          _SupportSection(),
          _UpdatesSection(settings: settings, notifier: notifier, ref: ref),
          _AboutSection(),
        ];
    }
  }
}

// ── Appearance ───────────────────────────────────────────────────

class _AppearanceSection extends ConsumerWidget {
  final Settings settings;
  final SettingsNotifier notifier;

  const _AppearanceSection({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final current = settings.themeMode;
    const values = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];
    final labels = [
      AppLocalizations.of(context)!.system,
      AppLocalizations.of(context)!.light,
      AppLocalizations.of(context)!.dark,
    ];

    return SettingsSection(
      title: AppLocalizations.of(context)!.appearance,
      children: [
        if (!isTv)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: List.generate(
                values.length,
                (i) => ButtonSegment<ThemeMode>(
                  value: values[i],
                  label: Text(labels[i]),
                ),
              ),
              selected: {current},
              onSelectionChanged: (selected) =>
                  notifier.setThemeMode(selected.first),
            ),
          ),
        _BrandAccentPicker(
          selected: settings.brandAccent,
          onChanged: notifier.setBrandAccent,
        ),
        if (!isTv && (current == ThemeMode.dark || current == ThemeMode.system))
          SettingsSwitchTile(
            title: AppLocalizations.of(context)!.amoledDarkMode,
            subtitle: AppLocalizations.of(context)!.amoledDarkModeHint,
            value: settings.useAmoled,
            onChanged: notifier.setUseAmoled,
            icon: LucideIcons.moon,
          ),
        SettingsSwitchTile(
          title: AppLocalizations.of(context)!.reduceEffects,
          subtitle: AppLocalizations.of(context)!.reduceEffectsHint,
          value: settings.reduceEffects,
          onChanged: notifier.setReduceEffects,
          icon: LucideIcons.cpu,
        ),
        if (!isTv)
          SettingsDropdownTile(
            title: AppLocalizations.of(context)!.artworkStyle,
            subtitle: AppLocalizations.of(context)!.artworkStyleHint,
            value: settings.artworkStyle.storageValue,
            options: {
              ArtworkStyle.vinyl.storageValue: AppLocalizations.of(context)!
                  .artworkStyleVinyl,
              ArtworkStyle.pulse.storageValue: AppLocalizations.of(context)!
                  .artworkStylePulse,
              ArtworkStyle.bars.storageValue: AppLocalizations.of(context)!
                  .artworkStyleBars,
              ArtworkStyle.plain.storageValue: AppLocalizations.of(context)!
                  .artworkStylePlain,
            },
            icon: LucideIcons.disc,
            onChanged: (value) {
              if (value == null) return;
              notifier.setArtworkStyle(ArtworkStyle.fromStorage(value));
            },
          ),
      ],
    );
  }
}

class _BrandAccentPicker extends StatelessWidget {
  const _BrandAccentPicker({required this.selected, required this.onChanged});

  final BrandAccent selected;
  final ValueChanged<BrandAccent> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: const Icon(LucideIcons.palette),
      titleAlignment: ListTileTitleAlignment.titleHeight,
      title: Text(l10n.brandAccent),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.brandAccentHint),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final accent in BrandAccent.values)
                _AccentDot(
                  accent: accent,
                  selected: accent == selected,
                  label: _accentLabel(l10n, accent),
                  onTap: () => onChanged(accent),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _accentLabel(AppLocalizations l10n, BrandAccent accent) {
  return switch (accent) {
    BrandAccent.cyan => l10n.brandAccentCyan,
    BrandAccent.azure => l10n.brandAccentAzure,
    BrandAccent.indigo => l10n.brandAccentIndigo,
    BrandAccent.violet => l10n.brandAccentViolet,
    BrandAccent.fuchsia => l10n.brandAccentFuchsia,
    BrandAccent.rose => l10n.brandAccentRose,
    BrandAccent.red => l10n.brandAccentRed,
    BrandAccent.orange => l10n.brandAccentOrange,
    BrandAccent.amber => l10n.brandAccentAmber,
    BrandAccent.lime => l10n.brandAccentLime,
    BrandAccent.green => l10n.brandAccentGreen,
    BrandAccent.mint => l10n.brandAccentMint,
  };
}

class _AccentDot extends ConsumerStatefulWidget {
  const _AccentDot({
    required this.accent,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final BrandAccent accent;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  ConsumerState<_AccentDot> createState() => _AccentDotState();
}

class _AccentDotState extends ConsumerState<_AccentDot> {
  final FocusNode _node = FocusNode(debugLabel: 'brandAccentDot');
  bool _focused = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTv = ref.watch(isAndroidTvProvider);
    final colorScheme = Theme.of(context).colorScheme;
    // Do not use [colorScheme.primary] for the focus ring — it matches the
    // selected accent fill and disappears on TV.
    final focusRing = colorScheme.onSurface;
    final focusHalo = colorScheme.surface;
    final size = isTv ? 48.0 : 36.0;
    final checkSize = isTv ? 22.0 : 16.0;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: FocusableActionDetector(
          focusNode: _node,
          onShowFocusHighlight: (show) {
            if (_focused != show) setState(() => _focused = show);
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedScale(
              scale: _focused && isTv ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.all(_focused ? 4 : 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _focused ? focusRing : Colors.transparent,
                    width: _focused ? 3 : 0,
                  ),
                  boxShadow: _focused
                      ? [
                          BoxShadow(
                            color: focusHalo,
                            blurRadius: 0,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: focusRing.withValues(alpha: 0.45),
                            blurRadius: 14,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent.fill,
                    border: Border.all(
                      color: widget.selected && !_focused
                          ? colorScheme.onSurface
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: widget.selected
                      ? Icon(
                          LucideIcons.check,
                          size: checkSize,
                          color: widget.accent.ink,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Content ──────────────────────────────────────────────────────

class _ContentSection extends StatelessWidget {
  final Settings settings;
  final SettingsNotifier notifier;

  const _ContentSection({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: AppLocalizations.of(context)!.content,
      children: [
        SettingsDropdownTile(
          title: AppLocalizations.of(context)!.countryGl,
          value: settings.gl,
          options: kCountryCodes,
          icon: LucideIcons.globe,
          onChanged: (v) {
            if (v != null) notifier.setGl(v);
          },
        ),
        const Divider(height: 1),
        SettingsDropdownTile(
          title: AppLocalizations.of(context)!.languageHl,
          value: settings.hl,
          options: kLanguageCodes,
          icon: LucideIcons.languages,
          onChanged: (v) {
            if (v != null) notifier.setHl(v);
          },
        ),
      ],
    );
  }
}

// ── Playback ─────────────────────────────────────────────────────

class _PlaybackSection extends ConsumerWidget {
  final Settings settings;
  final SettingsNotifier notifier;

  const _PlaybackSection({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eqState = ref.watch(equalizerNotifierProvider);
    final l10n = AppLocalizations.of(context)!;

    String getPresetName(String key) {
      switch (key) {
        case 'flat':
          return l10n.presetFlat;
        case 'bass_boost':
          return l10n.presetBassBoost;
        case 'rock':
          return l10n.presetRock;
        case 'pop':
          return l10n.presetPop;
        case 'classical':
          return l10n.presetClassical;
        case 'vocal':
          return l10n.presetVocal;
        case 'custom':
          return l10n.presetCustom;
        default:
          return key;
      }
    }

    return SettingsSection(
      title: l10n.playback,
      children: [
        SettingsSliderTile(
          title: l10n.crossfade,
          subtitle: l10n.duration,
          value: settings.crossfadeSeconds.toDouble(),
          min: 0,
          max: 12,
          displayValue: (v) => '${v.round()}s',
          onChanged: (v) => notifier.setCrossfadeSeconds(v.round()),
        ),
        const Divider(height: 1),
        SettingsSwitchTile(
          title: l10n.restoreQueueOnStartup,
          value: settings.restoreQueueOnStartup,
          onChanged: notifier.setRestoreQueueOnStartup,
          icon: LucideIcons.rotateCcw,
        ),
        const Divider(height: 1),
        SettingsDropdownTile(
          title: l10n.streamAudioQuality,
          value: settings.streamAudioQuality.storageValue,
          icon: LucideIcons.audioLines,
          options: {
            MediaQuality.high.storageValue: l10n.qualityHigh,
            MediaQuality.mid.storageValue: l10n.qualityMid,
            MediaQuality.low.storageValue: l10n.qualityLow,
          },
          onChanged: (v) {
            if (v != null) {
              notifier.setStreamAudioQuality(MediaQuality.fromStorage(v));
            }
          },
        ),
        const Divider(height: 1),
        SettingsDropdownTile(
          title: l10n.mediaCacheSize,
          subtitle: l10n.mediaCacheSizeHint,
          value: settings.mediaCacheSize.storageValue,
          icon: LucideIcons.hardDrive,
          options: {
            for (final size in MediaCacheSize.values)
              size.storageValue: size.displayLabel,
          },
          onChanged: (v) {
            if (v != null) {
              notifier.setMediaCacheSize(MediaCacheSize.fromStorage(v));
            }
          },
        ),
        const Divider(height: 1),
        SettingsSwitchTile(
          title: l10n.autoPlayUpNext,
          subtitle: l10n.autoPlayUpNextHint,
          value: settings.autoPlayUpNext,
          onChanged: notifier.setAutoPlayUpNext,
          icon: LucideIcons.listVideo,
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: l10n.equalizer,
          subtitle: isLinux
              ? l10n.linuxEqualizerUnavailable
              : eqState.enabled
              ? '${l10n.onLabel} (${getPresetName(eqState.preset)})'
              : l10n.offLabel,
          icon: LucideIcons.sliders,
          onPressed: () => EqualizerPanel.show(context),
        ),
      ],
    );
  }
}

// ── Download ─────────────────────────────────────────────────────

class _DownloadSection extends ConsumerWidget {
  final Settings settings;
  final SettingsNotifier notifier;

  const _DownloadSection({required this.settings, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    return SettingsSection(
      title: AppLocalizations.of(context)!.downloadsSettings,
      children: [
        if (!isTv) ...[
          SettingsButtonTile(
            title: AppLocalizations.of(context)!.downloadFolder,
            subtitle:
                settings.downloadPath ??
                AppLocalizations.of(context)!.defaultLocation,
            icon: LucideIcons.folder,
            onPressed: () async {
              // ignore: deprecated_member_use
              final path = await FilePicker.getDirectoryPath();
              if (path != null) notifier.setDownloadPath(path);
            },
          ),
          const Divider(height: 1),
        ],
        SettingsSwitchTile(
          title: AppLocalizations.of(context)!.downloadOnlyOnWifi,
          value: settings.downloadOnlyOnWifi,
          onChanged: notifier.setDownloadOnlyOnWifi,
          icon: LucideIcons.wifi,
        ),
        const Divider(height: 1),
        SettingsDropdownTile(
          title: AppLocalizations.of(context)!.downloadQuality,
          value: settings.downloadQuality.storageValue,
          icon: LucideIcons.gauge,
          options: {
            MediaQuality.high.storageValue: AppLocalizations.of(context)!
                .qualityHigh,
            MediaQuality.mid.storageValue: AppLocalizations.of(context)!
                .qualityMid,
            MediaQuality.low.storageValue: AppLocalizations.of(context)!
                .qualityLow,
          },
          onChanged: (v) {
            if (v != null) {
              notifier.setDownloadQuality(MediaQuality.fromStorage(v));
            }
          },
        ),
      ],
    );
  }
}

// ── AI ───────────────────────────────────────────────────────────

class _AiSection extends ConsumerStatefulWidget {
  const _AiSection();

  @override
  ConsumerState<_AiSection> createState() => _AiSectionState();
}

class _AiSectionState extends ConsumerState<_AiSection> {
  late final TextEditingController _apiKeyController;
  late final TextEditingController _proxyUrlController;
  var _obscureKey = true;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _apiKeyController = TextEditingController(
      text: settings.deepseekApiKey ?? '',
    );
    _proxyUrlController = TextEditingController(
      text: settings.askProxyUrlOverride,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(askQuotaProvider.notifier).refresh());
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _proxyUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final caps = ref.watch(askCapabilitiesProvider).asData?.value;
    final quota = ref.watch(askQuotaProvider);
    final mode = caps?.backend ?? AskBackendMode.unconfigured;

    final String statusSubtitle;
    switch (mode) {
      case AskBackendMode.byok:
        statusSubtitle = l10n.aiDeepSeekStatusByok;
      case AskBackendMode.proxy:
        statusSubtitle = l10n.aiDeepSeekStatusProxy(
          quota.remaining < 0 ? 0 : quota.remaining,
          quota.limit <= 0 ? 30 : quota.limit,
        );
      case AskBackendMode.unconfigured:
        statusSubtitle = l10n.aiDeepSeekStatusUnconfigured;
    }

    return SettingsSection(
      title: l10n.aiSettings,
      children: [
        ListTile(
          leading: AskIcon(color: Theme.of(context).colorScheme.primary),
          title: Text(l10n.aiDeepSeekStatusTitle),
          subtitle: Text(statusSubtitle),
        ),
        if (mode == AskBackendMode.proxy) ...[
          const Divider(height: 1),
          ListTile(
            dense: true,
            leading: Icon(
              LucideIcons.heart,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(
              l10n.aiCommunitySupportNote,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: TextButton(
              onPressed: () => launchUrl(
                Uri.parse(kPaypalDonateUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(l10n.aiCommunitySupportAction),
            ),
          ),
        ],
        const Divider(height: 1),
        SettingsSwitchTile(
          title: l10n.aiUseTasteContextTitle,
          subtitle: l10n.aiUseTasteContextHint,
          value: settings.askUseTasteContext,
          onChanged: notifier.setAskUseTasteContext,
          icon: LucideIcons.brain,
        ),
        const Divider(height: 1),
        SettingsSwitchTile(
          title: l10n.aiDropsEnabledTitle,
          subtitle: l10n.aiDropsEnabledHint,
          value: settings.askDropsEnabled,
          onChanged: notifier.setAskDropsEnabled,
          icon: LucideIcons.zap,
        ),
        const Divider(height: 1),
        SettingsSwitchTile(
          title: l10n.aiNotificationsEnabledTitle,
          subtitle: l10n.aiNotificationsEnabledHint,
          value: settings.askNotificationsEnabled,
          onChanged: (value) async {
            if (value && isAndroid) {
              try {
                final status = await Permission.notification.status;
                if (!status.isGranted) {
                  await Permission.notification.request();
                }
              } catch (e) {
                debugPrint('Notification permission request failed: $e');
              }
            }
            await notifier.setAskNotificationsEnabled(value);
          },
          icon: LucideIcons.bell,
        ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(LucideIcons.keyRound),
          title: Text(l10n.aiDeepSeekApiKeyTitle),
          subtitle: Text(l10n.aiDeepSeekApiKeyHint),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: IconButton(
                icon: Icon(_obscureKey ? LucideIcons.eye : LucideIcons.eyeOff),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
          ),
        ),
        SettingsButtonTile(
          title: l10n.aiDeepSeekApiKeySave,
          icon: LucideIcons.save,
          onPressed: () async {
            await notifier.setDeepSeekApiKey(_apiKeyController.text);
            ref.invalidate(askLlmReadyProvider);
            ref.invalidate(askCapabilitiesProvider);
            ref
                .read(actionFeedbackProvider.notifier)
                .report(l10n.aiDeepSeekApiKeySaved);
          },
        ),
        if (settings.deepseekApiKey != null &&
            settings.deepseekApiKey!.isNotEmpty)
          SettingsButtonTile(
            title: l10n.aiDeepSeekApiKeyClear,
            icon: LucideIcons.trash2,
            onPressed: () async {
              _apiKeyController.clear();
              await notifier.setDeepSeekApiKey(null);
              ref.invalidate(askLlmReadyProvider);
              ref.invalidate(askCapabilitiesProvider);
              ref
                  .read(actionFeedbackProvider.notifier)
                  .report(l10n.aiDeepSeekApiKeyCleared);
            },
          ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(LucideIcons.server),
          title: Text(l10n.aiAskProxyUrlTitle),
          subtitle: Text(l10n.aiAskProxyUrlHint),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _proxyUrlController,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
              hintText: 'https://sonora-ask-proxy.<subdomain>.workers.dev',
            ),
          ),
        ),
        SettingsButtonTile(
          title: l10n.aiAskProxyUrlSave,
          icon: LucideIcons.check,
          onPressed: () async {
            await notifier.setAskProxyUrlOverride(_proxyUrlController.text);
            ref.invalidate(askLlmReadyProvider);
            ref.invalidate(askCapabilitiesProvider);
            ref
                .read(actionFeedbackProvider.notifier)
                .report(l10n.aiAskProxyUrlSaved);
          },
        ),
      ],
    );
  }
}

// ── Connection ───────────────────────────────────────────────────

class _ConnectionSection extends StatelessWidget {
  final Settings settings;
  final SettingsNotifier notifier;
  final WidgetRef ref;

  const _ConnectionSection({
    required this.settings,
    required this.notifier,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SettingsSection(
      title: l10n.connection,
      children: [
        SettingsSwitchTile(
          title: l10n.offlineMode,
          subtitle: l10n.offlineModeHint,
          value: settings.offlineMode,
          onChanged: (value) async {
            await notifier.setOfflineMode(value);
            if (!context.mounted) return;
            if (value) {
              ref
                  .read(actionFeedbackProvider.notifier)
                  .report(l10n.offlineModeKeepCurrentHint);
            }
          },
          icon: LucideIcons.wifiOff,
        ),
      ],
    );
  }
}

// ── Battery Optimization (Android) ───────────────────────────────

class _BatterySection extends ConsumerWidget {
  const _BatterySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final batteryAsync = ref.watch(batteryOptimizationProvider);

    final batteryDisabled = batteryAsync.value ?? false;

    return SettingsSection(
      title: l10n.batteryOptimization,
      children: [
        SettingsSwitchTile(
          title: l10n.disableBatteryOptimization,
          subtitle: l10n.disableBatteryOptimizationHint,
          value: batteryDisabled,
          icon: LucideIcons.batteryFull,
          onChanged: (_) async {
            await ref
                .read(settingsProvider.notifier)
                .requestDisableBatteryOptimization();
            ref.invalidate(batteryOptimizationProvider);
          },
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: l10n.manufacturerBatteryOptimization,
          subtitle: l10n.manufacturerBatteryOptimizationHint,
          icon: LucideIcons.leaf,
          onPressed: () async {
            await ref
                .read(settingsProvider.notifier)
                .requestDisableManufacturerOptimization();
          },
        ),
      ],
    );
  }
}

// ── Account (YouTube sign-in) ────────────────────────────────────

class _AccountSection extends ConsumerWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isTv = ref.watch(isAndroidTvProvider);
    final isOffline = ref.watch(isOfflineProvider);
    final account = ref.watch(youtubeAccountProvider);
    final signedIn = account.signedIn;
    final infoAsync = signedIn
        ? ref.watch(youtubeAccountInfoProvider)
        : const AsyncData(null);
    final info = infoAsync.asData?.value;
    final title = signedIn
        ? (info?.name ?? l10n.accountSignedIn)
        : l10n.accountGuest;
    final subtitle = !signedIn
        ? l10n.settingsAccountSubtitle
        : (info?.email ??
              info?.channelHandle ??
              (infoAsync.isLoading
                  ? l10n.accountSignedIn
                  : l10n.accountSignInHint));

    return SettingsSection(
      title: l10n.account,
      children: [
        ListTile(
          leading: YoutubeAccountAvatar(
            size: 40,
            iconColor: Theme.of(context).colorScheme.primary,
          ),
          title: Text(title),
          subtitle: Text(subtitle),
        ),
        const Divider(height: 1),
        if (!signedIn && (isAndroid || isLinux) && !isTv)
          SettingsButtonTile(
            title: l10n.accountSignIn,
            subtitle: l10n.accountSignInHint,
            icon: LucideIcons.logIn,
            onPressed: isOffline
                ? null
                : () => unawaited(openYoutubeDirectSignIn(context, ref)),
          ),
        if (!signedIn && isLinux && !isTv) const Divider(height: 1),
        if (!signedIn && (isLinux || isTv))
          SettingsButtonTile(
            title: l10n.accountLinkDevice,
            subtitle: l10n.deviceLinkQrHint,
            icon: LucideIcons.qrCode,
            onPressed: isOffline
                ? null
                : () => DeviceLinkQrPanel.showAsDialog(context),
          ),
        if (!signedIn && !isAndroid && !isLinux && !isTv)
          ListTile(
            leading: const Icon(LucideIcons.circleAlert),
            title: Text(l10n.accountSignInUnavailable),
          ),
        if (signedIn) ...[
          if (isAndroid && !isTv)
            SettingsButtonTile(
              title: l10n.accountLinkDevice,
              subtitle: l10n.accountLinkDeviceHint,
              icon: LucideIcons.scanQrCode,
              onPressed: isOffline
                  ? null
                  : () => DeviceLinkScannerScreen.open(context),
            ),
          if (isAndroid && !isTv) const Divider(height: 1),
          SettingsButtonTile(
            title: l10n.accountSignOut,
            icon: LucideIcons.logOut,
            onPressed: () => confirmYoutubeSignOut(context, ref),
          ),
        ],
      ],
    );
  }
}

// ── Privacy ──────────────────────────────────────────────────────

class _PrivacySection extends StatelessWidget {
  final Settings settings;
  final SettingsNotifier notifier;
  final WidgetRef ref;

  const _PrivacySection({
    required this.settings,
    required this.notifier,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: AppLocalizations.of(context)!.privacy,
      children: [
        SettingsSwitchTile(
          title: AppLocalizations.of(context)!.trackListeningHistory,
          value: settings.trackHistory,
          onChanged: notifier.setTrackHistory,
          icon: LucideIcons.history,
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: AppLocalizations.of(context)!.clearSearchHistory,
          icon: LucideIcons.searchX,
          onPressed: () => _clearSearchHistory(context),
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: AppLocalizations.of(context)!.clearListeningHistory,
          icon: LucideIcons.trash2,
          onPressed: () => _clearListeningHistory(context),
        ),
      ],
    );
  }

  Future<void> _clearSearchHistory(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.clearSearchHistory),
        content: Text(AppLocalizations.of(context)!.clearSearchHistoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.clear),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(libraryNotifierProvider.notifier).clearSearchHistory();
      if (context.mounted) {
        ref.invalidate(recentSearchesProvider);
        ref
            .read(actionFeedbackProvider.notifier)
            .report(AppLocalizations.of(context)!.searchHistoryCleared);
      }
    }
  }

  Future<void> _clearListeningHistory(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.clearListeningHistory),
        content: Text(AppLocalizations.of(context)!.clearSearchHistoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.clear),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(libraryNotifierProvider.notifier).clearHistory();
      if (context.mounted) {
        ref.invalidate(libraryHistoryProvider);
        ref
            .read(actionFeedbackProvider.notifier)
            .report(AppLocalizations.of(context)!.listeningHistoryCleared);
      }
    }
  }
}

// ── Backup ───────────────────────────────────────────────────────

class _BackupSection extends StatelessWidget {
  final WidgetRef ref;

  const _BackupSection({required this.ref});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SettingsSection(
      title: l10n.backupRestore,
      children: [
        SettingsButtonTile(
          title: l10n.exportData,
          subtitle: l10n.exportDataHint,
          icon: LucideIcons.fileUp,
          onPressed: () => _exportData(context),
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: l10n.importData,
          subtitle: l10n.importDataHint,
          icon: LucideIcons.fileDown,
          onPressed: () => _importData(context),
        ),
      ],
    );
  }

  Future<void> _exportData(BuildContext context) async {
    try {
      final settings = ref.read(settingsProvider);
      final equalizer = ref.read(equalizerNotifierProvider);
      final useCase = ref.read(exportBackupUseCaseProvider);
      final settingsMap = <String, dynamic>{
        ...settings.toBackupMap(),
        ...equalizer.toBackupMap(),
      };
      final path = await useCase.execute(settings: settingsMap);

      if (!context.mounted) return;

      if (Platform.isLinux) {
        final dir = await getDownloadsDirectory();
        final destDir = Directory('${dir?.path}/Sonora');
        if (!await destDir.exists()) await destDir.create(recursive: true);
        final file = File(path);
        final destPath =
            '${destDir.path}/sonora-backup-${DateTime.now().millisecondsSinceEpoch}.zip';
        await file.copy(destPath);
        if (context.mounted) {
          ref
              .read(actionFeedbackProvider.notifier)
              .report(AppLocalizations.of(context)!.backupSaved(destPath));
        }
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: AppLocalizations.of(context)!.appTitle,
          ),
        );
        if (context.mounted) {
          ref
              .read(actionFeedbackProvider.notifier)
              .report(AppLocalizations.of(context)!.backupExportedSuccessfully);
        }
      }
    } catch (e) {
      debugPrint('Export failed: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.exportFailed,
              kind: FeedbackKind.error,
            );
      }
    }
  }

  Future<void> _importData(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      final path = file?.path;
      if (path == null) return;
      if (!context.mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.importBackup),
          content: Text(AppLocalizations.of(context)!.importBackupConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppLocalizations.of(context)!.import),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final useCase = ref.read(importBackupUseCaseProvider);
      final importedSettings = await useCase.execute(path);

      ref.invalidate(libraryNotifierProvider);
      ref.invalidate(likedSongsProvider);
      ref.invalidate(followedArtistsProvider);
      ref.invalidate(likedAlbumsProvider);
      ref.invalidate(likedPlaylistsProvider);
      ref.invalidate(likedPodcastsProvider);
      ref.invalidate(playlistsProvider);
      ref.invalidate(libraryHistoryProvider);

      if (importedSettings != null && context.mounted) {
        await ref
            .read(settingsProvider.notifier)
            .applyBackupMap(importedSettings);
        await ref
            .read(equalizerNotifierProvider.notifier)
            .applyBackupMap(importedSettings);
      }

      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(AppLocalizations.of(context)!.backupImportedSuccessfully);
      }
    } catch (e) {
      debugPrint('Import failed: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.importFailed,
              kind: FeedbackKind.error,
            );
      }
    }
  }
}

class _LocalSyncSection extends StatelessWidget {
  final WidgetRef ref;

  const _LocalSyncSection({required this.ref});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final isOffline = ref.watch(isOfflineProvider);

    return SettingsSection(
      title: l10n.localSync,
      children: [
        SettingsSwitchTile(
          title: l10n.localSyncEnabled,
          subtitle: l10n.localSyncEnabledHint,
          value: settings.localSyncEnabled,
          icon: LucideIcons.wifi,
          onChanged: (value) =>
              ref.read(settingsProvider.notifier).setLocalSyncEnabled(value),
        ),
        if (settings.localSyncEnabled) ...[
          const Divider(height: 1),
          SettingsSwitchTile(
            title: l10n.localSyncAutoEnabled,
            subtitle: l10n.localSyncAutoEnabledHint,
            value: settings.localSyncAutoEnabled,
            icon: LucideIcons.refreshCw,
            onChanged: (value) => ref
                .read(settingsProvider.notifier)
                .setLocalSyncAutoEnabled(value),
          ),
          const Divider(height: 1),
          SettingsDropdownTile(
            title: l10n.playlistConflictStrategy,
            value: settings.playlistConflictStrategy,
            icon: LucideIcons.gitMerge,
            options: {
              'merge': l10n.conflictStrategyMerge,
              'keepBoth': l10n.conflictStrategyKeepBoth,
              'overwrite': l10n.conflictStrategyOverwrite,
            },
            onChanged: (value) {
              if (value != null) {
                ref
                    .read(settingsProvider.notifier)
                    .setPlaylistConflictStrategy(value);
              }
            },
          ),
        ],
        const Divider(height: 1),
        SettingsButtonTile(
          title: l10n.localSync,
          subtitle: l10n.syncNowHint,
          icon: LucideIcons.refreshCw,
          onPressed: isOffline ? null : () => LocalSyncPanel.show(context),
        ),
        if (settings.localSyncEnabled) ...[
          const Divider(height: 1),
          SettingsButtonTile(
            title: l10n.resetPairedDevices,
            subtitle: l10n.resetPairedDevicesDesc,
            icon: LucideIcons.trash2,
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(l10n.resetPairedDevicesConfirmTitle),
                  content: Text(l10n.resetPairedDevicesConfirmMsg),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(l10n.confirm),
                    ),
                  ],
                ),
              );
              if (confirm != true) return;

              await ref
                  .read(syncNotifierProvider.notifier)
                  .clearPairedDevices();
              if (context.mounted) {
                ref
                    .read(actionFeedbackProvider.notifier)
                    .report(l10n.resetPairedDevicesSuccess);
              }
            },
          ),
        ],
      ],
    );
  }
}

// ── Updates ──────────────────────────────────────────────────────

class _UpdatesSection extends ConsumerWidget {
  final Settings settings;
  final SettingsNotifier notifier;

  const _UpdatesSection({
    required this.settings,
    required this.notifier,
    required this.ref,
  });

  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    return SettingsSection(
      title: AppLocalizations.of(context)!.updates,
      children: [
        SettingsSwitchTile(
          title: AppLocalizations.of(context)!.checkOnStartup,
          subtitle: AppLocalizations.of(context)!.checkOnStartupHint,
          value: settings.checkUpdatesOnStartup,
          onChanged: notifier.setCheckUpdatesOnStartup,
          icon: LucideIcons.refreshCw,
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: AppLocalizations.of(context)!.checkNow,
          icon: LucideIcons.refreshCw,
          onPressed: isOffline ? null : () => _checkUpdates(context, ref),
        ),
      ],
    );
  }

  void _checkUpdates(BuildContext context, WidgetRef ref) {
    ref.read(updateProvider.notifier).reset();
    ref.read(updateProvider.notifier).checkForUpdate();
    _showUpdateDialog(context);
  }

  void _showUpdateDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const UpdateDialog(),
    );
  }
}

// ── Support ──────────────────────────────────────────────────────

class _SupportSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isCompact =
        SettingsSectionStyleScope.of(context) == SettingsSectionStyle.compact;
    return Padding(
      padding: isCompact
          ? const EdgeInsets.fromLTRB(
              kCompactContentPadding,
              kCompactContentPadding,
              kCompactContentPadding,
              8,
            )
          : EdgeInsets.zero,
      child: const SupportSonoraCard(variant: SupportSonoraCardVariant.hero),
    );
  }
}

// ── About ────────────────────────────────────────────────────────

class _AboutSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: AppLocalizations.of(context)!.about,
      children: [
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final version = snapshot.data?.version ?? '...';
            final buildNumber = snapshot.data?.buildNumber ?? '...';
            return ListTile(
              leading: const SonoraLogo.icon(24),
              title: Text(AppLocalizations.of(context)!.appVersion),
              subtitle: Text('$version+$buildNumber'),
            );
          },
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: AppLocalizations.of(context)!.licenses,
          icon: LucideIcons.fileText,
          onPressed: () => showLicensePage(
            context: context,
            applicationName: AppLocalizations.of(context)!.appTitle,
            applicationLegalese: 'GPL-3.0-only — $kGitHubRepoUrl',
          ),
        ),
        const Divider(height: 1),
        SettingsButtonTile(
          title: AppLocalizations.of(context)!.gitHubRepository,
          icon: LucideIcons.code2,
          subtitle: kGitHubRepoUrl,
          onPressed: () => launchUrl(
            Uri.parse(kGitHubRepoUrl),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }
}
