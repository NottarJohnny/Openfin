import 'dart:ui';

import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_catalogue/src/presentation/widgets/sections/catalogue_media_carousel_item_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('CatalogueMediaCarouselItemMapperTest', () {
    final FeatureCatalogueLocalizations localizations =
        lookupFeatureCatalogueLocalizations(const Locale('en'));

    // Context: SeerrCatalogueItem has a positive voteAverage (8.46), a null voteAverage, and a zero voteAverage.
    // Expected result: Formats positive voteAverage to one decimal place ('8.5') and maps null or zero ratings to null.
    test('mapItem_positiveVoteAverage_formatsRatingLabel', () {
      final SeerrCatalogueItem ratedMovie = SeerrCatalogueItem(
        tmdbId: 101,
        mediaType: SeerrMediaType.movie,
        title: 'Arrival',
        releaseYear: 2016,
        voteAverage: 8.46,
        availabilityStatus: SeerrMediaAvailabilityStatus.available,
      );
      final SeerrCatalogueItem unratedMovie = SeerrCatalogueItem(
        tmdbId: 102,
        mediaType: SeerrMediaType.movie,
        title: 'Unrated Film',
      );
      final SeerrCatalogueItem zeroRatedSeries = SeerrCatalogueItem(
        tmdbId: 103,
        mediaType: SeerrMediaType.tv,
        title: 'New Series',
        voteAverage: 0,
      );

      final MediaCarouselItemData ratedMapped =
          CatalogueMediaCarouselItemMapper.mapItem(
            item: ratedMovie,
            localizations: localizations,
          );
      final MediaCarouselItemData unratedMapped =
          CatalogueMediaCarouselItemMapper.mapItem(
            item: unratedMovie,
            localizations: localizations,
          );
      final MediaCarouselItemData zeroRatedMapped =
          CatalogueMediaCarouselItemMapper.mapItem(
            item: zeroRatedSeries,
            localizations: localizations,
          );

      expect(ratedMapped.ratingLabel, '8.5');
      expect(unratedMapped.ratingLabel, isNull);
      expect(zeroRatedMapped.ratingLabel, isNull);
    });
  });
}
