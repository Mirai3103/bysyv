import 'package:bysiv/data/repositories/user_repository.dart';
import 'package:bysiv/data/services/pixiv_api_service.dart';
import 'package:bysiv/domain/models/artwork.dart';
import 'package:bysiv/domain/models/auth_session.dart';
import 'package:bysiv/domain/models/feed_page.dart';
import 'package:bysiv/domain/models/pixiv_creator.dart';
import 'package:bysiv/ui/features/profile/view_models/user_profile_view_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserProfileViewModel', () {
    test('loads profile and trims preview sections to six items', () async {
      final vm = UserProfileViewModel(
        userId: 'user-2',
        currentSession: _session,
        userRepository: _OkUserRepository(),
      );

      await vm.load();

      expect(vm.state.creator?.name, 'Creator');
      expect(vm.state.illusts, hasLength(6));
      expect(vm.state.manga, hasLength(6));
      expect(vm.state.bookmarks, hasLength(6));
      expect(vm.state.isLoading, isFalse);
      expect(vm.state.hasError, isFalse);
      expect(vm.isOwnProfile, isFalse);
    });

    test(
      'hides failed preview sections while keeping profile visible',
      () async {
        final vm = UserProfileViewModel(
          userId: 'user-2',
          currentSession: _session,
          userRepository: _PreviewErrorUserRepository(),
        );

        await vm.load();

        expect(vm.state.creator, isNotNull);
        expect(vm.state.illusts, isEmpty);
        expect(vm.state.manga, isEmpty);
        expect(vm.state.bookmarks, isEmpty);
        expect(vm.state.hasError, isFalse);
      },
    );

    test('sets whole screen error when profile detail fails', () async {
      final vm = UserProfileViewModel(
        userId: 'user-2',
        currentSession: _session,
        userRepository: _DetailErrorUserRepository(),
      );

      await vm.load();

      expect(vm.state.hasError, isTrue);
      expect(vm.state.creator, isNull);
    });

    test('toggles follow for other users', () async {
      final repository = _OkUserRepository();
      final vm = UserProfileViewModel(
        userId: 'user-2',
        currentSession: _session,
        userRepository: repository,
      );
      await vm.load();

      await vm.toggleFollow();

      expect(repository.followedUserId, 'user-2');
      expect(vm.state.isFollowing, isTrue);
    });

    test('does not show follow behavior for own profile', () async {
      final repository = _OkUserRepository();
      final vm = UserProfileViewModel(
        userId: 'user-1',
        currentSession: _session,
        userRepository: repository,
      );
      await vm.load();
      await vm.toggleFollow();

      expect(vm.isOwnProfile, isTrue);
      expect(repository.followedUserId, isNull);
    });
  });
}

const _session = AuthSession(
  accessToken: 'access',
  refreshToken: 'refresh',
  userId: 'user-1',
  userName: 'Viewer',
  account: 'viewer',
);

class _OkUserRepository extends UserRepository {
  _OkUserRepository() : super(apiService: PixivApiService(dio: Dio()));

  String? followedUserId;

  @override
  Future<PixivCreator?> detail(String userId) async => PixivCreator(
    id: userId,
    name: 'Creator',
    account: 'creator',
    profile: const {
      'comment': 'Profile description',
      'total_illusts': 12,
      'total_follow_users': 4,
      'total_mypixiv_users': 9,
    },
  );

  @override
  Future<FeedPage<Artwork>> illusts({
    required String userId,
    String type = 'illust',
    int? offset,
  }) async => FeedPage(items: _artworks(type));

  @override
  Future<FeedPage<Artwork>> illustBookmarks({
    required String userId,
    String restrict = PixivApiService.publicRestrict,
    String? tag,
    int? offset,
  }) async => FeedPage(items: _artworks('bookmark'));

  @override
  Future<bool> follow({
    required String userId,
    String restrict = PixivApiService.publicRestrict,
  }) async {
    followedUserId = userId;
    return true;
  }
}

class _PreviewErrorUserRepository extends _OkUserRepository {
  @override
  Future<FeedPage<Artwork>> illusts({
    required String userId,
    String type = 'illust',
    int? offset,
  }) async => throw Exception('preview failed');

  @override
  Future<FeedPage<Artwork>> illustBookmarks({
    required String userId,
    String restrict = PixivApiService.publicRestrict,
    String? tag,
    int? offset,
  }) async => throw Exception('preview failed');
}

class _DetailErrorUserRepository extends _OkUserRepository {
  @override
  Future<PixivCreator?> detail(String userId) async =>
      throw Exception('detail failed');
}

List<Artwork> _artworks(String prefix) {
  return List.generate(
    8,
    (index) => Artwork(
      id: '$prefix-$index',
      title: '$prefix $index',
      artist: 'Creator',
      bookmarks: index,
      gradient: const [],
    ),
  );
}
