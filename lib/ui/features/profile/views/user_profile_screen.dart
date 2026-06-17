import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/models/artwork.dart';
import '../../../../domain/models/pixiv_creator.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/artwork_card.dart';
import '../../../core/widgets/glass_panel.dart';
import '../view_models/user_profile_view_model.dart';

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(userProfileViewModelProvider(userId));
    final state = viewModel.state;

    return Scaffold(
      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: viewModel.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (state.isLoading)
                SliverToBoxAdapter(
                  child: Skeletonizer(
                    enabled: true,
                    child: _UserProfileContent(
                      userId: userId,
                      creator: state.creator ?? _skeletonCreator(userId),
                      illusts: Artwork.samples.take(6).toList(),
                      manga: Artwork.samples.take(6).toList(),
                      bookmarks: Artwork.samples.take(6).toList(),
                      isOwnProfile: viewModel.isOwnProfile,
                      isFollowing: state.isFollowing,
                      isFollowBusy: state.isFollowBusy,
                      onToggleFollow: viewModel.toggleFollow,
                    ),
                  ),
                )
              else if (state.hasError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _ProfileMessage(
                    title: 'User profile failed',
                    message: state.errorMessage!,
                    actionLabel: 'Retry',
                    onAction: viewModel.refresh,
                  ),
                )
              else if (state.creator != null)
                SliverToBoxAdapter(
                  child: _UserProfileContent(
                    userId: userId,
                    creator: state.creator!,
                    illusts: state.illusts,
                    manga: state.manga,
                    bookmarks: state.bookmarks,
                    isOwnProfile: viewModel.isOwnProfile,
                    isFollowing: state.isFollowing,
                    isFollowBusy: state.isFollowBusy,
                    onToggleFollow: viewModel.toggleFollow,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  PixivCreator _skeletonCreator(String userId) {
    return PixivCreator(
      id: userId,
      name: 'Creator Name',
      account: 'creator',
      profile: const {
        'comment': 'Creator profile description appears here.',
        'total_illusts': 24,
        'total_manga': 8,
        'total_follow_users': 128,
      },
    );
  }
}

class _UserProfileContent extends StatefulWidget {
  const _UserProfileContent({
    required this.userId,
    required this.creator,
    required this.illusts,
    required this.manga,
    required this.bookmarks,
    required this.isOwnProfile,
    required this.isFollowing,
    required this.isFollowBusy,
    required this.onToggleFollow,
  });

  final String userId;
  final PixivCreator creator;
  final List<Artwork> illusts;
  final List<Artwork> manga;
  final List<Artwork> bookmarks;
  final bool isOwnProfile;
  final bool isFollowing;
  final bool isFollowBusy;
  final Future<void> Function() onToggleFollow;

  @override
  State<_UserProfileContent> createState() => _UserProfileContentState();
}

class _UserProfileContentState extends State<_UserProfileContent> {
  bool _detailsExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 128),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton.filledTonal(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          const SizedBox(height: 8),
          _UserHeader(
            creator: widget.creator,
            isOwnProfile: widget.isOwnProfile,
            isFollowing: widget.isFollowing,
            isFollowBusy: widget.isFollowBusy,
            detailsExpanded: _detailsExpanded,
            onToggleFollow: widget.onToggleFollow,
            onToggleDetails: () {
              setState(() => _detailsExpanded = !_detailsExpanded);
            },
          ),
          const SizedBox(height: 20),
          if (widget.illusts.isNotEmpty) ...[
            _ArtworkPreviewSection(
              title: 'Illust',
              morePath: '/users/${widget.userId}/illusts',
              artworks: widget.illusts,
            ),
            const SizedBox(height: 22),
          ],
          if (widget.manga.isNotEmpty) ...[
            _ArtworkPreviewSection(
              title: 'Manga',
              morePath: '/users/${widget.userId}/manga',
              artworks: widget.manga,
            ),
            const SizedBox(height: 22),
          ],
          if (widget.bookmarks.isNotEmpty)
            _ArtworkPreviewSection(
              title: 'Bookmark',
              morePath: '/users/${widget.userId}/bookmarks',
              artworks: widget.bookmarks,
            ),
        ],
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({
    required this.creator,
    required this.isOwnProfile,
    required this.isFollowing,
    required this.isFollowBusy,
    required this.detailsExpanded,
    required this.onToggleFollow,
    required this.onToggleDetails,
  });

  final PixivCreator creator;
  final bool isOwnProfile;
  final bool isFollowing;
  final bool isFollowBusy;
  final bool detailsExpanded;
  final Future<void> Function() onToggleFollow;
  final VoidCallback onToggleDetails;

  @override
  Widget build(BuildContext context) {
    final details = _ProfileDetails.fromCreator(creator);

    return GlassPanel(
      radius: 28,
      padding: const EdgeInsets.all(20),
      strong: true,
      child: Column(
        children: [
          ClipOval(
            child: SizedBox(
              width: 96,
              height: 96,
              child: _AvatarImage(url: creator.avatarUrl),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            creator.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '@${creator.account}',
            style: const TextStyle(
              color: AppColors.inkSub,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatTile(label: 'Works', value: _profileCount('total_illusts')),
              const SizedBox(width: 24),
              _StatTile(
                label: 'Following',
                value: _profileCount('total_follow_users'),
              ),
              const SizedBox(width: 24),
              _StatTile(
                label: 'Followers',
                value: _profileCount('total_mypixiv_users'),
              ),
            ],
          ),
          if (!isOwnProfile) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: isFollowBusy ? null : onToggleFollow,
              child: Text(isFollowing ? 'Following' : 'Follow'),
            ),
          ],
          if (details.hasAny) ...[
            const SizedBox(height: 16),
            _ProfileDetailsView(
              details: details,
              expanded: detailsExpanded,
              onToggle: onToggleDetails,
            ),
          ],
        ],
      ),
    );
  }

  String _profileCount(String key) {
    final value = creator.profile[key];
    if (value is int) return _formatCount(value);
    if (value is num) return _formatCount(value.toInt());
    return '--';
  }

  String _formatCount(int value) {
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
    return value.toString();
  }
}

