import '../models/news_article.dart';
import '../models/news_category.dart';
import '../models/news_source.dart';
import '../services/news_api_service.dart';

class NewsRepository {
  NewsRepository({NewsApiService? api}) : _api = api ?? NewsApiService();
  final NewsApiService _api;

  Future<List<NewsCategory>> categories() => _api.categories();
  Future<List<NewsSource>> sources(NewsCategory category) => _api.sources(category);
  Future<List<NewsArticle>> headlines(NewsCategory category, {String? sourceId}) =>
      _api.headlines(category: category, sourceId: sourceId);
  Future<List<NewsArticle>> search(String query) => _api.search(query);
  void dispose() => _api.dispose();
}
