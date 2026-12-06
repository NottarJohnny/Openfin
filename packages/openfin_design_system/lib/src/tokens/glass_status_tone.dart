/// Semantic color tones for Glass status badges and notice banners.
enum GlassStatusTone {
  /// Neutral frosted tone matching the active Light or Dark Glass palette.
  neutral,

  /// Tinted with the user's configured Primary accent color.
  primary,

  /// Tinted with the user's configured Secondary accent color.
  secondary,

  /// Tinted with the user's configured Tertiary accent color.
  tertiary,

  /// Positive / available semantic status tone (calibrated emerald).
  positive,

  /// Warning / pending semantic status tone (calibrated amber).
  warning,

  /// Informational / preview semantic status tone (calibrated sky blue).
  info,

  /// Error / destructive semantic status tone (calibrated crimson).
  danger,
}
