import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/platform_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../../features/settings/device_link_qr_panel.dart';
import '../../features/settings/device_link_scanner_screen.dart';
import '../../features/settings/youtube_login_linux.dart';
import '../../features/settings/youtube_login_webview.dart';
import '../../features/tv/widgets/tv_youtube_account_dialog.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/youtube_account_provider.dart';

/// Shared display label for YouTube Music account controls across shells.
String resolveYoutubeAccountLabel(
  BuildContext context,
  WidgetRef ref, {
  bool signInPromptWhenGuest = false,
}) {
  final l10n = AppLocalizations.of(context)!;
  final signedIn = ref.watch(youtubeAccountProvider).signedIn;
  if (!signedIn) {
    return signInPromptWhenGuest ? l10n.accountSignIn : l10n.account;
  }
  final info = ref.watch(youtubeAccountInfoProvider).asData?.value;
  return info?.name ?? l10n.accountSignedIn;
}

/// Circular YouTube Music avatar when signed in, or user icon when guest.
class YoutubeAccountAvatar extends ConsumerWidget {
  const YoutubeAccountAvatar({super.key, this.size = 24, this.iconColor});

  final double size;
  final Color? iconColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    if (!signedIn) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Icon(
            LucideIcons.user,
            size: math.min(size, 26),
            color: iconColor,
          ),
        ),
      );
    }

    final photoUrl = ref
        .watch(youtubeAccountInfoProvider)
        .asData
        ?.value
        ?.photoUrl;
    final colorScheme = Theme.of(context).colorScheme;

    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colorScheme.primary, width: 1.5),
        ),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: photoUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, _) => _FallbackSignedInIcon(size: size),
            errorWidget: (_, _, _) => _FallbackSignedInIcon(size: size),
          ),
        ),
      );
    }

    return _FallbackSignedInIcon(size: size);
  }
}

class _FallbackSignedInIcon extends StatelessWidget {
  const _FallbackSignedInIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.primary.withValues(alpha: 0.16),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.6)),
      ),
      alignment: Alignment.center,
      child: Icon(
        LucideIcons.userCheck,
        size: size * 0.6,
        color: colorScheme.primary,
      ),
    );
  }
}

/// Mobile AppBar action for Profile, YouTube Music account, and Settings.
class YoutubeAccountIconButton extends ConsumerWidget {
  const YoutubeAccountIconButton({super.key, this.isSelected = false});

  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return IconButton(
      key: const Key('youtube-account-appbar-button'),
      tooltip: l10n.profileAndSettings,
      style: isSelected
          ? IconButton.styleFrom(
              backgroundColor: cs.secondaryContainer.withValues(alpha: 0.5),
            )
          : null,
      onPressed: () => unawaited(YoutubeAccountSheet.show(context)),
      icon: const YoutubeAccountAvatar(size: 26),
    );
  }
}

/// Compact 48px rail button used in [TabletShell] and collapsed [WideShell].
class YoutubeAccountRailButton extends ConsumerWidget {
  const YoutubeAccountRailButton({
    super.key,
    this.buttonKey,
    this.isSelected = false,
  });

  final Key? buttonKey;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Tooltip(
        message: l10n.profileAndSettings,
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: TextButton(
            key: buttonKey,
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: isSelected
                  ? cs.secondaryContainer.withValues(alpha: 0.5)
                  : null,
              foregroundColor: isSelected ? cs.primary : cs.onSurface,
              padding: EdgeInsets.zero,
            ),
            onPressed: () => unawaited(YoutubeAccountSheet.show(context)),
            child: const YoutubeAccountAvatar(size: 24),
          ),
        ),
      ),
    );
  }
}

/// Sign-in method chosen on Linux before opening WebKitGTK or the QR dialog.
enum LinuxSignInMethod { webview, deviceLink }

