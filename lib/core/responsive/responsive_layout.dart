import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Breakpoint width constants for responsive layouts.
class Breakpoints {
  Breakpoints._();

  /// Compact / mobile breakpoint threshold (below this is mobile)
  static const double mobile = 600.0;

  /// Tablet / medium breakpoint threshold
  static const double tablet = 600.0;

  /// Desktop / expanded breakpoint threshold
  static const double desktop = 1024.0;

  /// Wide desktop breakpoint threshold
  static const double expanded = 1280.0;

  /// Standard max width for desktop readable content containers
  static const double maxContentWidth = 1100.0;

  /// Narrower max width for focused forms, prompts, and onboarding
  static const double maxFocusedWidth = 720.0;
}

/// Helper extension on [BuildContext] to quickly query responsive window tiers.
extension ResponsiveContext on BuildContext {
  /// Window width from [MediaQuery.sizeOf].
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Window height from [MediaQuery.sizeOf].
  double get screenHeight => MediaQuery.sizeOf(this).height;

  /// True if viewport width is less than the mobile breakpoint (`< 600px`).
  bool get isMobile => screenWidth < Breakpoints.mobile;

  /// True if viewport width is between mobile and desktop (`600px–1023px`).
  bool get isTablet =>
      screenWidth >= Breakpoints.mobile && screenWidth < Breakpoints.desktop;

  /// True if viewport width is equal to or greater than desktop (`>= 1024px`).
  bool get isDesktop => screenWidth >= Breakpoints.desktop;

  /// True if viewport is tablet or desktop (`>= 600px`).
  bool get isMediumOrExpanded => screenWidth >= Breakpoints.mobile;
}

/// Computes the column count from parent [BoxConstraints.maxWidth].
int adaptiveColumnCount(
  double maxWidth, {
  int maxColumns = 2,
  double twoColumnMinWidth = Breakpoints.tablet,
  double threeColumnMinWidth = Breakpoints.expanded,
}) {
  if (maxColumns >= 3 && maxWidth >= threeColumnMinWidth) return 3;
  if (maxColumns >= 2 && maxWidth >= twoColumnMinWidth) return 2;
  return 1;
}

/// Responsive builder widget that selects an appropriate layout
/// based on the available constraints from [LayoutBuilder].
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  /// Widget builder used for mobile widths (`< 600px`).
  final WidgetBuilder mobile;

  /// Optional widget builder for tablet widths (`600px–1023px`).
  final WidgetBuilder? tablet;

  /// Optional widget builder for desktop widths (`>= 1024px`).
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= Breakpoints.desktop && desktop != null) {
          return desktop!(context);
        }
        if (constraints.maxWidth >= Breakpoints.mobile && tablet != null) {
          return tablet!(context);
        }
        return mobile(context);
      },
    );
  }
}

/// Centers content with a responsive max width constraint for larger viewports.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.maxContentWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Builds a constraint-driven multi-column grid of variable-height widgets
/// inside non-scrolling layouts (e.g. sections of a [ListView] or [CustomScrollView]).
class AdaptiveCardGrid extends StatelessWidget {
  const AdaptiveCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxColumns = 2,
    this.twoColumnMinWidth = Breakpoints.tablet,
    this.threeColumnMinWidth = Breakpoints.expanded,
    this.spacing,
    this.equalizeRowHeight = true,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int maxColumns;
  final double twoColumnMinWidth;
  final double threeColumnMinWidth;
  final double? spacing;
  final bool equalizeRowHeight;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SizedBox.shrink();
    final gap = spacing ?? context.tokens.spaceMd;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = adaptiveColumnCount(
          constraints.maxWidth,
          maxColumns: maxColumns,
          twoColumnMinWidth: twoColumnMinWidth,
          threeColumnMinWidth: threeColumnMinWidth,
        );

        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < itemCount; i++) ...[
                itemBuilder(context, i),
                if (i < itemCount - 1) SizedBox(height: gap),
              ],
            ],
          );
        }

        final rowCount = (itemCount + columns - 1) ~/ columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int rowIndex = 0; rowIndex < rowCount; rowIndex++) ...[
              _buildGridRow(
                context,
                rowIndex: rowIndex,
                columns: columns,
                gap: gap,
              ),
              if (rowIndex < rowCount - 1) SizedBox(height: gap),
            ],
          ],
        );
      },
    );
  }

  Widget _buildGridRow(
    BuildContext context, {
    required int rowIndex,
    required int columns,
    required double gap,
  }) {
    final row = Row(
      crossAxisAlignment:
          equalizeRowHeight ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
      children: [
        for (int col = 0; col < columns; col++) ...[
          if (col > 0) SizedBox(width: gap),
          Expanded(
            child: (rowIndex * columns + col) < itemCount
                ? itemBuilder(context, rowIndex * columns + col)
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
    return equalizeRowHeight ? IntrinsicHeight(child: row) : row;
  }
}

/// Sliver variant of [AdaptiveCardGrid] for lazy rendering inside [CustomScrollView].
/// Uses [LayoutBuilder] / [SliverLayoutBuilder] so column count responds to
/// parent constraints, supporting variable-height cards without overflow.
class SliverAdaptiveCardGrid extends StatelessWidget {
  const SliverAdaptiveCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.maxColumns = 2,
    this.twoColumnMinWidth = Breakpoints.tablet,
    this.threeColumnMinWidth = Breakpoints.expanded,
    this.spacing,
    this.equalizeRowHeight = true,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int maxColumns;
  final double twoColumnMinWidth;
  final double threeColumnMinWidth;
  final double? spacing;
  final bool equalizeRowHeight;

  @override
  Widget build(BuildContext context) {
    final gap = spacing ?? context.tokens.spaceMd;

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = adaptiveColumnCount(
          constraints.crossAxisExtent,
          maxColumns: maxColumns,
          twoColumnMinWidth: twoColumnMinWidth,
          threeColumnMinWidth: threeColumnMinWidth,
        );

        if (columns == 1) {
          return SliverList.separated(
            itemCount: itemCount,
            separatorBuilder: (_, _) => SizedBox(height: gap),
            itemBuilder: itemBuilder,
          );
        }

        final rowCount = (itemCount + columns - 1) ~/ columns;
        return SliverList.separated(
          itemCount: rowCount,
          separatorBuilder: (_, _) => SizedBox(height: gap),
          itemBuilder: (context, rowIndex) {
            final row = Row(
              crossAxisAlignment: equalizeRowHeight
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              children: [
                for (int col = 0; col < columns; col++) ...[
                  if (col > 0) SizedBox(width: gap),
                  Expanded(
                    child: (rowIndex * columns + col) < itemCount
                        ? itemBuilder(context, rowIndex * columns + col)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
            return equalizeRowHeight ? IntrinsicHeight(child: row) : row;
          },
        );
      },
    );
  }
}
