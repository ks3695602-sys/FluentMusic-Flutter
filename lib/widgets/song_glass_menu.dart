/*
 *     Copyright (C) 2026 jaypakash sahu
 *
 *     FluentMusic is free software: you can redistribute it and/or modify
 *     it under the terms of the GNU General Public License as published by
 *     the Free Software Foundation, either version 3 of the License, or
 *     (at your option) any later version.
 *
 *     FluentMusic is distributed in the hope that it will be useful,
 *     but WITHOUT ANY WARRANTY; without even the implied warranty of
 *     MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *     GNU General Public License for more details.
 */

import 'dart:async';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:musify/extensions/l10n.dart';
import 'package:musify/main.dart';
import 'package:musify/mornye_player/routes/now_playing_route.dart';
import 'package:musify/mornye_player/screens/mornye_player_screen.dart';
import 'package:musify/services/common_services.dart';
import 'package:musify/services/playlist_download_service.dart';
import 'package:musify/services/router_service.dart';
import 'package:musify/services/settings_manager.dart';
import 'package:musify/utilities/flutter_toast.dart';
import 'package:musify/utilities/playlist_dialogs.dart';
import 'package:musify/widgets/glass/glass_sheet_style.dart';
import 'package:musify/widgets/glass/glass_toast.dart';

/// Builds the liquid-glass rows for a song menu.
///
/// The list is shared by the SongBar overflow button, the long-press menus on
/// Home cards and the player's header menu, so every entry point offers the
/// same actions in the same order.
List<Widget> buildSongGlassMenuItems({
  required BuildContext context,
  required dynamic song,
  required String ytid,
  required ValueNotifier<bool> songLikeStatus,
  required ValueNotifier<bool> songOfflineStatus,
  required ValueNotifier<bool> songDownloadStatus,
  required bool showQueueActions,
  bool isRecentSong = false,
  bool canRename = false,
  bool canRemove = false,
  bool showGoToArtist = false,
  bool showLike = true,
  bool showAddToPlaylist = true,
  bool showOffline = true,
  bool showConvertToVideo = true,
  VoidCallback? onRemove,
  FutureOr<void> Function()? onRename,
}) {
  final l10n = context.l10n!;
  final isLiked = songLikeStatus.value;
  final isOffline = songOfflineStatus.value;

  Future<void> run(String value) => handleSongMenuAction(
    context: context,
    value: value,
    song: song,
    ytid: ytid,
    songLikeStatus: songLikeStatus,
    songOfflineStatus: songOfflineStatus,
    songDownloadStatus: songDownloadStatus,
    onRemove: onRemove,
    onRename: onRename,
  );

  return [
    if (showQueueActions)
      GlassMenuItem(
        title: l10n.playNext,
        icon: const Icon(FluentIcons.receipt_play_24_regular),
        onTap: () => unawaited(run('play_next')),
      ),
    if (showGoToArtist)
      GlassMenuItem(
        title: l10n.goToArtist,
        icon: const Icon(FluentIcons.person_24_regular),
        onTap: () => unawaited(run('go_to_artist')),
      ),
    if (showQueueActions)
      GlassMenuItem(
        title: l10n.addToQueue,
        icon: const Icon(FluentIcons.text_bullet_list_add_24_regular),
        onTap: () => unawaited(run('add_to_queue')),
      ),
    if (showLike && !offlineMode.value)
      GlassMenuItem(
        title: isLiked ? l10n.removeFromLikedSongs : l10n.addToLikedSongs,
        icon: Icon(isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart),
        isSelected: isLiked,
        onTap: () => unawaited(run('like')),
      ),
    if (canRename)
      GlassMenuItem(
        title: l10n.renameSong,
        icon: const Icon(FluentIcons.edit_24_regular),
        onTap: () => unawaited(run('rename')),
      ),
    if (canRemove)
      GlassMenuItem(
        title: l10n.removeFromPlaylist,
        icon: const Icon(FluentIcons.delete_24_regular),
        isDestructive: true,
        onTap: () => unawaited(run('remove')),
      ),
    if (showAddToPlaylist && !offlineMode.value)
      GlassMenuItem(
        title: l10n.addToPlaylist,
        icon: const Icon(FluentIcons.album_add_24_regular),
        onTap: () => unawaited(run('add_to_playlist')),
      ),
    if (isRecentSong)
      GlassMenuItem(
        title: l10n.removeFromRecentlyPlayed,
        icon: const Icon(FluentIcons.history_24_regular),
        onTap: () => unawaited(run('remove_from_recents')),
      ),
    if (showOffline && (!offlineMode.value || isOffline))
      GlassMenuItem(
        title: isOffline ? l10n.removeOffline : l10n.makeOffline,
        icon: Icon(
          isOffline
              ? FluentIcons.cloud_dismiss_24_regular
              : FluentIcons.cloud_arrow_down_24_regular,
        ),
        onTap: () => unawaited(run('offline')),
      ),
    if (showConvertToVideo && !offlineMode.value)
      GlassMenuItem(
        title: 'Convert to Video',
        icon: const Icon(FluentIcons.video_24_regular),
        onTap: () => unawaited(run('convert_to_video')),
      ),
  ];
}

