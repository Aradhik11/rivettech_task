import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/post_provider.dart';
import '../widgets/loading_view.dart';
import '../widgets/post_card.dart';
import '../widgets/loading_card.dart';
import '../widgets/error_widget.dart';
import '../../shared/states/post_states.dart';
import '../../data/models/post.dart';

class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key});

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  static const double _scrollThreshold = 100.0;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  void _initializeScreen() {
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(postNotifierProvider);
      if (state is PostInitial) {
        ref.read(postNotifierProvider.notifier).loadInitialPosts();
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _scrollThreshold) {
      ref.read(postNotifierProvider.notifier).loadMorePosts();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(context),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      title: const Text(
        'Posts',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 24,
        ),
      ),
      centerTitle: false,
      actions: [
        Consumer(
          builder: (context, ref, child) {
            final isLoading = ref.watch(isLoadingProvider);
            return IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: isLoading
                  ? null
                  : () => ref.read(postNotifierProvider.notifier).refresh(),
              tooltip: 'Refresh posts',
            );
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: Colors.grey[200],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Consumer(
      builder: (context, ref, child) {
        final state = ref.watch(postNotifierProvider);
        final posts = ref.watch(postsProvider);
        final isLoading = ref.watch(isLoadingProvider);
        final hasMore = ref.watch(hasMoreProvider);
        final errorMessage = ref.watch(errorMessageProvider);

        return switch (state) {
          PostInitial() => const PostLoadingView(),

          PostLoading(currentPosts: final currentPosts, isLoadingMore: false) when currentPosts.isEmpty =>
          const PostLoadingView(),

          PostLoading() =>
              _buildPostsList(posts, isLoadingMore: true),

          PostLoaded() =>
              _buildPostsList(posts, hasMore: hasMore),

          PostError(currentPosts: final currentPosts, message: final message) =>
          currentPosts.isEmpty
              ? PostErrorWidget(
            message: message,
            onRetry: () => ref.read(postNotifierProvider.notifier).retry(),
          )
              : _buildPostsList(posts, error: message),
          // TODO: Handle this case.
          PostState() => throw UnimplementedError(),
        };
      },
    );
  }

  Widget _buildPostsList(
      List<Post> posts, {
        bool hasMore = false,
        bool isLoadingMore = false,
        String? error,
      }) {
    if (posts.isEmpty && !isLoadingMore) {
      return Container();
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(postNotifierProvider.notifier).refresh(),
      color: Theme.of(context).primaryColor,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (error != null) _buildErrorBanner(error),

          // Posts list
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.separated(
              itemCount: posts.length,
              itemBuilder: (context, index) => PostCard(
                post: posts[index],
                index: index,
                // onTap: () => _handlePostTap(posts[index]),
              ),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
            ),
          ),

          if (isLoadingMore)
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverToBoxAdapter(
                child: LoadingCard(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String error) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red[200]!),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red[700],
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                error,
                style: TextStyle(
                  color: Colors.red[700],
                  fontSize: 14,
                ),
              ),
            ),
            TextButton(
              onPressed: () => ref.read(postNotifierProvider.notifier).retry(),
              child: Text(
                'Retry',
                style: TextStyle(
                  color: Colors.red[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



