import '../../data/models/post.dart';

abstract class PostState {}

class PostInitial extends PostState {}

class PostLoading extends PostState {
  final List<Post> currentPosts;
  final bool isLoadingMore;

  PostLoading({
    required this.currentPosts,
    this.isLoadingMore = false,
  });
}

class PostLoaded extends PostState {
  final List<Post> posts;
  final bool hasMore;
  final int currentPage;

  PostLoaded({
    required this.posts,
    required this.hasMore,
    required this.currentPage,
  });

  PostLoaded copyWith({
    List<Post>? posts,
    bool? hasMore,
    int? currentPage,
  }) {
    return PostLoaded(
      posts: posts ?? this.posts,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

class PostError extends PostState {
  final String message;
  final List<Post> currentPosts;
  final bool canRetry;

  PostError({
    required this.message,
    required this.currentPosts,
    this.canRetry = true,
  });
}