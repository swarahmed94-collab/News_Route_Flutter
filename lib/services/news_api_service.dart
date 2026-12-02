import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/news_article.dart';
import '../models/news_category.dart';
import '../models/news_source.dart';

class NewsApiService {
  NewsApiService({String? baseUrl, http.Client? client})
      : _baseUrl = baseUrl ?? defaultBaseUrl,
        _client = client ?? http.Client();
  final String _baseUrl;
  final http.Client _client;

  static String get defaultBaseUrl {
    const configured = String.fromEnvironment('NEWS_API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000'
        : 'http://127.0.0.1:8000';
  }

  Future<Map<String, dynamic>> _get(String path, Map<String, String> params) async {
    final uri = Uri.parse('${_baseUrl.replaceFirst(RegExp(r"/+$"), "")}$path')
        .replace(queryParameters: params);
    try {
      final response = await _client.get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 25));
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>) throw const FormatException('Invalid API response');
      if (response.statusCode != 200 || json['status'] != 'ok') {
        throw Exception(json['message'] ?? 'API error ${response.statusCode}');
      }
      return json;
    } on TimeoutException {
      throw Exception('News API timed out. Please retry.');
    } on http.ClientException {
      throw Exception('Cannot connect to News API. Start the backend and check its URL.');
    }
  }

  Future<List<NewsCategory>> categories() async {
    final json = await _get('/api/categories', {});
    final keys = (json['categories'] as List).cast<String>();
    return NewsCategory.all.where((category) => keys.contains(category.key)).toList();
  }

  Future<List<NewsSource>> sources(NewsCategory category) async {
    final json = await _get('/api/sources', {'category': category.key});
    return (json['sources'] as List).map((e) => NewsSource.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<NewsArticle>> headlines({required NewsCategory category, String? sourceId}) async {
    final json = await _get('/api/headlines', {'category': category.key, if (sourceId != null && sourceId.isNotEmpty) 'source': sourceId});
    return _articles(json);
  }

  Future<List<NewsArticle>> search(String query) async => _articles(await _get('/api/search', {'q': query}));
  List<NewsArticle> _articles(Map<String, dynamic> json) => (json['articles'] as List).map((e) => NewsArticle.fromJson(e as Map<String, dynamic>)).toList();
  void dispose() => _client.close();
}
