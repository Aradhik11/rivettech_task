import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../domain/repositories/post_repository_interface.dart';
import '../models/post.dart';

class ApiPostRepository implements PostRepository {

  @override
  Future<List<Post>> fetchPosts({required int page, required int limit}) async {
    final start = page * limit;
    final url = Uri.parse(
        'https://jsonplaceholder.typicode.com/posts?_start=$start&_limit=$limit');

    print('Fetching URL: $url');

    try {
      final res = await http.get(
        url,
        headers: {
          'User-Agent': 'Flutter App',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      print('Response Status: ${res.statusCode}');
      print('Response Body Length: ${res.body.length}');

      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        final posts = data.map((json) => Post.fromJson(json)).toList();
        print('Successfully parsed ${posts.length} posts');
        return posts;
      } else {
        print('HTTP Error: ${res.statusCode} - ${res.body}');
        throw Exception('Failed to load data: ${res.statusCode}');
      }
    } catch (e) {
      print('Exception caught: $e');
      rethrow;
    }
  }
}