import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/wrappers/screen_wrapper.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_state.dart';
import 'package:sinoai/utils/text_styles.dart';

part '../widgets/sleep_detail_visuals.dart';
part '../widgets/sleep_detail_cards.dart';

const _k = AppLocaleKeys.sino_band;

// Sleep palette (data-viz colors, matching the sleep metric tile).
const _deepColor = bandSleepDeep;
const _lightColor = bandSleepLight;
const _awakeColor = bandWarning;

const _goalMin = 8 * 60;

/// Sleep detail: donut of time-asleep vs the 8h goal, quality score, and a
/// deep/light/awake stage breakdown. Data comes from the band's sleep history
/// (fake in dev) via the connection cubit.
class SleepDetailPage extends StatelessWidget {
  const SleepDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = serviceLocator<SinoBandConnectionBloc>();
    return BlocProvider<SinoBandConnectionBloc>.value(
      value: cubit,
      child: ScreenWrapper(
        title: _k.metricsSleep.tr(),
        child: BlocBuilder<SinoBandConnectionBloc, SinoBandConnectionState>(
          builder: (context, state) {
            final sleep = state.sleep;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Card(
                    child: Column(
                      children: [
                        SizedBox(
                          width: 190,
                          height: 190,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (_, t, _) => CustomPaint(
                              painter: _SleepDonutPainter(
                                progress:
                                    (sleep?.asleepMin ?? 0) / _goalMin * t,
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      sleep != null
                                          ? _fmtMin(sleep.asleepMin)
                                          : _k.displayUnavailable.tr(),
                                      style:
                                          AppTextStyles.displayMMedium(
                                            context,
                                          ).copyWith(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      _k.sleepPageTotal.tr(),
                                      style: AppTextStyles.descriptionLRegular(
                                        context,
                                      ).copyWith(color: stormGrey),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _k.sleepPageGoal.tr(),
                          style: AppTextStyles.descriptionLRegular(
                            context,
                          ).copyWith(color: stormGrey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (sleep != null && sleep.asleepMin > 0) ...[
                    _SleepStagesBar(sleep: sleep),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      _ChipCard(
                        icon: Icons.bedtime,
                        color: _deepColor,
                        label: _k.sleepPageTotal.tr(),
                        value: sleep != null
                            ? _fmtMin(sleep.asleepMin)
                            : _k.displayUnavailable.tr(),
                      ),
                      const SizedBox(width: 10),
                      _ChipCard(
                        icon: Icons.stars,
                        color: _awakeColor,
                        label: _k.sleepPageQuality.tr(),
                        value: sleep?.score != null
                            ? _k.displayPercentage.tr(
                                namedArgs: {'value': '${sleep!.score}'},
                              )
                            : _k.displayUnavailable.tr(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StageRow(
                          color: _deepColor,
                          label: _k.sleepPageDeep.tr(),
                          minutes: sleep?.deepMin,
                          total: sleep?.asleepMin,
                        ),
                        const SizedBox(height: 12),
                        _StageRow(
                          color: _lightColor,
                          label: _k.sleepPageLight.tr(),
                          minutes: sleep?.lightMin,
                          total: sleep?.asleepMin,
                        ),
                        const SizedBox(height: 12),
                        _StageRow(
                          color: _awakeColor,
                          label: _k.sleepPageAwake.tr(),
                          minutes: sleep?.awakeMin,
                          total: sleep?.asleepMin,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
