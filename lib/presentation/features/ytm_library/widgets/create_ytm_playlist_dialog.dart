import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/ytm_library_notifier.dart';

import '../../playlist/providers/playlist_provider.dart';

/// Adaptive dialog/sheet to create or edit a YouTube Music playlist.
class CreateYtmPlaylistDialog extends ConsumerStatefulWidget {
  final String? editPlaylistId;
  final String? initialTitle;
  final String? initialDescription;
  final PlaylistPrivacy? initialPrivacy;
  final List<String> initialVideoIds;

  const CreateYtmPlaylistDialog._({
    this.editPlaylistId,
    this.initialTitle,
    this.initialDescription,
    this.initialPrivacy,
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

  static Future<bool?> showEdit(
    BuildContext context, {
    required String playlistId,
    required String initialTitle,
    String? initialDescription,
    PlaylistPrivacy? initialPrivacy,
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final child = CreateYtmPlaylistDialog._(
      editPlaylistId: playlistId,
      initialTitle: initialTitle,
      initialDescription: initialDescription,
      initialPrivacy: initialPrivacy,
    );
    return _present<bool>(context, isWide: isWide, child: child);
  }

  static Future<String?> showRename(
    BuildContext context, {
    required String playlistId,
    required String initialTitle,
  }) async {
    final ok = await showEdit(
      context,
      playlistId: playlistId,
      initialTitle: initialTitle,
    );
    return ok == true ? initialTitle : null;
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
  late final TextEditingController _descController;
  PlaylistPrivacy? _privacy;
  bool _userEditedDesc = false;
  bool _userEditedPrivacy = false;
  bool _hydratedDesc = false;
  bool _hydratedPrivacy = false;
  String? _resolvedInitialDesc;
  PlaylistPrivacy? _resolvedInitialPrivacy;
  bool _submitting = false;

  bool get _isEdit => widget.editPlaylistId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialTitle ?? '');
    _resolvedInitialDesc = widget.initialDescription;
    _descController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _resolvedInitialPrivacy = widget.initialPrivacy;
    _privacy = _isEdit ? widget.initialPrivacy : PlaylistPrivacy.private;
    if (widget.initialDescription != null) _hydratedDesc = true;
    if (widget.initialPrivacy != null) _hydratedPrivacy = true;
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

    if (_isEdit) {
      final desc = _descController.text.trim();
      final initialName = (widget.initialTitle ?? '').trim();
      final initialDesc = (_resolvedInitialDesc ?? '').trim();
      final titleChanged = name != initialName ? name : null;
      final descChanged =
          (_userEditedDesc || desc != initialDesc) && desc != initialDesc
          ? desc
          : null;
      final privacyChanged =
          _privacy != null && _privacy != _resolvedInitialPrivacy
          ? _privacy
          : null;

      if (titleChanged == null &&
          descChanged == null &&
          privacyChanged == null) {
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }

      final ok = await notifier.editPlaylist(
        widget.editPlaylistId!,
        title: titleChanged,
        description: descChanged,
        privacy: privacyChanged,
      );
      if (!mounted) return;
      ref
          .read(actionFeedbackProvider.notifier)
          .report(
            ok ? l10n.ytmPlaylistUpdated : l10n.ytmActionFailed,
            kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
          );
      Navigator.of(context).pop(ok);
      return;
    }

    final desc = _descController.text.trim();
    final createdId = await notifier.createPlaylist(
      name,
      privacy: _privacy ?? PlaylistPrivacy.private,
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

    if (_isEdit && (!_hydratedDesc || !_hydratedPrivacy) && !isOffline) {
      final cached = ref
          .watch(playlistProvider(widget.editPlaylistId!))
          .asData
          ?.value;
      if (cached != null) {
        if (!_hydratedDesc && !_userEditedDesc) {
          _hydratedDesc = true;
          _resolvedInitialDesc = cached.description;
          final fetchedDesc = cached.description ?? '';
          if (_descController.text != fetchedDesc) {
            _descController.text = fetchedDesc;
          }
        }
        if (!_hydratedPrivacy && !_userEditedPrivacy) {
          _hydratedPrivacy = true;
          _resolvedInitialPrivacy = cached.privacy;
          _privacy = cached.privacy;
        }
      }
    }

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
                  _isEdit ? l10n.ytmEditPlaylist : l10n.ytmCreatePlaylistTitle,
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
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.ytmPlaylistNameLabel,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.ytmPlaylistDescriptionLabel,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _userEditedDesc = true,
          ),
          const SizedBox(height: 16),
          Text(l10n.ytmPlaylistPrivacyLabel, style: theme.textTheme.labelLarge),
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
                      : (_) => setState(() {
                          _userEditedPrivacy = true;
                          _privacy = privacy;
                        }),
                ),
            ],
          ),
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
                    : Text(_isEdit ? l10n.save : l10n.createPlaylist),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