/// Runs one action selected from a song menu.
Future<void> handleSongMenuAction({
  required BuildContext context,
  required String value,
  required dynamic song,
  required String ytid,
  required ValueNotifier<bool> songLikeStatus,
  required ValueNotifier<bool> songOfflineStatus,
  required ValueNotifier<bool> songDownloadStatus,
  VoidCallback? onRemove,
  FutureOr<void> Function()? onRename,
}) async {
  switch (value) {
    case 'play_next':
      await audioHandler.playNext(song);
      if (!context.mounted) return;
      showToast(
        context,
        context.l10n!.songAdded,
        duration: const Duration(seconds: 1),
      );
      break;
    case 'go_to_artist':
      final artistName = song is Map
          ? (song['artist']?.toString().trim() ?? '')
          : '';
      if (artistName.isEmpty) return;
      unawaited(
        context.push(
          '${NavigationManager.searchPath}/artist/${Uri.encodeComponent(artistName)}',
          extra: {'title': artistName, 'ytid': artistName},
        ),
      );
      break;
    case 'add_to_queue':
      await audioHandler.addToQueue(song);
      if (!context.mounted) return;
      showToast(
        context,
        context.l10n!.songAdded,
        duration: const Duration(seconds: 1),
      );
      break;
    case 'like':
      final newValue = !songLikeStatus.value;
      songLikeStatus.value = newValue;
      showGlassToast(
        context,
        newValue
            ? context.l10n!.addedToLikedSongs
            : context.l10n!.removedFromLikedSongs,
        icon: newValue
            ? FluentIcons.heart_24_filled
            : FluentIcons.heart_24_regular,
      );
      try {
        await updateSongLikeStatus(ytid, newValue, songData: song);
      } catch (e) {
        logger.log('Error updating song like status', error: e);
        songLikeStatus.value = !newValue;
      }
      break;
    case 'remove':
      onRemove?.call();
      break;
    case 'rename':
      await onRename?.call();
      break;
    case 'add_to_playlist':
      showAddToPlaylistDialog(context, song: song);
      break;
    case 'remove_from_recents':
      try {
        await removeFromRecentlyPlayed(ytid);
      } catch (e) {
        logger.log('Error removing from recently played', error: e);
      }
      break;
    case 'offline':
      await toggleSongOfflineStatus(
        context,
        song,
        ytid,
        songOfflineStatus,
        songDownloadStatus,
      );
      break;
    case 'convert_to_video':
      await convertSongToVideo(context, song, ytid);
      break;
  }
}

