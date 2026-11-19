import 'package:flutter/material.dart';

/// The Trend Ride logo - a circular neon badge on its own square dark
/// background, so it's clipped to a circle here rather than shown as a
/// square with visible dark corners around the ring. Use this everywhere
/// the logo needs to sit inline on an existing screen; the OS already
/// masks the separate launcher-icon version into a circle/squircle on its
/// own, so that one doesn't need this.
class AppLogo extends StatelessWidget {
  final double width;

  const AppLogo({super.key, this.width = 120});

  @override
  Widget build(BuildContext context) {
    // logo.png is a ~1000px source image; without cacheWidth, Flutter
    // decodes it at full resolution and keeps that raster in the image
    // cache the first time any AppLogo loads, no matter how small it's
    // actually drawn here - this widget is used all over the app (auth
    // screens, headers, ...), so that decode/memory cost was being paid
    // repeatedly for a badge that's almost always under 120px on screen.
    final pixelWidth = (width * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox(
        width: width,
        height: width,
        child: Image.asset(
          'assets/images/logo.png',
          fit: BoxFit.cover,
          cacheWidth: pixelWidth,
          cacheHeight: pixelWidth,
        ),
      ),
    );
  }
}
