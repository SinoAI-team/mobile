import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/app_logo_loader.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/ecg/ecg_state.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/ecg_wave_view.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;
const _ecgWaveCardHeight = 340.0;

/// The live ECG surface keeps one outer height across idle, measuring, and
/// stopped states. Status content uses only the space it needs; the waveform
/// expands into the remainder without changing the page layout.
class EcgWaveCard extends StatelessWidget {
  const EcgWaveCard({super.key, required this.state});

  final EcgState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _ecgWaveCardHeight,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: bandCardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          if (state.isMeasuring) ...<Widget>[
            const _MeasuringLabel(),
            const SizedBox(height: 4),
            Text(
              _k.ecgPageHoldStill.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.descriptionLRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
            const SizedBox(height: 12),
          ] else if (state.samples.isEmpty) ...<Widget>[
            const Icon(Icons.monitor_heart_outlined, size: 44, color: bandEcg),
            const SizedBox(height: 8),
            Text(
              _k.ecgPageHint.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => EcgWaveView(
                samples: state.samples,
                color: bandEcg,
                height: constraints.maxHeight,
                sampleRateHz: state.waveformRateHz,
                signalUnit: state.signalUnit,
                timeUnitLabel: _k.secShort.tr(),
                amplitudeUnitLabel: _k.displayUnitMillivolt.tr(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live "Measuring… mm:ss" label. Its ticker exists only while this status is
/// mounted and is disposed as soon as measurement ends.
class _MeasuringLabel extends StatefulWidget {
  const _MeasuringLabel();

  @override
  State<_MeasuringLabel> createState() => _MeasuringLabelState();
}

class _MeasuringLabelState extends State<_MeasuringLabel> {
  Timer? _timer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _seconds++),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _elapsed {
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const AppLogoLoader(size: 18),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            _k.ecgPageMeasuring.tr(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMSemiBold(
              context,
            ).copyWith(color: bandEcg),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _elapsed,
          style: AppTextStyles.bodyMSemiBold(
            context,
          ).copyWith(color: stormGrey),
        ),
      ],
    );
  }
}
