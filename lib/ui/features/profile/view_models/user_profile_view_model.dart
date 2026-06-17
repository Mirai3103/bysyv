import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../data/repositories/user_repository.dart';
import '../../../../data/services/pixiv_api_service.dart';
import '../../../../domain/models/artwork.dart';
import '../../../../domain/models/auth_session.dart';
import '../../../../domain/models/pixiv_creator.dart';
import '../../auth/view_models/auth_controller.dart';

final userProfileViewModelProvider =
    ChangeNotifierProvider.family<UserProfileViewModel, String>((ref, userId) {
      final viewModel = UserProfileViewModel(
        userId: userId,
        currentSession: ref.watch(authControllerProvider).session,
        userRepository: ref.watch(userRepositoryProvider),
      );
      viewModel.load();
      return viewModel;
    });

@immutable
class UserProfileState {
  const UserProfileState({
    this.creator,
    this.illusts = const [],
    this.manga = const [],
    this.bookmarks = const [],
    this.isLoading = true,
    this.isFollowing = false,
    this.isFollowBusy = false,
    this.errorMessage,
  });

  final PixivCreator? creator;
  final List<Artwork> illusts;
  final List<Artwork> manga;
  final List<Artwork> bookmarks;
  final bool isLoading;
  final bool isFollowing;
  final bool isFollowBusy;
  final String? errorMessage;

  bool get hasError => errorMessage != null && errorMessage!.isNotEmpty;
  bool get hasAnySection =>
      illusts.isNotEmpty || manga.isNotEmpty || bookmarks.isNotEmpty;

  UserProfileState copyWith({
    PixivCreator? creator,
    List<Artwork>? illusts,
    List<Artwork>? manga,
    List<Artwork>? bookmarks,
    bool? isLoading,
    bool? isFollowing,
    bool? isFollowBusy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UserProfileState(
      creator: creator ?? this.creator,
      illusts: illusts ?? this.illusts,
      manga: manga ?? this.manga,
      bookmarks: bookmarks ?? this.bookmarks,
      isLoading: isLoading ?? this.isLoading,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowBusy: isFollowBusy ?? this.isFollowBusy,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class UserProfileViewModel extends ChangeNotifier {
  UserProfileViewModel({
    required String userId,
    required AuthSession? currentSession,
    required UserRepository userRepository,
  }) : _userId = userId,
       _currentSession = currentSession,
       _userRepository = userRepository;

  final String _userId;
  final AuthSession? _currentSession;
  final UserRepository _userRepository;

  UserProfileState _state = const UserProfileState();
  UserProfileState get state => _state;

  bool get isOwnProfile => _currentSession?.userId == _userId;

  Future<void> load() async {
    _state = _state.copyWith(
      isLoading: true,
      isFollowBusy: false,
      clearError: true,
    );
    notifyListeners();

    try {
      final results = await Future.wait<Object?>([
        _userRepository.detail(_userId),
        _loadPreview(() async {
          final page = await _userRepository.illusts(
            userId: _userId,
            type: 'illust',
          );
          return page.items;
        }),
        _loadPreview(() async {
          final page = await _userRepository.illusts(
            userId: _userId,
            type: 'manga',
          );
          return page.items;
        }),
        _loadPreview(() async {
          final page = await _userRepository.illustBookmarks(
            userId: _userId,
            restrict: PixivApiService.publicRestrict,
          );
          return page.items;
        }),
      ]);

      final creator = results[0] as PixivCreator?;
      if (creator == null) {
        _state = _state.copyWith(
          isLoading: false,
          errorMessage: 'User profile was not found.',
        );
      } else {
        _state = UserProfileState(
          creator: creator,
          illusts: results[1] as List<Artwork>,
          manga: results[2] as List<Artwork>,
          bookmarks: results[3] as List<Artwork>,
          isLoading: false,
          isFollowing: creator.isFollowed,
        );
      }
    } catch (error) {
      _state = _state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
      );
    }

    notifyListeners();
  }

  Future<void> refresh() => load();

  Future<void> toggleFollow() async {
    if (isOwnProfile || _state.creator == null || _state.isFollowBusy) return;

    final nextFollowing = !_state.isFollowing;
    _state = _state.copyWith(isFollowing: nextFollowing, isFollowBusy: true);
    notifyListeners();

    try {
      final success = nextFollowing
          ? await _userRepository.follow(userId: _userId)
          : await _userRepository.unfollow(_userId);
      _state = _state.copyWith(
        isFollowing: success ? nextFollowing : !nextFollowing,
        isFollowBusy: false,
      );
    } catch (_) {
      _state = _state.copyWith(
        isFollowing: !nextFollowing,
        isFollowBusy: false,
      );
    }

    notifyListeners();
  }

  Future<List<Artwork>> _loadPreview(
    Future<List<Artwork>> Function() load,
  ) async {
    try {
      return (await load()).take(6).toList();
    } catch (_) {
      return const [];
    }
  }
}
