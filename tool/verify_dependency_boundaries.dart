import 'dart:io';

/// Enforces Openfin's unidirectional monorepo dependency graph and package
/// isolation rules across all discovered packages under `packages/` and `apps/`.
///
/// Checked invariants:
/// 1. `openfin_core` has zero internal Openfin dependencies and zero Flutter /
///    `dart:ui` coupling.
/// 2. `openfin_design_system` has zero internal Openfin dependencies.
/// 3. `openfin_connector_*`, `openfin_tunnel_*`, and `openfin_player` may
///    depend only on `openfin_core`.
/// 4. `feature_*` packages may depend only on `openfin_core` and
///    `openfin_design_system` (never horizontally on another `feature_*` or on
///    concrete connectors).
/// 5. `apps/*` packages are composition roots and must not depend on other
///    `apps/*` packages.
/// 6. No package may import or export `package:<other_openfin_package>/src/...`.
void main() {
  final Directory workspaceRoot = Directory.current;
  final List<Directory> packageDirectories = _discoverPackageDirectories(
    workspaceRoot,
  );

  if (packageDirectories.isEmpty) {
    stderr.writeln(
      'No workspace packages found under packages/ or apps/. '
      'Run this script from the Openfin repository root.',
    );
    exitCode = 1;
    return;
  }

  // First pass: parse every package manifest so we know the complete set of
  // internal Openfin package names and app names before validating edges.
  final Map<
    String,
    ({String relativePath, Set<String> dependencies, bool isApp})
  >
  packageManifests =
      <String, ({String relativePath, Set<String> dependencies, bool isApp})>{};

  final List<String> violations = <String>[];

  for (final Directory packageDirectory in packageDirectories) {
    final File pubspecFile = File('${packageDirectory.path}/pubspec.yaml');
    final String manifestContent = pubspecFile.readAsStringSync();
    final String? packageName = _extractPackageName(manifestContent);
    final String relativePath = _toRelativePosixPath(
      workspaceRoot.path,
      packageDirectory.path,
    );

    if (packageName == null || packageName.isEmpty) {
      violations.add(
        '[$relativePath] Missing top-level `name:` in pubspec.yaml.',
      );
      continue;
    }

    final Set<String> declaredDependencies = _extractDeclaredDependencies(
      manifestContent,
    );
    final bool isAppPackage = relativePath.startsWith('apps/');
    packageManifests[packageName] = (
      relativePath: relativePath,
      dependencies: declaredDependencies,
      isApp: isAppPackage,
    );
  }

  final Set<String> internalPackageNames = packageManifests.keys.toSet();
  final Set<String> appPackageNames = packageManifests.entries
      .where((entry) => entry.value.isApp)
      .map((entry) => entry.key)
      .toSet();

  // Second pass: validate pubspec dependency rules for every package layer.
  for (final MapEntry<
        String,
        ({String relativePath, Set<String> dependencies, bool isApp})
      >
      packageEntry
      in packageManifests.entries) {
    final String packageName = packageEntry.key;
    final ({String relativePath, Set<String> dependencies, bool isApp})
    manifest = packageEntry.value;

    _validateLayerDependencies(
      packageName: packageName,
      relativePath: manifest.relativePath,
      declaredDependencies: manifest.dependencies,
      internalPackageNames: internalPackageNames,
      appPackageNames: appPackageNames,
      isAppPackage: manifest.isApp,
      violations: violations,
    );
  }

  // Third pass: scan all Dart files for forbidden cross-package `/src/`
  // imports/exports and ensure `openfin_core` remains 100% pure Dart.
  int scannedDartFileCount = 0;
  for (final Directory packageDirectory in packageDirectories) {
    final File pubspecFile = File('${packageDirectory.path}/pubspec.yaml');
    final String? packageName = _extractPackageName(
      pubspecFile.readAsStringSync(),
    );
    if (packageName == null) {
      continue;
    }

    scannedDartFileCount += _scanPackageDartFiles(
      workspaceRoot: workspaceRoot,
      packageDirectory: packageDirectory,
      currentPackageName: packageName,
      internalPackageNames: internalPackageNames,
      violations: violations,
    );
  }

  if (violations.isNotEmpty) {
    stderr.writeln(
      'Dependency boundary verification FAILED (${violations.length} violation(s)):',
    );
    for (final String violation in violations) {
      stderr.writeln('  - $violation');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    'Dependency boundary verification PASSED: '
    '${packageManifests.length} package(s), $scannedDartFileCount Dart file(s) checked.',
  );
}

/// Discovers every package directory containing a `pubspec.yaml` under
/// `packages/` (including nested `packages/features/*`) and `apps/`.
List<Directory> _discoverPackageDirectories(Directory workspaceRoot) {
  final List<Directory> discoveredDirectories = <Directory>[];
  final List<String> rootContainers = <String>['packages', 'apps'];

  for (final String containerName in rootContainers) {
    final Directory containerDirectory = Directory(
      '${workspaceRoot.path}/$containerName',
    );
    if (!containerDirectory.existsSync()) {
      continue;
    }

    for (final FileSystemEntity entity in containerDirectory.listSync(
      recursive: true,
    )) {
      if (entity is! File) {
        continue;
      }

      final String normalizedPath = _normalizePosixPath(entity.path);
      if (!normalizedPath.endsWith('/pubspec.yaml')) {
        continue;
      }

      // Skip ephemeral build/tool directories that may contain generated manifests.
      if (normalizedPath.contains('/.dart_tool/') ||
          normalizedPath.contains('/build/') ||
          normalizedPath.contains('/ephemeral/')) {
        continue;
      }

      discoveredDirectories.add(entity.parent);
    }
  }

  discoveredDirectories.sort(
    (firstDirectory, secondDirectory) =>
        firstDirectory.path.compareTo(secondDirectory.path),
  );
  return discoveredDirectories;
}

/// Validates a single package's declared dependencies against the Openfin
/// unidirectional architecture matrix.
void _validateLayerDependencies({
  required String packageName,
  required String relativePath,
  required Set<String> declaredDependencies,
  required Set<String> internalPackageNames,
  required Set<String> appPackageNames,
  required bool isAppPackage,
  required List<String> violations,
}) {
  final Set<String> internalDependencies = declaredDependencies.intersection(
    internalPackageNames,
  );

  // Rule 1: `openfin_core` must have zero internal Openfin dependencies and
  // zero Flutter SDK dependencies so it stays portable pure Dart.
  if (packageName == 'openfin_core') {
    for (final String forbiddenDependency in internalDependencies) {
      violations.add(
        '[$relativePath] `openfin_core` must not depend on internal package '
        '`$forbiddenDependency`.',
      );
    }

    const Set<String> forbiddenFlutterPackages = <String>{
      'flutter',
      'flutter_test',
      'flutter_localizations',
      'flutter_riverpod',
      'material_ui',
    };
    for (final String dependency in declaredDependencies) {
      if (forbiddenFlutterPackages.contains(dependency)) {
        violations.add(
          '[$relativePath] `openfin_core` must remain pure Dart and cannot '
          'depend on Flutter package `$dependency`.',
        );
      }
    }
    return;
  }

  // Rule 2: `openfin_design_system` must remain independent of all other
  // Openfin packages.
  if (packageName == 'openfin_design_system') {
    for (final String forbiddenDependency in internalDependencies) {
      violations.add(
        '[$relativePath] `openfin_design_system` must not depend on internal '
        'package `$forbiddenDependency`.',
      );
    }
    return;
  }

  // Rule 3: Connectors, isolated tunnel engines, and the player abstraction may
  // depend only on `openfin_core`.
  if (packageName.startsWith('openfin_connector_') ||
      packageName.startsWith('openfin_tunnel_') ||
      packageName == 'openfin_player') {
    const Set<String> allowedDependencies = <String>{'openfin_core'};
    for (final String dependency in internalDependencies) {
      if (!allowedDependencies.contains(dependency)) {
        violations.add(
          '[$relativePath] `$packageName` may depend only on `openfin_core`, '
          'found forbidden internal dependency `$dependency`.',
        );
      }
    }
    return;
  }

  // Rule 4: Feature packages may depend only on `openfin_core` and
  // `openfin_design_system` (never horizontally on other features or connectors).
  if (packageName.startsWith('feature_')) {
    const Set<String> allowedDependencies = <String>{
      'openfin_core',
      'openfin_design_system',
    };
    for (final String dependency in internalDependencies) {
      if (!allowedDependencies.contains(dependency)) {
        violations.add(
          '[$relativePath] Feature package `$packageName` cannot depend on '
          '`$dependency`. Only `openfin_core` and `openfin_design_system` are allowed.',
        );
      }
    }
    return;
  }

  // Rule 5: App shells are composition roots and may depend on any package under
  // `packages/`, but must never depend on sibling `apps/*` shells.
  if (isAppPackage) {
    for (final String dependency in internalDependencies) {
      if (appPackageNames.contains(dependency)) {
        violations.add(
          '[$relativePath] App shell `$packageName` must not depend on sibling '
          'app `$dependency`.',
        );
      }
    }
  }
}

/// Scans `lib/` and `test/` Dart files in [packageDirectory] for forbidden
/// cross-package `/src/` directives and Flutter imports inside `openfin_core`.
int _scanPackageDartFiles({
  required Directory workspaceRoot,
  required Directory packageDirectory,
  required String currentPackageName,
  required Set<String> internalPackageNames,
  required List<String> violations,
}) {
  final RegExp directivePattern = RegExp(
    r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  );
  int scannedCount = 0;

  for (final String sourceFolder in <String>['lib', 'test']) {
    final Directory targetDirectory = Directory(
      '${packageDirectory.path}/$sourceFolder',
    );
    if (!targetDirectory.existsSync()) {
      continue;
    }

    for (final FileSystemEntity entity in targetDirectory.listSync(
      recursive: true,
    )) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }

      scannedCount++;
      final String relativeFilePath = _toRelativePosixPath(
        workspaceRoot.path,
        entity.path,
      );
      final List<String> fileLines = entity.readAsLinesSync();

      for (int lineIndex = 0; lineIndex < fileLines.length; lineIndex++) {
        final RegExpMatch? directiveMatch = directivePattern.firstMatch(
          fileLines[lineIndex],
        );
        if (directiveMatch == null) {
          continue;
        }

        final String targetUri = directiveMatch.group(1)!;
        final int lineNumber = lineIndex + 1;

        // Enforce pure-Dart boundary inside `openfin_core`.
        if (currentPackageName == 'openfin_core' &&
            (targetUri == 'dart:ui' ||
                targetUri.startsWith('package:flutter/') ||
                targetUri.startsWith('package:material_ui/'))) {
          violations.add(
            '[$relativeFilePath:$lineNumber] `openfin_core` must remain pure '
            'Dart; forbidden import `$targetUri`.',
          );
        }

        // Enforce barrel-only imports between internal Openfin packages.
        if (targetUri.startsWith('package:')) {
          final int firstSlashIndex = targetUri.indexOf('/');
          if (firstSlashIndex == -1) {
            continue;
          }

          final String importedPackageName = targetUri.substring(
            'package:'.length,
            firstSlashIndex,
          );
          final String importedSubpath = targetUri.substring(
            firstSlashIndex + 1,
          );

          final bool isOtherInternalPackage =
              importedPackageName != currentPackageName &&
              internalPackageNames.contains(importedPackageName);

          if (isOtherInternalPackage && importedSubpath.startsWith('src/')) {
            violations.add(
              '[$relativeFilePath:$lineNumber] Forbidden cross-package `/src/` '
              'import `$targetUri`. Import `package:$importedPackageName/$importedPackageName.dart` instead.',
            );
          }
        }
      }
    }
  }

  return scannedCount;
}

