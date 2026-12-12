import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('UnconfiguredJellyfinRecommendationSeedServiceTest', () {
    const String secretToken = 'jellyfin-super-secret-access-token';

    // Context: Invoking getRecommendationSeeds on UnconfiguredJellyfinRecommendationSeedService.
    // Expected result: Returns a structured failure CollectionResult with jellyfinConnectorNotConfigured error code.
    test(
      'getRecommendationSeeds_unconfiguredConnector_returnsNotConfiguredFailure',
      () async {
        const UnconfiguredJellyfinRecommendationSeedService service =
            UnconfiguredJellyfinRecommendationSeedService();
        const GetJellyfinRecommendationSeedsRequest request =
            GetJellyfinRecommendationSeedsRequest(
              serverUrl: 'https://jellyfin.example.com',
              userId: 'jf-user-1',
              deviceId: 'device-123',
              accessToken: secretToken,
            );

        final CollectionResult<JellyfinRecommendationSeed> result =
            await service.getRecommendationSeeds(request);

        expect(result.isFailure, isTrue);
        expect(result.actionType, ResultActionType.fetch);
        expect(result.items, isEmpty);
        expect(
          result.error?.code,
          OpenfinErrorCodes.jellyfinConnectorNotConfigured,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
        );
      },
    );

    // Context: Constructing GetJellyfinRecommendationSeedsRequest with default limit and inspecting toString().
    // Expected result: Uses defaultSeedLimit (8), supports value equality, and redacts accessToken in toString().
    test(
      'getJellyfinRecommendationSeedsRequest_defaultsAndRedaction_matchesContract',
      () {
        const GetJellyfinRecommendationSeedsRequest first =
            GetJellyfinRecommendationSeedsRequest(
              serverUrl: 'https://jellyfin.example.com',
              userId: 'jf-user-1',
              deviceId: 'device-123',
              accessToken: secretToken,
            );
        const GetJellyfinRecommendationSeedsRequest copy =
            GetJellyfinRecommendationSeedsRequest(
              serverUrl: 'https://jellyfin.example.com',
              userId: 'jf-user-1',
              deviceId: 'device-123',
              accessToken: secretToken,
            );

        expect(
          first.limit,
          GetJellyfinRecommendationSeedsRequest.defaultSeedLimit,
        );
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretToken)));
        expect(
          first.toString(),
          contains(JellyfinSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );
  });
}