/// Finds the official music video for [song] and plays it in the queue.
///
/// [openPlayer] is false when the caller is already on the player; the queue
/// swap alone is enough there.
Future<void> convertSongToVideo(
  BuildContext context,
  dynamic song,
  String ytid, {
  bool openPlayer = true,
}) async {
  final title = song is Map ? song['title']?.toString() ?? '' : '';
  final artist = song is Map ? song['artist']?.toString() ?? '' : '';
  final duration = song is Map ? song['duration'] as int? : null;

  if (title.isEmpty || artist.isEmpty) {
    if (context.mounted) {
      showGlassToast(
        context,
        'Cannot find video: missing song info',
        icon: CupertinoIcons.exclamationmark_triangle,
      );
    }
    return;
  }

  showGlassToast(
    context,
    'Searching for music video...',
    icon: CupertinoIcons.search,
  );

  try {
    final video = await findMatchingVideo(
      title: title,
      artist: artist,
      durationSeconds: duration,
      excludeVideoId: ytid.isEmpty ? null : ytid,
    );

    if (video == null) {
      if (context.mounted) {
        showGlassToast(
          context,
          'No matching music video found',
          icon: CupertinoIcons.exclamationmark_triangle,
        );
      }
      return;
    }

    if (!context.mounted) return;

    unawaited(
      audioHandler.addPlaylistToQueue([video], replace: true, startIndex: 0),
    );
    if (openPlayer) {
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(NowPlayingRoute(child: const MornyePlayerScreen()));
    }
  } catch (e) {
    if (context.mounted) {
      showGlassToast(
        context,
        'Failed to convert to video',
        icon: CupertinoIcons.exclamationmark_triangle,
      );
    }
  }
}

/// Toggles whether [song] is stored on this device.
Future<void> toggleSongOfflineStatus(
  BuildContext context,
  dynamic song,
  String ytid,
  ValueNotifier<bool> songOfflineStatus,
  ValueNotifier<bool> songDownloadStatus,
) async {
  final originalValue = songOfflineStatus.value;

  try {
    final bool success;
    if (originalValue) {
      success = await OfflinePlaylistService().removeSongFromOfflineAndResync(
        ytid,
      );
      if (success && context.mounted) {
        showToast(context, context.l10n!.songRemovedFromOffline);
      }
    } else {
      songDownloadStatus.value = true;
      success = await makeSongOffline(song);
      if (success && context.mounted) {
        showToast(context, context.l10n!.songAddedToOffline);
      }
      songDownloadStatus.value = false;
    }

    if (!success) {
      songOfflineStatus.value = originalValue;
    }
  } catch (e) {
    songDownloadStatus.value = false;
    songOfflineStatus.value = originalValue;
    logger.log('Error toggling offline status', error: e);
    if (context.mounted) {
      showToast(context, context.l10n!.error);
    }
  }
}

/// Wraps any song card or row with a long-press liquid-glass action menu.
///
/// The child keeps its own tap handling untouched. A long press opens the menu
/// at the finger's position, using the same glass platter as the player.
class SongGlassMenu extends StatefulWidget {
  const SongGlassMenu({
    required this.song,
    required this.child,
    super.key,
    this.showQueueActions = true,
    this.isRecentSong = false,
    this.canRename = false,
    this.canRemove = false,
    this.showGoToArtist = false,
    this.showLike = true,
    this.showAddToPlaylist = true,
    this.showOffline = true,
    this.showConvertToVideo = true,
    this.onRemove,
    this.onRename,
    this.menuWidth = 268,
  });

  final dynamic song;
  final Widget child;
  final bool showQueueActions;
  final bool isRecentSong;
  final bool canRename;
  final bool canRemove;
  final bool showGoToArtist;
  final bool showLike;
  final bool showAddToPlaylist;
  final bool showOffline;
  final bool showConvertToVideo;
  final VoidCallback? onRemove;
  final FutureOr<void> Function()? onRename;
  final double menuWidth;

