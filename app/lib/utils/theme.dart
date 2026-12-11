import 'package:flutter/material.dart';

/// One seed colour (calm teal) gives every Material 3 colour role,
/// the same algorithm the Figma variables were generated with.
const _seed = Color(0xFF00796B);

final lightTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: _seed),
);

final darkTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: Brightness.dark,
  ),
);

const warningContainer = Color(0x33D7C223);
const onWarningContainerLight = Color(0xFF241A00);
const onWarningContainerDark = Color(0xFFFFE08A);
