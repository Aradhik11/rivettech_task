import '../../data/models/post.dart';

abstract class PostRepository {
  Future<List<Post>> fetchPosts({required int page, required int limit});
}