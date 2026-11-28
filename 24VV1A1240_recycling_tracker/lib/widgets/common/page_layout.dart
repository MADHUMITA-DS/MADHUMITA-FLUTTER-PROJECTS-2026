import 'package:flutter/material.dart';

/// Wraps the content of a screen inside a scroll view and keeps the
/// content readable on big phones and tablets by limiting the width.
class PageLayout extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final CrossAxisAlignment crossAxisAlignment;

  const PageLayout({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(16),
    this.maxWidth = 720,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: crossAxisAlignment,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Grid of cards that automatically fits the screen width:
/// 1 column on a small phone, 2 - 3 columns on bigger screens / tablets.
class StatGrid extends StatelessWidget {
  final List<Widget> children;
  final double maxItemWidth;
  final double spacing;

  /// Fixed height of every card, so cards with a different amount of text
  /// never overflow.
  final double itemExtent;

  const StatGrid({
    super.key,
    required this.children,
    this.maxItemWidth = 190,
    this.spacing = 12,
    this.itemExtent = 152,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // One column on a small phone, more columns when there is space.
        final columns = (constraints.maxWidth / maxItemWidth)
            .floor()
            .clamp(1, 4)
            .toInt();
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          mainAxisExtent: itemExtent,
          children: children,
        );
      },
    );
  }
}
