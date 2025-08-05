import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../data/repositories/api_post_repository.dart';
import '../../domain/repositories/post_repository_interface.dart';
import '../../shared/states/post_states.dart';
import '../../shared/config/pagination_config.dart';
import '../../shared/exceptions/app_exceptions.dart';
import '../../data/models/post.dart';


class PostNotifier extends StateNotifier<PostState> {

  final PostRepository _repository;
  final int _limit;

  int _currentPage = 0;
  int _retryCount = 0;
  Timer? _debounceTimer;

  PostNotifier({
    required PostRepository repository,
    int limit = PaginationConfig.defaultLimit,
  }) : _repository = repository,
        _limit = limit,
        super(PostInitial());

  // Computed properties for easy access in UI
  List<Post> get posts {
    final currentState = state;
    if (currentState is PostLoaded) return currentState.posts;
    if (currentState is PostLoading) return currentState.currentPosts;
    if (currentState is PostError) return currentState.currentPosts;
    return [];
  }

  bool get isLoading {
    return state is PostLoading;
  }

  bool get isLoadingMore {
    final currentState = state;
    return currentState is PostLoading && currentState.isLoadingMore;
  }

  bool get hasMore {
    final currentState = state;
    if (currentState is PostLoaded) return currentState.hasMore;
    return true;
  }

  bool get hasError {
    return state is PostError;
  }

  String? get errorMessage {
    final currentState = state;
    if (currentState is PostError) return currentState.message;
    return null;
  }

  Future<void> loadInitialPosts() async {
    if (state is PostLoading) return;

    state = PostLoading(currentPosts: []);
    _currentPage = 0;

    try {
      final posts = await _fetchPostsWithRetry();

      state = PostLoaded(
        posts: posts,
        hasMore: posts.length == _limit,
        currentPage: _currentPage,
      );

      print('State updated with ${posts.length} posts');
      print('First post title: ${posts.isNotEmpty ? posts[0].title : "No posts"}');

      if (posts.isNotEmpty) {
        _currentPage++;
      }

      _retryCount = 0;
    } catch (e) {
      state = PostError(
        message: _getErrorMessage(e),
        currentPosts: [],
      );
    }
  }

  // Load more posts with debouncing
  Future<void> loadMorePosts() async {
    if (!hasMore || isLoading) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _loadMorePostsInternal();
    });
  }

  Future<void> _loadMorePostsInternal() async {
    final currentState = state;
    if (currentState is! PostLoaded) return;

    state = PostLoading(
      currentPosts: currentState.posts,
      isLoadingMore: true,
    );

    try {
      final newPosts = await _fetchPostsWithRetry();

      final allPosts = [...currentState.posts, ...newPosts];

      state = PostLoaded(
        posts: allPosts,
        hasMore: newPosts.length == _limit,
        currentPage: _currentPage,
      );

      if (newPosts.isNotEmpty) {
        _currentPage++;
      }

      _retryCount = 0;
    } catch (e) {
      state = PostError(
        message: _getErrorMessage(e),
        currentPosts: currentState.posts,
      );
    }
  }

  Future<void> retry() async {
    final currentState = state;
    if (currentState is! PostError) return;

    if (currentState.currentPosts.isEmpty) {
      await loadInitialPosts();
    } else {
      await loadMorePosts();
    }
  }

  Future<void> refresh() async {
    _currentPage = 0;
    _retryCount = 0;
    await loadInitialPosts();
  }

  void reset() {
    _debounceTimer?.cancel();
    _currentPage = 0;
    _retryCount = 0;
    state = PostInitial();
  }

  Future<List<Post>> _fetchPostsWithRetry() async {
    for (int attempt = 0; attempt <= PaginationConfig.maxRetries; attempt++) {
      try {
        return await _repository.fetchPosts(
          page: _currentPage,
          limit: _limit,
        );
      } catch (e) {
        if (attempt == PaginationConfig.maxRetries) rethrow;

        await Future.delayed(
          PaginationConfig.retryDelay * (attempt + 1),
        );
      }
    }

    throw NetworkException('Max retries exceeded');
  }

  String _getErrorMessage(dynamic error) {
    if (error is HttpException) {
      return 'Server error: ${error.message}';
    } else if (error is NetworkException) {
      return 'Network error: ${error.message}';
    } else if (error is TimeoutException) {
      return 'Request timed out. Please check your connection.';
    } else {
      return 'An unexpected error occurred. Please try again.';
    }
  }

}

// Providers
final postRepositoryProvider = Provider<PostRepository>((ref) {
  return ApiPostRepository();
});

final postNotifierProvider = StateNotifierProvider<PostNotifier, PostState>((ref) {
  final repository = ref.watch(postRepositoryProvider);
  final notifier = PostNotifier(repository: repository);

  ref.onDispose(() {
    notifier._debounceTimer?.cancel();
  });

  return notifier;
});


final postsProvider = Provider<List<Post>>((ref) {
  final state = ref.watch(postNotifierProvider);
  if (state is PostLoaded) return state.posts;
  if (state is PostLoading) return state.currentPosts;
  if (state is PostError) return state.currentPosts;
  return [];
});

final isLoadingProvider = Provider<bool>((ref) {
  final state = ref.watch(postNotifierProvider);
  return state is PostLoading;
});

final hasMoreProvider = Provider<bool>((ref) {
  final state = ref.watch(postNotifierProvider);
  if (state is PostLoaded) return state.hasMore;
  return true;
});

final errorMessageProvider = Provider<String?>((ref) {
  final state = ref.watch(postNotifierProvider);
  if (state is PostError) return state.message;
  return null;
});