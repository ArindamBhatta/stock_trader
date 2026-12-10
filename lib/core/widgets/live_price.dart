import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../market_data/price_history.dart';
import '../market_data/quote.dart';
import '../market_data/quotes_cubit.dart';
import '../money/money.dart';
import '../theme/app_theme.dart';
import 'sparkline.dart';

/// Rebuilds [builder] only when **this** symbol's quote changes.
///
/// This is the one place widgets subscribe to prices. Because it selects a
/// single `Equatable` quote from the central state, a tick for TCS does not
/// rebuild an INFY row, and the list holding the rows is not rebuilt at all.
/// The subscription is keyed by symbol, so reordering or removing rows can
/// never show another stock's price.
class LiveQuoteBuilder extends StatelessWidget {
  const LiveQuoteBuilder({
    super.key,
    required this.symbol,
    required this.builder,
  });

  final String symbol;
  final Widget Function(BuildContext context, Quote? quote) builder;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<QuotesCubit, QuotesState, Quote?>(
      selector: (state) => state[symbol],
      builder: builder,
    );
  }
}

/// The LTP, with a short green or red background flash when it changes.
class FlashingPrice extends StatefulWidget {
  const FlashingPrice({super.key, required this.quote, this.style});

  final Quote quote;
  final TextStyle? style;

  @override
  State<FlashingPrice> createState() => _FlashingPriceState();
}

class _FlashingPriceState extends State<FlashingPrice>
    with SingleTickerProviderStateMixin {
  // Starts finished (value 1 = no flash). The ticker is muted while the
  // screen is off-stage (inactive tab), so hidden tabs do not animate.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  PriceDirection _direction = PriceDirection.unchanged;

  @override
  void didUpdateWidget(FlashingPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPrice = oldWidget.quote.ltpPaise;
    final newPrice = widget.quote.ltpPaise;
    if (oldWidget.quote.symbol == widget.quote.symbol && newPrice != oldPrice) {
      _direction = newPrice > oldPrice
          ? PriceDirection.up
          : PriceDirection.down;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final market = context.marketColors;
    final flashColor = switch (_direction) {
      PriceDirection.up => market.gain,
      PriceDirection.down => market.loss,
      PriceDirection.unchanged => Colors.transparent,
    };
    final text = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s,
        vertical: AppSpace.xs / 2,
      ),
      child: Text(
        Money.formatInr(widget.quote.ltpPaise),
        style: AppText.numeric(
          widget.style ??
              context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _controller,
      child: text,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(
            flashColor.withValues(alpha: 0.28),
            flashColor.withValues(alpha: 0),
            _controller.value,
          ),
          borderRadius: BorderRadius.circular(AppRadius.s),
        ),
        child: child,
      ),
    );
  }
}

enum ChangeFormat {
  /// `+12.35 (+0.42%)`
  amountAndPercent,

  /// `+0.42%`
  percent,

  /// `+₹12.35`
  amount,
}

/// Change since the previous close, coloured by sign. With [showArrow] an
/// up or down triangle is shown in front, so the direction does not rely on
/// colour alone.
class PriceChangeText extends StatelessWidget {
  const PriceChangeText({
    super.key,
    required this.quote,
    this.style,
    this.format = ChangeFormat.amountAndPercent,
    this.showArrow = false,
  });

  final Quote quote;
  final TextStyle? style;
  final ChangeFormat format;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final change = quote.changePaise;
    final color = context.marketColors.forValue(
      change,
      context.colors.onSurfaceVariant,
    );
    final percent = Money.formatBps(quote.changeBps);
    final text = switch (format) {
      ChangeFormat.amountAndPercent =>
        '${Money.formatInr(change, showPlusSign: true, withSymbol: false)} '
            '($percent)',
      ChangeFormat.percent => percent,
      ChangeFormat.amount => Money.formatInr(change, showPlusSign: true),
    };
    final effective = AppText.numeric(
      (style ?? context.textTheme.bodySmall)?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
    if (!showArrow || change == 0) return Text(text, style: effective);
    final size = (effective?.fontSize ?? 12) * 0.6;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Painted, not a ▲ character: not every font has the glyph.
        CustomPaint(
          size: Size(size, size * 0.8),
          painter: _TrianglePainter(up: change > 0, color: color),
        ),
        SizedBox(width: size * 0.5),
        Text(text, style: effective),
      ],
    );
  }
}

class _TrianglePainter extends CustomPainter {
  _TrianglePainter({required this.up, required this.color});

  final bool up;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = up
        ? (Path()
            ..moveTo(size.width / 2, 0)
            ..lineTo(size.width, size.height)
            ..lineTo(0, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width, 0)
            ..lineTo(size.width / 2, size.height));
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) =>
      old.up != up || old.color != color;
}

/// A sparkline of one stock's recent prices, green or red by its day
/// change. Selects only that stock's history, so other stocks' ticks do not
/// repaint it.
class LiveSparkline extends StatelessWidget {
  const LiveSparkline({
    super.key,
    required this.symbol,
    this.points = 60,
    this.strokeWidth = 1.6,
    this.showBaseline = false,
    this.showLastDot = false,
  });

  final String symbol;

  /// How many recent points to draw (see [PriceHistory.bucket]).
  final int points;
  final double strokeWidth;

  /// Draws the previous close as a dashed line.
  final bool showBaseline;
  final bool showLastDot;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<QuotesCubit, QuotesState, (PriceHistory?, Quote?)>(
      selector: (state) => (state.histories[symbol], state[symbol]),
      builder: (context, data) {
        final (history, quote) = data;
        if (history == null || quote == null) return const SizedBox.shrink();
        return Sparkline(
          points: history.lastPoints(points),
          color: context.marketColors.forValue(
            quote.changePaise,
            context.colors.outline,
          ),
          strokeWidth: strokeWidth,
          baseline: showBaseline ? quote.prevClosePaise : null,
          showLastDot: showLastDot,
        );
      },
    );
  }
}

/// Shown where a quote is missing (for example a symbol that is no longer
/// listed).
class PriceUnavailable extends StatelessWidget {
  const PriceUnavailable({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Price unavailable',
    style: context.textTheme.bodySmall?.copyWith(color: context.colors.error),
  );
}
