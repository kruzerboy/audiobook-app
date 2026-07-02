import 'package:audiobooks/resources/models/models.dart';
import 'package:audiobooks/resources/repository.dart';
import 'package:dio/dio.dart';

const _metadata = "https://archive.org/metadata/";
const _commonParams = "q=collection:(librivoxaudio)&fl=runtime,avg_rating,num_reviews,title,description,identifier,creator,date,downloads,subject,item_size";

const _latestBooksApi = "https://archive.org/advancedsearch.php?$_commonParams&sort[]=addeddate desc&output=json";

const _mostDownloaded = "https://archive.org/advancedsearch.php?$_commonParams&sort[]=downloads desc&rows=10&page=1&output=json";
const query="title:(secret tomb) AND collection:(librivoxaudio)";

class ArchiveApiProvider implements Source {
  final Dio dio;

  ArchiveApiProvider() : dio = Dio() {
    dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: true,
      requestBody: true,
      responseHeader: true,
      responseBody: false, // Turned off responseBody as it can be huge, but keeps error logging
      error: true,
    ));
  }

  @override
  Future<List<Book>> fetchBooks(int offset, int limit) async {
    final response = await dio.get("$_latestBooksApi&rows=$limit&page=${offset/limit + 1}");
    return Book.fromJsonArray(response.data['response']['docs']);
  }

  @override
  Future<List<AudioFile>> fetchAudioFiles(String? bookId) async {
    final response = await dio.get("$_metadata/$bookId/files");
    List<AudioFile> afiles = [];
    response.data["result"].forEach((item) {
      if(item["source"] == "original" && item["track"] != null) {
        item["book_id"] = bookId;
        afiles.add(AudioFile.fromJson(item));
      }
    });
    return afiles;
  }

  @override
  Future<List<Book>> topBooks() async {
    final response = await dio.get(_mostDownloaded);
    return Book.fromJsonArray(response.data['response']['docs']);
  }
}

final archiveApiProvider = ArchiveApiProvider();