Future<bool> _openYoutubeDirectSignInWithContainer(
  BuildContext context,
  ProviderContainer container,
) async {
  final l10n = AppLocalizations.of(context)!;
  final bool? ok;
  if (isLinux) {
    ok = await YoutubeLoginLinuxDialog.open(context);
  } else if (isAndroid) {
    ok = await YoutubeLoginWebView.open(context);
  } else {
    container
        .read(actionFeedbackProvider.notifier)
        .report(l10n.accountSignInUnavailable);
    return false;
  }
  if (ok == true && context.mounted) {
    container
        .read(actionFeedbackProvider.notifier)
        .report(l10n.accountSignedIn);
    return true;
  }
  return false;
}

/// Opens the platform-native YouTube sign-in flow (Android WebView or Linux
/// WebKitGTK) and reports feedback on completion.
Future<bool> openYoutubeDirectSignIn(BuildContext context, WidgetRef ref) =>
    _openYoutubeDirectSignInWithContainer(
      context,
      ProviderScope.containerOf(context, listen: false),
    );

/// Launches the platform-appropriate YouTube sign-in flow using a
/// [ProviderContainer] that outlives transient sheets or dialogs.
Future<void> startYoutubeSignInWithContainer(
  BuildContext context,
  ProviderContainer container,
) async {
  final l10n = AppLocalizations.of(context)!;
  if (container.read(isOfflineProvider)) {
    container
        .read(actionFeedbackProvider.notifier)
        .report(l10n.offlineNotification);
    return;
  }

  final isTv = container.read(isAndroidTvProvider);
  if (isTv) {
    await DeviceLinkQrPanel.showAsDialog(context);
    return;
  }

  if (isLinux) {
    final method = await YoutubeSignInMethodSheet.show(context);
    if (method == null || !context.mounted) return;
    switch (method) {
      case LinuxSignInMethod.webview:
        await _openYoutubeDirectSignInWithContainer(context, container);
      case LinuxSignInMethod.deviceLink:
        await DeviceLinkQrPanel.showAsDialog(context);
    }
    return;
  }

  await _openYoutubeDirectSignInWithContainer(context, container);
}

/// Launches the platform-appropriate YouTube sign-in flow.
Future<void> startYoutubeSignIn(BuildContext context, WidgetRef ref) =>
    startYoutubeSignInWithContainer(
      context,
      ProviderScope.containerOf(context, listen: false),
    );

/// Runs platform sign-in when guest, or opens the account details panel.
Future<void> handleYoutubeAccountTap(
  BuildContext context,
  WidgetRef ref,
) async {
  final signedIn = ref.read(youtubeAccountProvider).signedIn;
  if (signedIn) {
    await YoutubeAccountSheet.show(context);
    return;
  }

  await startYoutubeSignIn(context, ref);
}

/// Prompts for sign-out confirmation and signs out when confirmed.
Future<bool> confirmYoutubeSignOut(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.accountSignOut),
      content: Text(l10n.accountSignOutConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.accountSignOut),
        ),
      ],
    ),
  );
  if (confirm != true) return false;
  await ref.read(youtubeAccountProvider.notifier).signOut();
  return true;
}

/// Linux sign-in method chooser: bottom sheet below 1200px, dialog on wide.
class YoutubeSignInMethodSheet extends StatelessWidget {
  const YoutubeSignInMethodSheet({super.key, required this.isDialog});

  final bool isDialog;

  static Future<LinuxSignInMethod?> show(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= kExpandedBreakpoint) {
      return showDialog<LinuxSignInMethod>(
        context: context,
        useRootNavigator: true,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: const YoutubeSignInMethodSheet(isDialog: true),
          ),
        ),
      );
    }

    return showModalBottomSheet<LinuxSignInMethod>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const YoutubeSignInMethodSheet(isDialog: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, isDialog ? 16 : 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isDialog)
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.accountSignIn,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.accountSignInHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            tileColor: colorScheme.surfaceContainerHigh,
            leading: Icon(LucideIcons.logIn, color: colorScheme.primary),
            title: Text(l10n.accountLoginMethodWebview),
            subtitle: Text(l10n.accountLoginMethodWebviewHint),
            trailing: Icon(
              LucideIcons.chevronRight,
              color: colorScheme.onSurfaceVariant,
            ),
            onTap: () => Navigator.of(context).pop(LinuxSignInMethod.webview),
          ),
          const SizedBox(height: 10),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            tileColor: colorScheme.surfaceContainerHigh,
            leading: Icon(LucideIcons.qrCode, color: colorScheme.primary),
            title: Text(l10n.accountLoginUseQr),
            subtitle: Text(l10n.accountLoginMethodQrHint),
            trailing: Icon(
              LucideIcons.chevronRight,
              color: colorScheme.onSurfaceVariant,
            ),
            onTap: () =>
                Navigator.of(context).pop(LinuxSignInMethod.deviceLink),
          ),
        ],
      ),
    );
  }
}

