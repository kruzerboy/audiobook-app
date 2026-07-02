import 'package:audio_service/audio_service.dart';
import 'package:audiobooks/main.dart';
import 'package:audiobooks/pages/player_page.dart';
import 'package:flutter/material.dart';

import 'package:cached_network_image/cached_network_image.dart';

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({Key? key}) : super(key: key);

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  bool _isPlayerOpen = false;

  @override
  Widget build(BuildContext context) {
    if (_isPlayerOpen) return const SizedBox.shrink();

    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final mediaItem = snapshot.data;
        if (mediaItem == null) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () async {
            if (_isPlayerOpen) return;
            setState(() {
              _isPlayerOpen = true;
            });
            await showModalBottomSheet(
              context: navigatorKey.currentContext ?? context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              builder: (context) => const PlayerPage(),
            );
            if (mounted) {
              setState(() {
                _isPlayerOpen = false;
              });
            }
          },
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondaryContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, -3),
                )
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: mediaItem.artUri != null
                      ? CachedNetworkImage(
                          imageUrl: mediaItem.artUri.toString(),
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Icon(Icons.audiotrack),
                          errorWidget: (context, url, error) => const Icon(Icons.audiotrack),
                        )
                      : Icon(
                          Icons.audiotrack,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        mediaItem.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mediaItem.album ?? 'Unknown Audiobook',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StreamBuilder<bool>(
                  stream: audioHandler.playbackState.map((state) => state.playing),
                  builder: (context, playSnapshot) {
                    final playing = playSnapshot.data ?? false;
                    return IconButton(
                      icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill),
                      iconSize: 42,
                      color: Theme.of(context).colorScheme.primary,
                      onPressed: () {
                        if (playing) {
                          audioHandler.pause();
                        } else {
                          audioHandler.play();
                        }
                      },
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    audioHandler.stop();
                  },
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
