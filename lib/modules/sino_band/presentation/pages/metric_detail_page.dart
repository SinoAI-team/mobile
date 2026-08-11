import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/interactions/w_button.dart';
import 'package:sinoai/globals/widgets/keep_screen_awake.dart';
import 'package:sinoai/globals/widgets/progress_bar/app_circle_progress_bar.dart';
import 'package:sinoai/globals/widgets/wrappers/bottomsheet_wrapper.dart';
import 'package:sinoai/globals/widgets/wrappers/screen_wrapper.dart';
import 'package:sinoai/modules/sino_band/domain/repo/sino_band_repository.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_state.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/sino_metric_spec.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_measuring_screen.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_line_chart.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_status.dart';
import 'package:sinoai/utils/text_styles.dart';

part '../widgets/metric_detail_shell_widgets.dart';
part '../widgets/metric_detail_live_widgets.dart';
part '../widgets/metric_detail_analysis_widgets.dart';
part '../dialog/metric_info_sheet.dart';

const _k = AppLocaleKeys.sino_band;

void _trackMetricDetailClick(String elementId) {
  trackAnalyticsClick(
    elementId: AnalyticsElementId.open(elementId),
    featureKey: AnalyticsFeatureKey.band,
    position: 'metric_detail',
  );
}

// TODO(sino_band): per-day history + trend charts come from the backend
// (/api/band/history) once the contract lands — today shows the live session.

class MetricDetailPage extends StatelessWidget {
  const MetricDetailPage({
    super.key,
    required this.spec,
    this.initialValueText,
  });

  final SinoMetricSpec spec;
  final String? initialValueText;

  @override
  Widget build(BuildContext context) {
    final type = spec.liveType;
    if (type == null) {
      final isMet = identical(spec, SinoMetricSpec.met);
      return _Scaffold(
        spec: spec,
        child: _UpcomingBody(
          spec: spec,
          valueText: isMet ? initialValueText : null,
          valueInfo: isMet ? AppLocaleKeys.sino_band.infoMet : null,
        ),
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider<MetricDetailBloc>(
          create: (_) => MetricDetailBloc(
            serviceLocator<SinoBandRepository>(),
            serviceLocator<SinoBandConnectionBloc>(),
            type,
          ),
        ),
        BlocProvider<SinoBandConnectionBloc>.value(
          value: serviceLocator<SinoBandConnectionBloc>(),
        ),
      ],
      child: BlocBuilder<MetricDetailBloc, MetricDetailState>(
        builder: (context, state) => PopScope(
          // Same full-screen measuring treatment as VitalDetailPage: while a
          // one-shot reading is in flight the measuring screen covers the
          // WHOLE page (app bar included) and its black Stop is the only exit.
          canPop: !state.isMeasuring,
          child: Stack(
            children: [
              _Scaffold(
                spec: spec,
                child:
                    BlocBuilder<
                      SinoBandConnectionBloc,
                      SinoBandConnectionState
                    >(
                      builder: (context, conn) => KeepScreenAwake(
                        active: state.isMeasuring,
                        child: _LiveBody(
                          spec: spec,
                          state: state,
                          connected: conn.isReady,
                          initialValueText: initialValueText,
                        ),
                      ),
                    ),
              ),
              if (state.isMeasuring)
                Positioned.fill(
                  child: BandMeasuringScreen(
                    spec: spec,
                    duration: context.read<MetricDetailBloc>().measureTimeout,
                    onStop: () => context.read<MetricDetailBloc>().add(
                      const MetricDetailEvent.stopMeasurement(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
