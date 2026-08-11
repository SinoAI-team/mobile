part of '../pages/ecg_history_detail_page.dart';

class _EcgHistorySummaryCard extends StatelessWidget {
  const _EcgHistorySummaryCard({required this.record});

  final BandRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            DateFormat('d MMM yyyy, HH:mm').format(record.measuredAt),
            style: AppTextStyles.descriptionLRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _EcgHistoryStat(
                  label: _k.ecgPagePulse.tr(),
                  value:
                      record.value?.round().toString() ??
                      _k.displayUnavailable.tr(),
                  unit: _k.displayUnitBpm.tr(),
                ),
              ),
              Expanded(
                child: _EcgHistoryStat(
                  label: _k.displayLabelHrv.tr(),
                  value: record.hrv?.toString() ?? _k.displayUnavailable.tr(),
                  unit: _k.displayUnitMillisecond.tr(),
                ),
              ),
              Expanded(
                child: _EcgHistoryStat(
                  label: _k.ecgDuration.tr(),
                  value: record.waveformDuration == null
                      ? _k.displayUnavailable.tr()
                      : _formatReplayDuration(record.waveformDuration!),
                  unit: '',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EcgHistoryStat extends StatelessWidget {
  const _EcgHistoryStat({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.descriptionMRegular(
            context,
          ).copyWith(color: stormGrey),
        ),
        const SizedBox(height: 3),
        Text.rich(
          TextSpan(
            text: value,
            style: AppTextStyles.bodyMSemiBold(context),
            children: <InlineSpan>[
              if (unit.isNotEmpty)
                TextSpan(
                  text: ' $unit',
                  style: AppTextStyles.descriptionMRegular(
                    context,
                  ).copyWith(color: stormGrey),
                ),
            ],
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _EcgWaveformExplorer extends StatelessWidget {
  const _EcgWaveformExplorer({
    required this.record,
    required this.traceDuration,
    required this.replayController,
    required this.horizontalController,
    required this.zoom,
    required this.canReplay,
    required this.hasStartedReplay,
    required this.autoFollow,
    required this.onGeometry,
    required this.onManualScroll,
    required this.onTogglePlayback,
    required this.onRestart,
    required this.onSeek,
    required this.onToggleAutoFollow,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.basePixelsPerSecond,
  });

  final BandRecord record;
  final Duration traceDuration;
  final EcgReplayController replayController;
  final ScrollController horizontalController;
  final double zoom;
  final bool canReplay;
  final bool hasStartedReplay;
  final bool autoFollow;
  final void Function(double contentWidth, double viewportWidth) onGeometry;
  final VoidCallback onManualScroll;
  final VoidCallback onTogglePlayback;
  final VoidCallback onRestart;
  final ValueChanged<double> onSeek;
  final VoidCallback onToggleAutoFollow;
  final VoidCallback? onZoomOut;
  final VoidCallback? onZoomIn;
  final double basePixelsPerSecond;

  @override
  Widget build(BuildContext context) {
    final samples = record.samples ?? const <double>[];
    final rate = record.waveformRateHz;
    final signalUnit = record.waveformSignalUnit ?? EcgSignalUnit.adc;
    final displayProgress = canReplay && hasStartedReplay
        ? replayController.progress
        : 1.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _k.ecgWaveform.tr(),
                  style: AppTextStyles.bodyMSemiBold(context),
                ),
              ),
              IconButton(
                key: const ValueKey<String>('ecg_zoom_out'),
                onPressed: _trackedEcgReplay(
                  'btn_sino_band_ecg_zoom_out',
                  onZoomOut,
                ),
                tooltip: _k.ecgZoomOut.tr(),
                color: _ecgColor,
                icon: const Icon(Icons.zoom_out, size: 21),
              ),
              Text(
                '${(zoom * 100).round()}%',
                style: AppTextStyles.descriptionLRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
              IconButton(
                key: const ValueKey<String>('ecg_zoom_in'),
                onPressed: _trackedEcgReplay(
                  'btn_sino_band_ecg_zoom_in',
                  onZoomIn,
                ),
                tooltip: _k.ecgZoomIn.tr(),
                color: _ecgColor,
                icon: const Icon(Icons.zoom_in, size: 21),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final durationSeconds =
                  traceDuration.inMicroseconds / Duration.microsecondsPerSecond;
              final contentWidth = rate == null
                  ? constraints.maxWidth
                  : math.max(
                      constraints.maxWidth,
                      durationSeconds * basePixelsPerSecond * zoom,
                    );
              onGeometry(contentWidth, constraints.maxWidth);
              return NotificationListener<UserScrollNotification>(
                onNotification: (notification) {
                  if (notification.direction != ScrollDirection.idle) {
                    onManualScroll();
                  }
                  return false;
                },
                child: Scrollbar(
                  controller: horizontalController,
                  thumbVisibility: rate != null,
                  child: SingleChildScrollView(
                    key: const ValueKey<String>(
                      'ecg_history_horizontal_scroll',
                    ),
                    controller: horizontalController,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: contentWidth,
                      height: 246,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          EcgWaveView(
                            samples: samples,
                            color: _ecgColor,
                            height: 230,
                            sampleRateHz: rate,
                            signalUnit: signalUnit,
                            viewportDuration: traceDuration > Duration.zero
                                ? traceDuration
                                : EcgWaveformGeometry.defaultViewportDuration,
                            timeAxis: EcgTimeAxis.elapsed,
                            timeUnitLabel: _k.secShort.tr(),
                            amplitudeUnitLabel: _k.displayUnitMillivolt.tr(),
                            traceProgress: displayProgress,
                          ),
                          if (canReplay && hasStartedReplay)
                            Positioned(
                              left: (contentWidth * replayController.progress)
                                  .clamp(0, contentWidth - 1),
                              top: 0,
                              bottom: 16,
                              child: Container(
                                key: const ValueKey<String>(
                                  'ecg_replay_playhead',
                                ),
                                width: 1.5,
                                color: _ecgColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            rate == null ? _k.ecgLegacyStaticHint.tr() : _k.ecgScrollHint.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.descriptionMRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
          if (canReplay) ...<Widget>[
            const SizedBox(height: 8),
            Slider(
              key: const ValueKey<String>('ecg_replay_slider'),
              value: hasStartedReplay ? replayController.progress : 1,
              activeColor: _ecgColor,
              onChanged: onSeek,
              onChangeEnd: (_) => _trackEcgReplay('control_sino_band_ecg_seek'),
            ),
            Row(
              children: <Widget>[
                IconButton.filled(
                  key: const ValueKey<String>('ecg_replay_play_pause'),
                  onPressed: _trackedEcgReplay(
                    'btn_sino_band_ecg_playback',
                    onTogglePlayback,
                  ),
                  tooltip: replayController.isPlaying
                      ? _k.ecgReplayPause.tr()
                      : _k.ecgReplayPlay.tr(),
                  style: IconButton.styleFrom(
                    backgroundColor: _ecgColor,
                    foregroundColor: white,
                  ),
                  icon: Icon(
                    replayController.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('ecg_replay_restart'),
                  onPressed: _trackedEcgReplay(
                    'btn_sino_band_ecg_restart',
                    onRestart,
                  ),
                  tooltip: _k.ecgReplayRestart.tr(),
                  color: _ecgColor,
                  icon: const Icon(Icons.replay_rounded),
                ),
                IconButton(
                  key: const ValueKey<String>('ecg_replay_auto_follow'),
                  onPressed: _trackedEcgReplay(
                    'btn_sino_band_ecg_auto_follow',
                    onToggleAutoFollow,
                  ),
                  tooltip: autoFollow
                      ? _k.ecgAutoFollowOn.tr()
                      : _k.ecgAutoFollowOff.tr(),
                  color: _ecgColor,
                  icon: Icon(
                    autoFollow
                        ? Icons.my_location_rounded
                        : Icons.location_searching_rounded,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_formatReplayDuration(hasStartedReplay ? replayController.elapsed : traceDuration)} / '
                  '${_formatReplayDuration(traceDuration)}',
                  key: const ValueKey<String>('ecg_replay_elapsed'),
                  style: AppTextStyles.bodySRegular(
                    context,
                  ).copyWith(color: stormGrey),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EcgHistoryNotice extends StatelessWidget {
  const _EcgHistoryNotice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: serviceTileBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: stormGrey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.descriptionMRegular(
                context,
              ).copyWith(color: stormGrey, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
