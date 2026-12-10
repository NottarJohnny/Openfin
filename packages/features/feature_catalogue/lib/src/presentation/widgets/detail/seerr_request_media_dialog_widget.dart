import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/seerr_request_dialog_selection.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Elevated Glass Request modal for Seerr movies and TV series.
///
/// ### `403` Default-Profile Fallback
/// Fetches Radarr (movies) or Sonarr (TV) servers and quality profiles via
/// [onLoadArrServers]. When the authenticated user lacks Seerr advanced
/// request permissions and receives `403 Forbidden`
/// (`ResultStatus.unauthorized`), the modal does **not** display an error: it
/// seamlessly degrades to Seerr's server default quality profile (retaining
/// the 4K toggle when [canRequest4k] is `true` and season checkboxes for TV
/// series).
final class SeerrRequestMediaDialogWidget extends StatefulWidget {
  /// Creates a [SeerrRequestMediaDialogWidget].
  const SeerrRequestMediaDialogWidget({
    required this.title,
    required this.isSeries,
    required this.canRequest4k,
    required this.seasons,
    required this.initialSelectedSeasons,
    required this.onLoadArrServers,
    super.key,
  });

  /// Display title of the movie or series being requested.
  final String title;

  /// Whether this request targets a TV series (`true`) or movie (`false`).
  final bool isSeries;

  /// Whether the authenticated Seerr user is allowed to request 4K.
  final bool canRequest4k;

  /// Selectable seasons for TV series (`Specials` placed last).
  final List<SeerrSeasonSummary> seasons;

  /// Initially pre-checked season numbers for TV series.
  final List<int> initialSelectedSeasons;

  /// Async loader returning Radarr/Sonarr server configurations.
  final Future<CollectionResult<SeerrArrServerConfig>> Function()
  onLoadArrServers;

  /// Displays the Request modal and resolves to [SeerrRequestDialogSelection]
  /// when submitted, or `null` when cancelled/dismissed.
  static Future<SeerrRequestDialogSelection?> show({
    required BuildContext context,
    required String title,
    required bool isSeries,
    required bool canRequest4k,
    required List<SeerrSeasonSummary> seasons,
    required List<int> initialSelectedSeasons,
    required Future<CollectionResult<SeerrArrServerConfig>> Function()
    onLoadArrServers,
  }) {
    return showDialog<SeerrRequestDialogSelection>(
      context: context,
      builder: (BuildContext dialogContext) {
        return SeerrRequestMediaDialogWidget(
          title: title,
          isSeries: isSeries,
          canRequest4k: canRequest4k,
          seasons: seasons,
          initialSelectedSeasons: initialSelectedSeasons,
          onLoadArrServers: onLoadArrServers,
        );
      },
    );
  }

  @override
  State<SeerrRequestMediaDialogWidget> createState() =>
      _SeerrRequestMediaDialogWidgetState();
}

