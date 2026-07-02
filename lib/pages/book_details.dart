import 'package:audio_service/audio_service.dart';
import 'package:audiobooks/main.dart';
import 'package:audiobooks/resources/models/models.dart';
import 'package:audiobooks/resources/repository.dart';
import 'package:audiobooks/widgets/title.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'dart:async';
// import 'package:flutter_downloader/flutter_downloader.dart';


class DetailPage extends StatefulWidget {
  final Book book;
  const DetailPage(this.book, {Key? key}) : super(key: key);

  @override
  DetailPageState createState() {
    return DetailPageState();
  }
}

class DetailPageState extends State<DetailPage> {
  // var taskId;
  String? url;
  String? title;
  late bool toplay;
  late StreamSubscription<PlaybackState> playbackStateListner;

  /* _downloadBook() async{
    var path = await getApplicationDocumentsDirectory();
    taskId = await FlutterDownloader.enqueue(
      url: widget.book.id,
      savedDir: path.path,
      showNotification: true, // show download progress in status bar (for Android)
      openFileFromNotification: true, // click on notification to open downloaded file (for Android)
    );
    await FlutterDownloader.loadTasks();
  } */

  @override
  void initState() {
    super.initState();
    toplay = false;
    playbackStateListner = audioHandler.playbackState.listen((state) {
      if (state.processingState == AudioProcessingState.idle) {
        if (toplay) {
          // start();
          if (mounted) toplay = false;
        }
      }
    });
  }

  @override
  void dispose() {
    playbackStateListner.cancel();
    super.dispose();
  }

  Future<List<AudioFile>> _getRssFeeds() {
    return Repository().fetchAudioFiles(widget.book.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text(widget.book.title),
        ),
        body: Stack(
          children: <Widget>[
            CustomScrollView(
              slivers: <Widget>[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20.0, 20.0, 20.0, url != null ? 70 : 20),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          height: 120,
                          width: 80,
                          child: Hero(
                            tag: "${widget.book.id}_image",
                            child: CachedNetworkImage(
                                imageUrl: widget.book.image, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 20.0),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              BookTitle(widget.book.title),
                              Text(
                                "${widget.book.author}",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium!
                                    .copyWith(),
                              ),
                              const SizedBox(
                                height: 5.0,
                              ),
                              Text(
                                "Total time: ${widget.book.totalTime}",
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: 20),
                ),
                FutureBuilder(
                  future: _getRssFeeds(),
                  builder: (BuildContext context, AsyncSnapshot<List<AudioFile>> snapshot) {
                    if (snapshot.hasData) {
                      final audios = snapshot.data!;
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = audios[index];
                            return StreamBuilder<MediaItem?>(
                              stream: audioHandler.mediaItem,
                              builder: (context, mediaSnapshot) {
                                final currentMediaItem = mediaSnapshot.data;
                                final isPlaying = currentMediaItem?.id == item.url;
                                return ListTile(
                                  tileColor: isPlaying ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5) : null,
                                  title: Text(
                                    item.title ?? '',
                                    style: TextStyle(
                                      fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
                                      color: isPlaying ? Theme.of(context).colorScheme.primary : null,
                                    ),
                                  ),
                                  leading: Icon(
                                    isPlaying ? Icons.volume_up : Icons.play_circle_outline,
                                    color: isPlaying ? Theme.of(context).colorScheme.primary : null,
                                  ),
                                  onTap: () async {
                                    final mediaItems = audios
                                        .map((chapter) => MediaItem(
                                              id: chapter.url ?? '',
                                              album: widget.book.title,
                                              title: chapter.name ?? '',
                                              artUri: Uri.parse(widget.book.image),
                                              extras: {
                                                'url': chapter.url,
                                                'bookId': widget.book.id
                                              },
                                            ))
                                        .toList();

                                    final currentQueue = audioHandler.queue.value;
                                    final isSameQueue = currentQueue.isNotEmpty &&
                                        currentQueue.first.extras?['bookId'] == widget.book.id;

                                    if (!isSameQueue) {
                                      await audioHandler.updateQueue(mediaItems);
                                    }

                                    await audioHandler.skipToQueueItem(index);
                                    audioHandler.play();
                                    setState(() {
                                      url = item.url;
                                      title = item.title;
                                    });
                                  },
                                );
                              },
                            );
                          },
                          childCount: audios.length,
                        ),
                      );
                    } else {
                      return const SliverToBoxAdapter(
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                  },
                )
              ],
            ),
          ],
        ));
  }
}
