import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/theme/app_theme.dart';

import '../bloc/market_cubit.dart';

/// Compact live/paused indicator with the measured update rate and a
/// pause/resume button. Shown at the top of the Market tab.
class FeedStatusStrip extends StatelessWidget {
  const FeedStatusStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MarketCubit, MarketState>(
      buildWhen: (a, b) =>
          a.isRunning != b.isRunning ||
          a.measuredUpdatesPerSecond != b.measuredUpdatesPerSecond ||
          a.ticksPerSecond != b.ticksPerSecond,
      builder: (context, state) {
        final running = state.isRunning;
        final dot = running
            ? context.marketColors.gain
            : context.colors.outline;
        final subtle = AppText.numeric(
          context.textTheme.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        );
        return Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.m,
            AppSpace.xs,
            AppSpace.xs,
            AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.m),
            border: Border.all(color: context.colors.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.circle, size: 10, color: dot),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      running ? 'Simulated feed live' : 'Feed paused',
                      style: context.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      running
                          ? '${state.measuredUpdatesPerSecond} updates/s · '
                                '${state.ticksPerSecond}/s per stock'
                          : 'Prices are frozen',
                      style: subtle,
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: context.read<MarketCubit>().toggleFeed,
                icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow),
                label: Text(running ? 'Pause' : 'Resume'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Feed stress-test settings: ticks per stock per second, and the
/// measured rate. Opened from the tune icon on the Market tab.
class FeedControlsSheet extends StatelessWidget {
  const FeedControlsSheet({super.key});

  static Future<void> show(BuildContext context) {
    final cubit = context.read<MarketCubit>();
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const FeedControlsSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.m,
          0,
          AppSpace.m,
          AppSpace.l,
        ),
        child: BlocBuilder<MarketCubit, MarketState>(
          builder: (context, state) {
            final cubit = context.read<MarketCubit>();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Market feed', style: context.textTheme.titleLarge),
                const SizedBox(height: AppSpace.xs),
                Text(
                  'One simulated feed drives every price in the app. Raise '
                  'the rate to stress-test the UI.',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpace.l),
                Text(
                  'Ticks per stock per second',
                  style: context.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpace.s),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final rate in MarketCubit.rateOptions)
                      ButtonSegment(value: rate, label: Text('$rate')),
                  ],
                  selected: {state.ticksPerSecond},
                  onSelectionChanged: (s) => cubit.setTicksPerSecond(s.first),
                ),
                const SizedBox(height: AppSpace.m),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Target',
                        value: '${state.targetUpdatesPerSecond}/s',
                      ),
                    ),
                    Expanded(
                      child: _Stat(
                        label: 'Received (last second)',
                        value: '${state.measuredUpdatesPerSecond}/s',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.l),
                FilledButton.tonalIcon(
                  onPressed: cubit.toggleFeed,
                  icon: Icon(
                    state.isRunning ? Icons.pause_rounded : Icons.play_arrow,
                  ),
                  label: Text(state.isRunning ? 'Pause feed' : 'Resume feed'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: AppText.numeric(
            context.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
