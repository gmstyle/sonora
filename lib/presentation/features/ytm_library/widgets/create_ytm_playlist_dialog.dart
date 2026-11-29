import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/ytm_library_notifier.dart';

/// Adaptive dialog/sheet to create or rename a YouTube Music playlist.
class CreateYtmPlaylistDialog extends ConsumerStatefulWidget {
  final String? renamePlaylistId;
  final String? initialTitle;
  final List<String> initialVideoIds;

  const CreateYtmPlaylistDialog._({
    this.renamePlaylistId,
    this.initialTitle,
    this.initialVideoIds = const [],
  });

  static Future<String?> showCreate(
    BuildContext context, {
    List<String> initialVideoIds = const [],
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final child = CreateYtmPlaylistDialog._(initialVideoIds: initialVideoIds);
    return _present<String>(context, isWide: isWide, child: child);
  }

  static Future<String?> showRename(
    BuildContext context, {
    required String playlistId,
    required String initialTitle,
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final child = CreateYtmPlaylistDialog._(
      renamePlaylistId: playlistId,
      initialTitle: initialTitle,
    );
    return _present<String>(context, isWide: isWide, child: child);
  }

  static Future<T?> _present<T>(
    BuildContext context, {
    required bool isWide,
    required Widget child,
  }) {
    if (isWide) {
      return showDialog<T>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      );
    }
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => child,
    );
  }

  @override
  ConsumerState<CreateYtmPlaylistDialog> createState() =>
      _CreateYtmPlaylistDialogState();
}

class _CreateYtmPlaylistDialogState
    extends ConsumerState<CreateYtmPlaylistDialog> {
  late final TextEditingController _nameController;
  final TextEditingController _descController = TextEditingController();
  PlaylistPrivacy _privacy = PlaylistPrivacy.private;
  bool _submitting = false;

  bool get _isRename => widget.renamePlaylistId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialTitle ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() => _submitting = true);

    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(ytmLibraryActionsProvider.notifier);

    if (_isRename) {
      final ok = await notifier.renamePlaylist(widget.renamePlaylistId!, name);
      if (!mounted) return;
      ref
          .read(actionFeedbackProvider.notifier)
          .report(
            ok ? l10n.ytmPlaylistRenamed : l10n.ytmActionFailed,
            kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
          );
      Navigator.of(context).pop(ok ? name : null);
      return;
    }

    final desc = _descController.text.trim();
    final createdId = await notifier.createPlaylist(
      name,
      privacy: _privacy,
      videoIds: widget.initialVideoIds,
      description: desc.isEmpty ? null : desc,
    );
    if (!mounted) return;
    final ok = createdId != null && createdId.isNotEmpty;
    ref
        .read(actionFeedbackProvider.notifier)
        .report(
          ok ? l10n.ytmPlaylistCreated : l10n.ytmActionFailed,
          kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
        );
    Navigator.of(context).pop(ok ? createdId : null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isOffline = ref.watch(isOfflineProvider);
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + (isWide ? 0 : bottomInset)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isRename
                      ? l10n.ytmRenamePlaylist
                      : l10n.ytmCreatePlaylistTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isWide)
                IconButton(
                  icon: const Icon(LucideIcons.x),
                  onPressed: _submitting ? null : () => Navigator.pop(context),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            autofocus: true,
            textInputAction: _isRename
                ? TextInputAction.done
                : TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.ytmPlaylistNameLabel,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) {
              if (_isRename) _submit();
            },
            onChanged: (_) => setState(() {}),
          ),
          if (!_isRename) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.ytmPlaylistDescriptionLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.ytmPlaylistPrivacyLabel,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final privacy in PlaylistPrivacy.values)
                  ChoiceChip(
                    label: Text(switch (privacy) {
                      PlaylistPrivacy.private => l10n.ytmPrivacyPrivate,
                      PlaylistPrivacy.unlisted => l10n.ytmPrivacyUnlisted,
                      PlaylistPrivacy.public => l10n.ytmPrivacyPublic,
                    }),
                    selected: _privacy == privacy,
                    onSelected: _submitting
                        ? null
                        : (_) => setState(() => _privacy = privacy),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _submitting ? null : () => Navigator.pop(context),
                child: Text(l10n.cancel),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed:
                    _submitting ||
                        isOffline ||
                        _nameController.text.trim().isEmpty
                    ? null
                    : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isRename ? l10n.save : l10n.createPlaylist),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