final class _SeerrRequestMediaDialogWidgetState
    extends State<SeerrRequestMediaDialogWidget> {
  bool _isLoadingServers = true;
  bool _isFallbackDefaultProfile = false;
  bool _is4k = false;
  List<SeerrArrServerConfig> _allServers = const <SeerrArrServerConfig>[];
  int? _selectedServerId;
  int? _selectedProfileId;
  String? _selectedRootFolder;
  late Set<int> _selectedSeasons;

  @override
  void initState() {
    super.initState();
    _selectedSeasons = Set<int>.of(widget.initialSelectedSeasons);
    unawaited(_loadServers());
  }

  Future<void> _loadServers() async {
    final CollectionResult<SeerrArrServerConfig> result = await widget
        .onLoadArrServers();
    if (!mounted) {
      return;
    }

    // WHY: Seerr returns HTTP 403 (`ResultStatus.unauthorized`) when a
    // standard user without REQUEST_ADVANCED queries `/service/radarr` or
    // `/service/sonarr`. Treat 403 or empty server lists as a clean fallback
    // to Seerr's default quality profile rather than an error state.
    if (result.isFailure || result.items.isEmpty) {
      setState(() {
        _isLoadingServers = false;
        _isFallbackDefaultProfile = true;
        _allServers = const <SeerrArrServerConfig>[];
      });
      return;
    }

    setState(() {
      _isLoadingServers = false;
      _isFallbackDefaultProfile = false;
      _allServers = result.items;
      _syncServerSelectionForTier();
    });
  }

  List<SeerrArrServerConfig> get _serversForActiveTier {
    final List<SeerrArrServerConfig> tierMatches = _allServers
        .where((SeerrArrServerConfig server) => server.is4k == _is4k)
        .toList();
    return tierMatches.isNotEmpty ? tierMatches : _allServers;
  }

  SeerrArrServerConfig? get _activeServer {
    final List<SeerrArrServerConfig> candidates = _serversForActiveTier;
    if (candidates.isEmpty) {
      return null;
    }
    for (final SeerrArrServerConfig server in candidates) {
      if (server.id == _selectedServerId) {
        return server;
      }
    }
    return candidates.first;
  }

  void _syncServerSelectionForTier() {
    final List<SeerrArrServerConfig> candidates = _serversForActiveTier;
    if (candidates.isEmpty) {
      _selectedServerId = null;
      _selectedProfileId = null;
      _selectedRootFolder = null;
      return;
    }
    SeerrArrServerConfig chosen = candidates.first;
    for (final SeerrArrServerConfig candidate in candidates) {
      if (candidate.isDefault) {
        chosen = candidate;
        break;
      }
    }
    _applySelectedServer(chosen);
  }

  void _applySelectedServer(SeerrArrServerConfig server) {
    _selectedServerId = server.id;
    _selectedProfileId =
        server.activeProfileId ??
        (server.profiles.isNotEmpty ? server.profiles.first.id : null);
    _selectedRootFolder =
        server.activeDirectory ??
        (server.rootFolders.isNotEmpty ? server.rootFolders.first.path : null);
  }

  bool get _canSubmit {
    if (_isLoadingServers) {
      return false;
    }
    if (widget.isSeries &&
        widget.seasons.isNotEmpty &&
        _selectedSeasons.isEmpty) {
      return false;
    }
    return true;
  }

  void _handleSubmit() {
    final List<int>? sortedSeasons = widget.isSeries
        ? (_selectedSeasons.toList()..sort())
        : null;
    Navigator.of(context).pop(
      SeerrRequestDialogSelection(
        is4k: _is4k,
        serverId: _isFallbackDefaultProfile ? null : _selectedServerId,
        profileId: _isFallbackDefaultProfile ? null : _selectedProfileId,
        rootFolder: _isFallbackDefaultProfile ? null : _selectedRootFolder,
        seasons: sortedSeasons,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<SeerrArrServerConfig> tierServers = _serversForActiveTier;
    final SeerrArrServerConfig? activeServer = _activeServer;

    return GlassModalDialogWidget(
      title: localizations.catalogueDetailRequestDialogTitle(widget.title),
      closeTooltip: localizations.catalogueDetailCloseTooltip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_isLoadingServers) ...<Widget>[
            const GlassShimmerBoxWidget(
              height: 44.0,
              borderRadius: OpenfinRadius.large,
            ),
            const SizedBox(height: OpenfinSpacing.small),
            const GlassShimmerBoxWidget(
              height: 44.0,
              borderRadius: OpenfinRadius.large,
            ),
          ] else ...<Widget>[
            if (widget.canRequest4k) ...<Widget>[
              GlassSwitchTileWidget(
                title: localizations.catalogueDetailRequest4kToggle,
                icon: Icons.four_k_outlined,
                value: _is4k,
                onChanged: (bool nextValue) {
                  setState(() {
                    _is4k = nextValue;
                    _syncServerSelectionForTier();
                  });
                },
              ),
              const SizedBox(height: OpenfinSpacing.medium),
            ],
            if (_isFallbackDefaultProfile)
              Text(
                localizations.catalogueDetailRequestDefaultProfileHint,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else if (activeServer != null) ...<Widget>[
              if (tierServers.length > 1) ...<Widget>[
                Text(
                  localizations.catalogueDetailRequestServerLabel,
                  style: textTheme.labelLarge,
                ),
                const SizedBox(height: OpenfinSpacing.extraSmall),
                Wrap(
                  spacing: OpenfinSpacing.extraSmall,
                  runSpacing: OpenfinSpacing.extraSmall,
                  children: <Widget>[
                    for (final SeerrArrServerConfig server in tierServers)
                      GlassChipWidget(
                        label: server.name,
                        isSelected: server.id == activeServer.id,
                        onSelected: () {
                          setState(() {
                            _applySelectedServer(server);
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: OpenfinSpacing.medium),
              ],
              if (activeServer.profiles.isNotEmpty) ...<Widget>[
                Text(
                  localizations.catalogueDetailRequestProfileLabel,
                  style: textTheme.labelLarge,
                ),
                const SizedBox(height: OpenfinSpacing.extraSmall),
                Wrap(
                  spacing: OpenfinSpacing.extraSmall,
                  runSpacing: OpenfinSpacing.extraSmall,
                  children: <Widget>[
                    for (final SeerrQualityProfileOption profile
                        in activeServer.profiles)
                      GlassChipWidget(
                        label: profile.name,
                        isSelected: profile.id == _selectedProfileId,
                        onSelected: () {
                          setState(() {
                            _selectedProfileId = profile.id;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: OpenfinSpacing.medium),
              ],
              if (activeServer.rootFolders.length > 1) ...<Widget>[
                Text(
                  localizations.catalogueDetailRequestRootFolderLabel,
                  style: textTheme.labelLarge,
                ),
                const SizedBox(height: OpenfinSpacing.extraSmall),
                Wrap(
                  spacing: OpenfinSpacing.extraSmall,
                  runSpacing: OpenfinSpacing.extraSmall,
                  children: <Widget>[
                    for (final SeerrRootFolderOption folder
                        in activeServer.rootFolders)
                      GlassChipWidget(
                        label: folder.path,
                        isSelected: folder.path == _selectedRootFolder,
                        onSelected: () {
                          setState(() {
                            _selectedRootFolder = folder.path;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: OpenfinSpacing.medium),
              ],
            ],
            if (widget.isSeries && widget.seasons.isNotEmpty) ...<Widget>[
              Text(
                localizations.catalogueDetailRequestSeasonsLabel,
                style: textTheme.labelLarge,
              ),
              const SizedBox(height: OpenfinSpacing.extraSmall),
              Wrap(
                spacing: OpenfinSpacing.extraSmall,
                runSpacing: OpenfinSpacing.extraSmall,
                children: <Widget>[
                  for (final SeerrSeasonSummary season in widget.seasons)
                    GlassChipWidget(
                      label: season.isSpecials
                          ? localizations.catalogueDetailSpecialsLabel
                          : localizations.catalogueDetailSeasonLabel(
                              season.seasonNumber,
                            ),
                      isSelected: _selectedSeasons.contains(
                        season.seasonNumber,
                      ),
                      onSelected: () {
                        setState(() {
                          if (_selectedSeasons.contains(season.seasonNumber)) {
                            _selectedSeasons.remove(season.seasonNumber);
                          } else {
                            _selectedSeasons.add(season.seasonNumber);
                          }
                        });
                      },
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            label: localizations.catalogueDetailRequestCancel,
            variant: GlassButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            label: localizations.catalogueDetailRequestSubmit,
            onPressed: _canSubmit ? _handleSubmit : null,
          ),
        ],
      ),
    );
  }
}
