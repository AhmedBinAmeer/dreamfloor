import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import '../../viewmodels/battery_view_model.dart';

/// The frosted pane every glass widget is built from: it blurs what is behind
/// it, lays a faint white fill on top and draws a fading 1px border.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(Radii.md)),
    this.glow = true,
    this.strong = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool glow; // a soft coloured light instead of a hard shadow
  final bool strong; // the panel version: more blur, fill and colour

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Blur is costly for the graphics chip, so a low battery replaces it with
    // an almost solid fill. (Null when there is no battery provider.)
    final saving = context.watch<BatteryViewModel?>()?.isSaving ?? false;
    final fill = saving
        ? context.colors.surfaceContainer.withValues(
            alpha: GlassStyle.solidFill,
          )
        : Colors.white.withValues(
            alpha: dark ? GlassStyle.darkFill : GlassStyle.lightFill,
          );
    // A white edge would vanish on a light background.
    final edge = dark ? Colors.white : context.colors.onSurface;
    final panel = strong && !saving;
    final blur = strong ? GlassStyle.panelBlur : GlassStyle.blur;

    Widget pane = CustomPaint(
      foregroundPainter: _BorderPainter(borderRadius, edge),
      // Material, so that ListTiles and buttons inside can draw their ripple.
      child: Material(
        type: MaterialType.transparency,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: panel ? null : fill,
            gradient: panel ? _panelFill(dark) : null,
          ),
          child: panel
              ? CustomPaint(painter: _GlowPainter(context.colors), child: child)
              : child,
        ),
      ),
    );
    if (!saving) {
      pane = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: pane,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          if (glow)
            BoxShadow(
              color: context.colors.primary.withValues(alpha: GlassStyle.glow),
              blurRadius: GlassStyle.glowRadius,
              // Only outside the pane, so it does not tint the glass.
              blurStyle: BlurStyle.outer,
            ),
        ],
      ),
      // The clip keeps the blur inside the rounded corners.
      child: ClipRRect(borderRadius: borderRadius, child: pane),
    );
  }
}

/// The panel fill: stronger at the top, fading towards the bottom.
LinearGradient _panelFill(bool dark) {
  final (top, bottom) = dark
      ? GlassStyle.panelDarkFill
      : GlassStyle.panelLightFill;
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.white.withValues(alpha: top),
      Colors.white.withValues(alpha: bottom),
    ],
  );
}

/// Teal light at the top and gold light at the bottom, inside the glass, as
/// if the frosted pane were lit from behind.
class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.colors);

  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    void glow(Color color, Offset centre, double radius) {
      canvas.drawRect(
        all,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: GlassStyle.panelLight),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }

    glow(colors.primary, Offset(0, size.height * 0.05), size.width);
    glow(colors.secondary, Offset(size.width, size.height), size.width * 0.9);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.colors != colors;
}

/// A tile that sits on a glass panel: a faint fill and an edge, but no blur
/// of its own (blurring glass again costs a lot and adds little).
class GlassTile extends StatelessWidget {
  const GlassTile({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final edge = dark ? Colors.white : context.colors.onSurface;
    const radius = BorderRadius.all(Radius.circular(Radii.md));
    return CustomPaint(
      foregroundPainter: _BorderPainter(radius, edge),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: (dark ? Colors.white : context.colors.primary).withValues(
            alpha: GlassStyle.tileFill,
          ),
        ),
        child: Padding(padding: const EdgeInsets.all(Space.md), child: child),
      ),
    );
  }
}

class _BorderPainter extends CustomPainter {
  const _BorderPainter(this.radius, this.color);

  final BorderRadius radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRRect(
      radius.toRRect(area).deflate(GlassStyle.borderWidth / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = GlassStyle.borderWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: GlassStyle.borderTop),
            color.withValues(alpha: GlassStyle.borderBottom),
          ],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.color != color || old.radius != radius;
}

/// A card made of glass.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.lg),
    this.margin = const EdgeInsets.all(Space.xs), // like a Card
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: GlassSurface(
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// The body of a bottom sheet. Show it with a transparent sheet:
/// showModalBottomSheet(backgroundColor: Colors.transparent, ...).
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GlassSurface(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.lg)),
    child: SafeArea(
      top: false,
      child: Padding(padding: const EdgeInsets.all(Space.lg), child: child),
    ),
  );
}

/// A dialog made of glass, with a title, a body and buttons.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    child: GlassSurface(
      borderRadius: const BorderRadius.all(Radius.circular(Radii.lg)),
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.md),
            // Scrolls instead of overflowing with very large text.
            Flexible(child: SingleChildScrollView(child: content)),
            const SizedBox(height: Space.lg),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: Space.sm,
              children: actions,
            ),
          ],
        ),
      ),
    ),
  );
}

/// An app bar that turns to glass. Use it with
/// Scaffold(extendBodyBehindAppBar: true) so content can scroll under it.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({super.key, required this.title, this.actions});

  final Widget title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: title,
    actions: actions,
    backgroundColor: Colors.transparent,
    scrolledUnderElevation: 0,
    flexibleSpace: const GlassSurface(
      borderRadius: BorderRadius.zero,
      glow: false,
      child: SizedBox.expand(),
    ),
  );
}

/// A group of settings or rows: a small caption and a glass card around
/// the rows, so long screens read as clear sections.
class GlassSection extends StatelessWidget {
  const GlassSection({super.key, required this.title, required this.children});

  final String title; // already translated
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.md,
            Space.lg,
            Space.md,
            Space.xs,
          ),
          child: Text(
            title.toUpperCase(), // Urdu has no capitals, so it is unchanged
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias, // keeps row ripples in the corners
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// A small glass tile with a caption above a number, for rows of figures.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});

  final String label; // already translated
  final Widget value; // e.g. a Text or an AnimatedNumber

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GlassTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 2,
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: Space.xs),
            // scaleDown shrinks a long number instead of overflowing.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
                child: value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiles in rows of [columns] that all share the width; one per row when the
/// text is very large.
class StatTiles extends StatelessWidget {
  const StatTiles({super.key, required this.tiles, this.columns = 3});

  final List<Widget> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(10) > 15;
    final perRow = large ? 1 : columns;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - Space.sm * (perRow - 1)) / perRow;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}