/// Extracts the top-level `name:` field from a `pubspec.yaml` string.
String? _extractPackageName(String manifestContent) {
  final RegExp namePattern = RegExp(r'^name:\s*([a-zA-Z0-9_]+)\s*$');
  for (final String rawLine in manifestContent.split('\n')) {
    final String trimmedLine = rawLine.trimRight();
    final RegExpMatch? match = namePattern.firstMatch(trimmedLine);
    if (match != null) {
      return match.group(1);
    }
  }
  return null;
}

/// Extracts package names declared under `dependencies:` and `dev_dependencies:`
/// in a `pubspec.yaml` file using indentation-aware line scanning so the script
/// remains dependency-free at the workspace root.
Set<String> _extractDeclaredDependencies(String manifestContent) {
  final Set<String> dependencies = <String>{};
  bool isInsideDependencySection = false;
  int sectionBaseIndent = 0;

  for (final String rawLine in manifestContent.split('\n')) {
    final String lineWithoutCarriageReturn = rawLine.replaceAll('\r', '');
    final String trimmedContent = lineWithoutCarriageReturn.trim();

    if (trimmedContent.isEmpty || trimmedContent.startsWith('#')) {
      continue;
    }

    final int leadingSpaces =
        lineWithoutCarriageReturn.length -
        lineWithoutCarriageReturn.trimLeft().length;

    // A top-level key (0 indentation) switches or leaves dependency sections.
    if (leadingSpaces == 0) {
      if (trimmedContent == 'dependencies:' ||
          trimmedContent == 'dev_dependencies:') {
        isInsideDependencySection = true;
        sectionBaseIndent = 2;
      } else {
        isInsideDependencySection = false;
      }
      continue;
    }

    // Only capture direct child keys (indent == 2) inside dependency blocks so
    // nested descriptors such as `sdk: flutter` or `path: ...` are ignored.
    if (isInsideDependencySection && leadingSpaces == sectionBaseIndent) {
      final int colonIndex = trimmedContent.indexOf(':');
      if (colonIndex > 0) {
        final String dependencyKey = trimmedContent
            .substring(0, colonIndex)
            .trim();
        if (dependencyKey.isNotEmpty) {
          dependencies.add(dependencyKey);
        }
      }
    }
  }

  return dependencies;
}

/// Converts [targetPath] into a workspace-relative POSIX path for consistent
/// cross-platform diagnostic reporting.
String _toRelativePosixPath(String workspaceRootPath, String targetPath) {
  final String normalizedRoot = _normalizePosixPath(workspaceRootPath);
  final String normalizedTarget = _normalizePosixPath(targetPath);

  if (normalizedTarget.startsWith('$normalizedRoot/')) {
    return normalizedTarget.substring(normalizedRoot.length + 1);
  }
  return normalizedTarget;
}

/// Replaces Windows path separators with POSIX forward slashes.
String _normalizePosixPath(String filePath) {
  return filePath.replaceAll('\\', '/');
}
