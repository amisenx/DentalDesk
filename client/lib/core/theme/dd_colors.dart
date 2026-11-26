import 'package:flutter/material.dart';

/// DentalDesk palette — the single source of truth for every color
/// used in the client.
///
/// The warm apricot palette: a soft cream canvas, crisp white card
/// blocks, light-apricot washes for quiet accents, and muted apricot /
/// caramel tones for banners, primary actions and interactive states —
/// warm, minimal and sophisticated, never bright orange.
///
/// Every constant keeps its original semantic name, so any widget that
/// already references a token picks the new identity automatically.
abstract final class DDColors {
  // Canvas / surfaces
  static const Color background = Color(0xFFFAF4EC); // warm cream canvas
  static const Color surface = Color(0xFFFFFFFF); // crisp white cards
  static const Color surfaceLavender = Color(0xFFF7EFE5); // soft beige tint
  static const Color primarySoft = Color(0xFFF4E0CB); // light apricot wash

  /// Window chrome. One slight step darker than the cream canvas so the
  /// toolbar separates from the page and stays in the same warm family.
  static const Color toolbar = Color(0xFFF1E8DA);
  static const Color toolbarBorder = Color(0xFFE4D5C2);

  /// Navigation rail. Darker than the cream canvas and the toolbar, still
  /// in the same warm family so the page stays the light surface.
  static const Color sidebar = Color(0xFFE4D3BE);
  static const Color sidebarBorder = Color(0xFFD4C2A8);

  /// Quiet lift under white cards. One elevation for the whole app.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0E3A2A1A), blurRadius: 14, offset: Offset(0, 3)),
  ];

  // Brand — muted apricot family
  static const Color primary = Color(0xFFB8774A); // apricot: banners, actions
  static const Color primaryDark = Color(0xFF8C5732); // deep apricot emphasis
  static const Color lavender = Color(0xFFE0A87B); // light apricot, gradients
  static const Color pink = Color(0xFFF6E3DF); // blush paper (danger bg)
  static const Color mint = Color(0xFFE9EFE2); // sage cream (success bg)
  static const Color peach = Color(0xFFF7E7D1); // apricot cream (warning bg)
  static const Color sky = Color(0xFFF2E6D4); // camel cream (info bg)

  // Text — dark charcoal primary, warm taupe grey secondary
  static const Color text = Color(0xFF2D2D2D);
  static const Color textMuted = Color(0xFF6F675C);
  static const Color onPrimary = Colors.white;

  // Lines — subtle, warm hairlines
  static const Color border = Color(0xFFEADFCB);

  // Status — muted, warm tones that sit quietly in the palette
  static const Color success = Color(0xFF4A7A5E); // warm sage green
  static const Color warning = Color(0xFF9C7032); // warm caramel amber
  static const Color error = Color(0xFFB04A45); // muted brick

  // Clinical selection — refined teal accent for the dental chart
  // (odontogram). A desaturated deep teal reads clearly against the
  // warm apricot palette without fighting it.
  static const Color accent = Color(0xFF2F7A85); // refined teal
  static const Color accentDark = Color(0xFF1F5A63); // deep teal text
  static const Color accentSoft = Color(0xFFE3EFF1); // soft teal wash

  // Dental chart naturals — ivory teeth, soft pink gums, warm wash
  static const Color ivory = Color(0xFFFDF7EA); // natural tooth ivory
  static const Color ivoryWarm = Color(0xFFF6ECD9); // warm inner ivory
  static const Color toothLine = Color(0xFFCDBFA9); // delicate tooth outline
  static const Color gum = Color(0xFFF3D8D3); // soft pink gum
  static const Color gumDeep = Color(0xFFE3B7AF); // deeper gum edge
  static const Color mouthWash = Color(0xFFFBEFE7); // pale cavity wash
}
