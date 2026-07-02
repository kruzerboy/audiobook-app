import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:audiobooks/main.dart';
import 'package:audiobooks/widgets/seek_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';

Timer? _sleepTimer;
class PlayerPage extends StatelessWidget {
  const PlayerPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Now Playing'),
        centerTitle: true,
      ),
      body: StreamBuilder<MediaItem?>(
        stream: audioHandler.mediaItem,
        builder: (context, snapshot) {
          final mediaItem = snapshot.data;
          if (mediaItem == null) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Album Art
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24.0),
                        child: _buildAlbumArt(mediaItem),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
                // Title & Album
                Text(
                  mediaItem.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  mediaItem.album ?? 'Unknown Album',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Seek Bar
                StreamBuilder<Duration>(
                  stream: AudioService.position,
                  builder: (context, posSnapshot) {
                    final position = posSnapshot.data ?? Duration.zero;
                    return SeekBar(
                      duration: mediaItem.duration ?? Duration.zero,
                      position: position,
                      onChangeEnd: (newPosition) {
                        audioHandler.seek(newPosition);
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),
                // Playback Controls
                StreamBuilder<bool>(
                  stream: audioHandler.playbackState.map((state) => state.playing),
                  builder: (context, playSnapshot) {
                    final playing = playSnapshot.data ?? false;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          iconSize: 48,
                          icon: const Icon(Icons.skip_previous),
                          onPressed: () {
                            audioHandler.skipToPrevious();
                          },
                        ),
                        IconButton(
                          iconSize: 80,
                          color: Theme.of(context).colorScheme.primary,
                          icon: Icon(playing
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_fill),
                          onPressed: () {
                            if (playing) {
                              audioHandler.pause();
                            } else {
                              audioHandler.play();
                            }
                          },
                        ),
                        IconButton(
                          iconSize: 48,
                          icon: const Icon(Icons.skip_next),
                          onPressed: () {
                            audioHandler.skipToNext();
                          },
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 32),
                // Secondary Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.timer_outlined),
                      onPressed: () {
                        _showSleepTimerMenu(context);
                      },
                    ),
                    StreamBuilder<double>(
                      stream: audioHandler.playbackState.map((state) => state.speed),
                      builder: (context, speedSnapshot) {
                        final speed = speedSnapshot.data ?? 1.0;
                        return TextButton(
                          onPressed: () {
                            double nextSpeed = speed + 0.25;
                            if (nextSpeed > 2.0) {
                              nextSpeed = 0.5;
                            }
                            audioHandler.setSpeed(nextSpeed);
                          },
                          child: Text('${speed}x', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        );
                      }
                    ),
                    IconButton(
                      icon: const Icon(Icons.list),
                      onPressed: () {
                        _showChapterList(context);
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showChapterList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Chapters',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<MediaItem>>(
                    stream: audioHandler.queue,
                    builder: (context, queueSnapshot) {
                      final queue = queueSnapshot.data ?? [];
                      if (queue.isEmpty) {
                        return const Center(child: Text('No chapters available.'));
                      }
                      
                      return StreamBuilder<MediaItem?>(
                        stream: audioHandler.mediaItem,
                        builder: (context, mediaSnapshot) {
                          final currentItem = mediaSnapshot.data;
                          
                          return ListView.builder(
                            controller: scrollController,
                            itemCount: queue.length,
                            itemBuilder: (context, index) {
                              final item = queue[index];
                              final isPlaying = currentItem?.id == item.id;
                              
                              return ListTile(
                                tileColor: isPlaying ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3) : null,
                                title: Text(
                                  item.title,
                                  style: TextStyle(
                                    fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
                                    color: isPlaying ? Theme.of(context).colorScheme.primary : null,
                                  ),
                                ),
                                leading: Icon(
                                  isPlaying ? Icons.volume_up : Icons.play_circle_outline,
                                  color: isPlaying ? Theme.of(context).colorScheme.primary : null,
                                ),
                                onTap: () {
                                  audioHandler.skipToQueueItem(index);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          );
                        }
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _setSleepTimer(BuildContext context, int minutes) {
    _sleepTimer?.cancel();
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        audioHandler.pause();
        _sleepTimer = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sleep timer set for $minutes minutes')),
      );
    } else {
      _sleepTimer = null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sleep timer cancelled')),
      );
    }
  }

  void _showSleepTimerMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Sleep Timer',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.timer_off),
                title: const Text('Off'),
                onTap: () {
                  _setSleepTimer(context, 0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('15 Minutes'),
                onTap: () {
                  _setSleepTimer(context, 15);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('30 Minutes'),
                onTap: () {
                  _setSleepTimer(context, 30);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('45 Minutes'),
                onTap: () {
                  _setSleepTimer(context, 45);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer),
                title: const Text('60 Minutes'),
                onTap: () {
                  _setSleepTimer(context, 60);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlbumArt(MediaItem mediaItem) {
    if (mediaItem.artUri != null) {
      return CachedNetworkImage(
        imageUrl: mediaItem.artUri.toString(),
        fit: BoxFit.cover,
        errorWidget: (context, url, error) =>
            const Icon(Icons.book, size: 80),
      );
    } else {
      return Container(
        color: Colors.grey.shade300,
        child: const Icon(Icons.audiotrack, size: 100, color: Colors.grey),
      );
    }
  }
}