  @override
  State<SongGlassMenu> createState() => _SongGlassMenuState();
}

class _SongGlassMenuState extends State<SongGlassMenu> {
  final GlassMenuController _menuController = GlassMenuController();
  final ValueNotifier<bool> _songDownloadStatus = ValueNotifier(false);
  late final ValueNotifier<bool> _songLikeStatus;
  late final ValueNotifier<bool> _songOfflineStatus;
  late String _ytid;
  Offset? _pressPosition;

  @override
  void initState() {
    super.initState();
    _ytid = _songYtid(widget.song);
    _songLikeStatus = ValueNotifier(isSongAlreadyLiked(_ytid));
    _songOfflineStatus = ValueNotifier(isSongAlreadyOffline(_ytid));
    userLikedSongsList.addListener(_syncLikeStatus);
    userOfflineSongs.addListener(_syncOfflineStatus);
  }

  @override
  void didUpdateWidget(covariant SongGlassMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newYtid = _songYtid(widget.song);
    if (newYtid != _ytid) {
      _ytid = newYtid;
      _songLikeStatus.value = isSongAlreadyLiked(_ytid);
      _songOfflineStatus.value = isSongAlreadyOffline(_ytid);
    }
  }

  void _syncLikeStatus() {
    final newStatus = isSongAlreadyLiked(_ytid);
    if (_songLikeStatus.value != newStatus) {
      _songLikeStatus.value = newStatus;
    }
  }

  void _syncOfflineStatus() {
    final newStatus = isSongAlreadyOffline(_ytid);
    if (_songOfflineStatus.value != newStatus) {
      _songOfflineStatus.value = newStatus;
    }
  }

  @override
  void dispose() {
    userLikedSongsList.removeListener(_syncLikeStatus);
    userOfflineSongs.removeListener(_syncOfflineStatus);
    _songLikeStatus.dispose();
    _songOfflineStatus.dispose();
    _songDownloadStatus.dispose();
    super.dispose();
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    if (_ytid.isEmpty) return;
    setState(() => _pressPosition = details.localPosition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _menuController.open();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_songLikeStatus, _songOfflineStatus]),
      builder: (context, _) {
        final pressPosition = _pressPosition;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPressStart: _handleLongPressStart,
              child: widget.child,
            ),
            if (pressPosition != null)
              Positioned(
                left: pressPosition.dx,
                top: pressPosition.dy,
                width: 1,
                height: 1,
                child: GlassMenu(
                  controller: _menuController,
                  morphFromZero: true,
                  autoAdjustToScreen: true,
                  menuWidth: widget.menuWidth,
                  menuPadding: const EdgeInsets.all(8),
                  itemBorderRadius: 18,
                  maxStackHeight: MediaQuery.sizeOf(context).height * 0.62,
                  settings: glassSheetSettings(context),
                  menuSemanticLabel: 'Song options',
                  trigger: const SizedBox.expand(),
                  items: buildSongGlassMenuItems(
                    context: context,
                    song: widget.song,
                    ytid: _ytid,
                    songLikeStatus: _songLikeStatus,
                    songOfflineStatus: _songOfflineStatus,
                    songDownloadStatus: _songDownloadStatus,
                    showQueueActions: widget.showQueueActions,
                    isRecentSong: widget.isRecentSong,
                    canRename: widget.canRename,
                    canRemove: widget.canRemove,
                    showGoToArtist: widget.showGoToArtist,
                    showLike: widget.showLike,
                    showAddToPlaylist: widget.showAddToPlaylist,
                    showOffline: widget.showOffline,
                    showConvertToVideo: widget.showConvertToVideo,
                    onRemove: widget.onRemove,
                    onRename: widget.onRename,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  static String _songYtid(dynamic song) {
    return song is Map ? song['ytid']?.toString() ?? '' : '';
  }
}