/// Account details overlay: bottom sheet below 1200px, dialog on wide / TV.
class YoutubeAccountSheet extends ConsumerWidget {
  const YoutubeAccountSheet({super.key, required this.isDialog});

  final bool isDialog;

  static Future<void> show(BuildContext context) {
    final isTv = ProviderScope.containerOf(context).read(isAndroidTvProvider);
    if (isTv) {
      return showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierColor: Colors.black.withValues(alpha: 0.85),
        builder: (_) => const TvYoutubeAccountDialog(),
      );
    }

    if (MediaQuery.sizeOf(context).width >= kExpandedBreakpoint) {
      return showDialog<void>(
        context: context,
        useRootNavigator: true,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: const YoutubeAccountSheet(isDialog: true),
          ),
        ),
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const YoutubeAccountSheet(isDialog: false),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final info = ref.watch(youtubeAccountInfoProvider).asData?.value;
    final displayName = info?.name ?? l10n.accountSignedIn;
    final handle = info?.channelHandle;
    final email = info?.email;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, isDialog ? 16 : 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isDialog) ...[
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.profileAndSettings,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (signedIn)
            _SignedInProfileCard(
              displayName: displayName,
              handle: handle,
              email: email,
            )
          else
            _GuestProfileCard(isOffline: isOffline),
          const SizedBox(height: 12),
          ListTile(
            key: const Key('profile-hub-settings-tile'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: Icon(LucideIcons.settings, color: colorScheme.primary),
            title: Text(l10n.settingsLabel),
            trailing: Icon(
              LucideIcons.chevronRight,
              color: colorScheme.onSurfaceVariant,
            ),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.of(context).pop();
              router?.go('/settings');
            },
          ),
          if (signedIn && isAndroid)
            ListTile(
              enabled: !isOffline,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(
                LucideIcons.scanQrCode,
                color: isOffline
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.primary,
              ),
              title: Text(l10n.accountLinkDevice),
              subtitle: Text(l10n.accountLinkDeviceHint),
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                DeviceLinkScannerScreen.open(navigator.context);
              },
            ),
          if (signedIn)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(LucideIcons.logOut, color: colorScheme.error),
              title: Text(
                l10n.accountSignOut,
                style: TextStyle(color: colorScheme.error),
              ),
              onTap: () async {
                if (await confirmYoutubeSignOut(context, ref) &&
                    context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
        ],
      ),
    );
  }
}

class _SignedInProfileCard extends StatelessWidget {
  const _SignedInProfileCard({
    required this.displayName,
    required this.handle,
    required this.email,
  });

  final String displayName;
  final String? handle;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const YoutubeAccountAvatar(size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (handle != null && handle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    handle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (email != null && email!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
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
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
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
    );
  }
}

class _GuestProfileCard extends StatelessWidget {
  const _GuestProfileCard({required this.isOffline});

  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.accountGuestHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('profile-hub-signin-button'),
            onPressed: isOffline
                ? null
                : () async {
                    final nav = Navigator.of(context);
                    final container = ProviderScope.containerOf(
                      nav.context,
                      listen: false,
                    );
                    nav.pop();
                    await startYoutubeSignInWithContainer(
                      nav.context,
                      container,
                    );
                  },
            icon: const Icon(LucideIcons.logIn, size: 18),
            label: Text(l10n.accountSignIn),
          ),
        ],
      ),
    );
  }
}
