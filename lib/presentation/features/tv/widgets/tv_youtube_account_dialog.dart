import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../../../shared/widgets/youtube_account_button.dart';
import '../tv_metrics.dart';
import 'tv_focusable.dart';

/// 10-foot Android TV Profile & Settings Hub dialog (account/guest card,
/// Settings entry, and sign-in/sign-out actions).
class TvYoutubeAccountDialog extends ConsumerWidget {
  const TvYoutubeAccountDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final info = ref.watch(youtubeAccountInfoProvider).asData?.value;
    final isOffline = ref.watch(isOfflineProvider);
    final displayName = info?.name ?? l10n.accountSignedIn;
    final handle = info?.channelHandle;
    final email = info?.email;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Material(
          color: TvColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: TvColors.border),
          ),
          elevation: 16,
          clipBehavior: Clip.antiAlias,
          child: FocusScope(
            autofocus: true,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.profileAndSettings,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: TvColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (signedIn)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TvColors.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TvColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          const YoutubeAccountAvatar(size: 56),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: TvColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (handle != null && handle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    handle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                                if (email != null && email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: TvColors.textSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      LucideIcons.check,
                                      size: 14,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        l10n.accountSignedIn,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: TvColors.textSecondary,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TvColors.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TvColors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const YoutubeAccountAvatar(size: 48),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.profileGuestLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            color: TvColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.accountGuestHint,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: TvColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TvFocusable(
                            key: const Key('tv-profile-hub-signin-button'),
                            onSelect: isOffline
                                ? null
                                : () {
                                    final nav = Navigator.of(context);
                                    final container = ProviderScope.containerOf(
                                      nav.context,
                                      listen: false,
                                    );
                                    nav.pop();
                                    unawaited(
                                      startYoutubeSignInWithContainer(
                                        nav.context,
                                        container,
                                      ),
                                    );
                                  },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              decoration: BoxDecoration(
                                color: isOffline
                                    ? TvColors.surfaceButton.withValues(
                                        alpha: 0.5,
                                      )
                                    : colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.logIn,
                                    size: 18,
                                    color: isOffline
                                        ? TvColors.textSecondary
                                        : colorScheme.onPrimary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.accountSignIn,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: isOffline
                                          ? TvColors.textSecondary
                                          : colorScheme.onPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  TvFocusable(
                    key: const Key('tv-profile-hub-settings-button'),
                    autofocus: true,
                    onSelect: () {
                      final router = GoRouter.maybeOf(context);
                      Navigator.of(context).pop();
                      router?.go('/settings');
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: TvColors.surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: TvColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.settings,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.settingsLabel,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: TvColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            LucideIcons.chevronRight,
                            size: 18,
                            color: TvColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (signedIn)
                    Row(
                      children: [
                        Expanded(
                          child: TvFocusable(
                            key: const Key('tv-profile-hub-signout-button'),
                            onSelect: () async {
                              await ref
                                  .read(youtubeAccountProvider.notifier)
                                  .signOut();
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: colorScheme.error.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colorScheme.error.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.logOut,
                                    size: 18,
                                    color: colorScheme.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.accountSignOut,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colorScheme.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TvFocusable(
                            key: const Key('tv-profile-hub-close-button'),
                            onSelect: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: TvColors.surfaceButton,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: TvColors.borderSubtle,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                l10n.close,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: TvColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    TvFocusable(
                      key: const Key('tv-profile-hub-close-button'),
                      onSelect: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: TvColors.surfaceButton,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: TvColors.borderSubtle),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          l10n.close,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: TvColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
