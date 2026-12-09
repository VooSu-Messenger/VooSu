import 'package:flutter/material.dart';

abstract final class SurfaceTokens {
  static const radiusSm = 8.0;
  static const radiusMd = 12.0;
  static const radiusLg = 16.0;
  static const radiusPill = 999.0;
  static const radiusBubble = 12.0;

  static BorderRadius get smRadius => BorderRadius.circular(radiusSm);
  static BorderRadius get mdRadius => BorderRadius.circular(radiusMd);
  static BorderRadius get lgRadius => BorderRadius.circular(radiusLg);
  static BorderRadius get pillRadius => BorderRadius.circular(radiusPill);

  static const foldersRailWidth = 64.0;
  static const listColumnWidth = 280.0;
  static const listWithFoldersWidth = listColumnWidth + foldersRailWidth;
}
