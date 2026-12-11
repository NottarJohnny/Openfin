import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrPermissionFlagsTest', () {
    // Context: The Seerr user permission bitmask has the ADMIN bit (2) set.
    // Expected result: canDirectRemoveMedia returns true and admin implicitly grants management and 4K capabilities.
    test('canDirectRemoveMedia_adminBitSet_returnsTrue', () {
      expect(
        SeerrPermissionFlags.canDirectRemoveMedia(SeerrPermissionFlags.admin),
        isTrue,
      );
      expect(SeerrPermissionFlags.isAdmin(SeerrPermissionFlags.admin), isTrue);
      expect(
        SeerrPermissionFlags.canRequestAdvanced(SeerrPermissionFlags.admin),
        isTrue,
      );
    });

    // Context: The Seerr user permission bitmask has the MANAGE_REQUESTS bit (16) set without ADMIN.
    // Expected result: canDirectRemoveMedia returns true while isAdmin remains false.
    test('canDirectRemoveMedia_manageRequestsBitSet_returnsTrue', () {
      const int permissions =
          SeerrPermissionFlags.request | SeerrPermissionFlags.manageRequests;

      expect(SeerrPermissionFlags.canDirectRemoveMedia(permissions), isTrue);
      expect(SeerrPermissionFlags.isAdmin(permissions), isFalse);
    });

    // Context: The Seerr user permission bitmask only contains standard request permission (32).
    // Expected result: canDirectRemoveMedia returns false so the UI routes to a removal-request issue.
    test('canDirectRemoveMedia_standardUser_returnsFalse', () {
      expect(
        SeerrPermissionFlags.canDirectRemoveMedia(SeerrPermissionFlags.request),
        isFalse,
      );
      expect(SeerrPermissionFlags.canDirectRemoveMedia(0), isFalse);
    });

    // Context: The Seerr user permission bitmask sets REQUEST_4K, REQUEST_4K_MOVIE, or REQUEST_4K_TV.
    // Expected result: canRequest4k returns true for any 4K bit, and movie/TV helpers distinguish scoped bits accurately.
    test('canRequest4k_movieOrTv4kBitSet_returnsTrue', () {
      expect(
        SeerrPermissionFlags.canRequest4k(SeerrPermissionFlags.request4k),
        isTrue,
      );
      expect(
        SeerrPermissionFlags.canRequest4k(SeerrPermissionFlags.request4kMovie),
        isTrue,
      );
      expect(
        SeerrPermissionFlags.canRequest4k(SeerrPermissionFlags.request4kTv),
        isTrue,
      );
      expect(
        SeerrPermissionFlags.canRequest4kMovie(
          SeerrPermissionFlags.request4kMovie,
        ),
        isTrue,
      );
      expect(
        SeerrPermissionFlags.canRequest4kTv(
          SeerrPermissionFlags.request4kMovie,
        ),
        isFalse,
      );
      expect(
        SeerrPermissionFlags.canRequest4kTv(SeerrPermissionFlags.request4kTv),
        isTrue,
      );
      expect(
        SeerrPermissionFlags.canRequest4k(SeerrPermissionFlags.request),
        isFalse,
      );
    });
  });
}
