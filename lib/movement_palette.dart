import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'movement_markers.dart';
import 'movement_skin_guides.dart';

// One palette drives covers, stills and both poses of the bundled animation.
ImageFrameBuilder movementPalette(String mediaId, {int? stillFrame}) =>
    (context, child, frame, _) {
      final semantics = child is Semantics ? child : null;
      final raw = semantics?.child ?? child;
      if (raw is! RawImage ||
          raw.image == null ||
          raw.invertColors ||
          frame == null) {
        return child;
      }
      final marked = _PaletteFrame(
        raw,
        movementMarkers[mediaId],
        movementSkinGuides[mediaId],
        stillFrame,
      );
      return semantics == null
          ? marked
          : Semantics.fromProperties(
              properties: semantics.properties,
              container: semantics.container,
              child: marked,
            );
    };

class _PaletteFrame extends StatefulWidget {
  const _PaletteFrame(this.raw, this.markers, this.skinGuide, this.stillFrame);

  final RawImage raw;
  final MovementMarkers? markers;
  final MovementSkinGuide? skinGuide;
  final int? stillFrame;

  @override
  State<_PaletteFrame> createState() => _PaletteFrameState();
}

class _PaletteFrameState extends State<_PaletteFrame> {
  static ui.FragmentProgram? _compiledProgram;
  static final _program =
      ui.FragmentProgram.fromAsset(
        'shaders/movement_palette.frag',
      ).then<ui.FragmentProgram?>(
        (program) => _compiledProgram = program,
        onError: (Object _) => null,
      );

  ui.FragmentShader? _shader;
  ui.Image? _skinMask;

  @override
  void didUpdateWidget(_PaletteFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.skinGuide != widget.skinGuide) {
      _skinMask?.dispose();
      _skinMask = null;
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _skinMask?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final program = _compiledProgram;
    if (program != null) return _buildArtwork(context, program);
    return FutureBuilder(
      future: _program,
      builder: (context, snapshot) {
        final program = snapshot.data;
        return program == null ? widget.raw : _buildArtwork(context, program);
      },
    );
  }

  Widget _buildArtwork(BuildContext context, ui.FragmentProgram program) {
    final raw = widget.raw;
    final guide = widget.skinGuide;
    if (guide != null) _skinMask ??= _paintSkinMask(guide);
    return CustomPaint(
      size: Size(
        raw.width ?? raw.image!.width / raw.scale,
        raw.height ?? raw.image!.height / raw.scale,
      ),
      painter: _PalettePainter(
        raw.image!,
        _shader ??= program.fragmentShader(),
        raw.fit ?? BoxFit.scaleDown,
        raw.alignment.resolve(Directionality.maybeOf(context)),
        widget.markers,
        _skinMask,
        guide?.pose,
        widget.stillFrame,
      ),
    );
  }
}

ui.Image _paintSkinMask(MovementSkinGuide guide) {
  // Stack both poses in one half-resolution texture to keep decode costs low.
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(.5);
  final paint = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .7);
  for (final outlines in [guide.start, guide.finish]) {
    for (final outline in outlines) {
      final path = Path()..moveTo(outline[0].toDouble(), outline[1].toDouble());
      for (var i = 2; i < outline.length; i += 2) {
        path.lineTo(outline[i].toDouble(), outline[i + 1].toDouble());
      }
      canvas.drawPath(path..close(), paint);
    }
    canvas.translate(0, 280);
  }
  final picture = recorder.endRecording();
  final mask = picture.toImageSync(196, 280);
  picture.dispose();
  return mask;
}

class _PalettePainter extends CustomPainter {
  const _PalettePainter(
    this.image,
    this.shader,
    this.fit,
    this.alignment,
    this.markers,
    this.skinMask,
    this.skinPose,
    this.stillFrame,
  );

  final ui.Image image;
  final ui.FragmentShader shader;
  final BoxFit fit;
  final Alignment alignment;
  final MovementMarkers? markers;
  final ui.Image? skinMask;
  final MarkerPose? skinPose;
  final int? stillFrame;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(fit, imageSize, size);
    final source = alignment.inscribe(fitted.source, Offset.zero & imageSize);
    final destination = alignment.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    final marks = markers;
    final pose = stillFrame == null ? skinPose ?? marks?.pose : null;
    final (x, y, midpoint, direction) = pose ?? (0, 0, 0.0, 0);
    final start =
        (stillFrame == 1 ? marks?.finish : marks?.start) ??
        const <MovementMarker>[];
    final finish = pose == null
        ? const <MovementMarker>[]
        : marks?.finish ?? [];
    shader
      ..setFloat(0, destination.left)
      ..setFloat(1, destination.top)
      ..setFloat(2, destination.width)
      ..setFloat(3, destination.height)
      ..setFloat(4, source.left / imageSize.width)
      ..setFloat(5, source.top / imageSize.height)
      ..setFloat(6, source.width / imageSize.width)
      ..setFloat(7, source.height / imageSize.height)
      ..setFloat(8, (x + .5) / 392)
      ..setFloat(9, (y + .5) / 280)
      ..setFloat(10, midpoint)
      ..setFloat(11, direction.toDouble())
      ..setFloat(28, skinMask == null ? 0 : 1)
      ..setFloat(29, stillFrame == 1 ? 1 : 0)
      ..setImageSampler(0, image)
      ..setImageSampler(1, skinMask ?? image);
    _writeMarkers(12, start);
    _writeMarkers(20, finish);
    canvas.drawRect(destination, Paint()..shader = shader);
  }

  void _writeMarkers(int offset, List<MovementMarker> points) {
    for (var index = 0; index < 2; index++) {
      final (x, y, radiusX, radiusY) = index < points.length
          ? points[index]
          : (0, 0, 0, 0);
      final slot = offset + index * 4;
      shader
        ..setFloat(slot, x / 392)
        ..setFloat(slot + 1, y / 280)
        ..setFloat(slot + 2, radiusX / 392)
        ..setFloat(slot + 3, radiusY / 280);
    }
  }

  @override
  bool shouldRepaint(_PalettePainter old) =>
      old.image != image ||
      old.fit != fit ||
      old.alignment != alignment ||
      old.markers != markers ||
      old.skinMask != skinMask ||
      old.skinPose != skinPose ||
      old.stillFrame != stillFrame;
}