class _ProfileDetails {
  const _ProfileDetails({
    this.description,
    this.webpage,
    this.region,
    this.gender,
    this.birth,
    this.workspace,
  });

  final String? description;
  final String? webpage;
  final String? region;
  final String? gender;
  final String? birth;
  final String? workspace;

  bool get hasAny => [
    description,
    webpage,
    region,
    gender,
    birth,
    workspace,
  ].any((item) => item != null && item.isNotEmpty);

  factory _ProfileDetails.fromCreator(PixivCreator creator) {
    return _ProfileDetails(
      description: _stringFrom(creator.profile, 'comment'),
      webpage: _stringFrom(creator.profile, 'webpage'),
      region: _stringFrom(creator.profile, 'region'),
      gender: _stringFrom(creator.profile, 'gender'),
      birth: _birthFrom(creator.profile),
      workspace: _workspaceFrom(creator.workspace),
    );
  }

  static String? _stringFrom(Map<String, dynamic> source, String key) {
    final value = source[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  static String? _birthFrom(Map<String, dynamic> profile) {
    final parts = [
      _stringFrom(profile, 'birth_year'),
      _stringFrom(profile, 'birth_month'),
      _stringFrom(profile, 'birth_day'),
    ].whereType<String>().toList();
    return parts.isEmpty ? null : parts.join('/');
  }

  static String? _workspaceFrom(Map<String, dynamic> workspace) {
    final parts = <String>[];
    for (final key in [
      'user_workspace_pc',
      'user_workspace_monitor',
      'user_workspace_tool',
    ]) {
      final value = workspace[key];
      if (value is String && value.trim().isNotEmpty) parts.add(value.trim());
    }
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }
}

class _ProfileDetailsView extends StatelessWidget {
  const _ProfileDetailsView({
    required this.details,
    required this.expanded,
    required this.onToggle,
  });

  final _ProfileDetails details;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final extra = <Widget>[
      if (details.webpage != null)
        _DetailLine(icon: Icons.language, text: details.webpage!),
      if (details.region != null)
        _DetailLine(icon: Icons.place_outlined, text: details.region!),
      if (details.gender != null)
        _DetailLine(icon: Icons.person_outline, text: details.gender!),
      if (details.birth != null)
        _DetailLine(icon: Icons.cake_outlined, text: details.birth!),
      if (details.workspace != null)
        _DetailLine(
          icon: Icons.desktop_windows_outlined,
          text: details.workspace!,
        ),
    ];

    return Column(
      children: [
        if (details.description != null)
          Text(
            details.description!,
            textAlign: TextAlign.center,
            maxLines: expanded ? 8 : 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.inkDim,
              fontSize: 12,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
          ),
        if (expanded && extra.isNotEmpty) ...[
          const SizedBox(height: 10),
          ...extra,
        ],
        if (extra.isNotEmpty || (details.description?.length ?? 0) > 100) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: onToggle,
            child: Text(expanded ? 'Show less' : 'Show more'),
          ),
        ],
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.inkSub),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.inkSub, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtworkPreviewSection extends StatelessWidget {
  const _ArtworkPreviewSection({
    required this.title,
    required this.morePath,
    required this.artworks,
  });

  final String title;
  final String morePath;
  final List<Artwork> artworks;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.push(morePath),
              child: const Text('More >'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: artworks.take(6).length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, index) {
            final artwork = artworks[index];
            return ArtworkCard(
              artwork: artwork,
              compact: true,
              onTap: () => context.push('/artworks/${artwork.id}'),
            );
          },
        ),
      ],
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return const _AvatarFallback();

    return CachedNetworkImage(
      imageUrl: url!,
      httpHeaders: ArtworkCard.imageHeaders,
      fit: BoxFit.cover,
      placeholder: (context, url) => const _AvatarFallback(),
      errorWidget: (context, url, error) => const _AvatarFallback(),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE8DFFF), Color(0xFFA39ADB)],
        ),
      ),
      child: Icon(Icons.person_outline, color: Colors.white, size: 34),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.inkSub,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ProfileMessage extends StatelessWidget {
  const _ProfileMessage({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSub),
          ),
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
