import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/ecg_waveform_geometry.dart';

void main() {
  test('time geometry moves existing points by one fixed sample interval', () {
    final first = EcgWaveformGeometry.layout(
      samples: List<double>.generate(100, (index) => index.toDouble()),
      width: 750,
      height: 200,
      signalUnit: EcgSignalUnit.adc,
      sampleRateHz: 125,
    );
    final second = EcgWaveformGeometry.layout(
      samples: List<double>.generate(101, (index) => index.toDouble()),
      width: 750,
      height: 200,
      signalUnit: EcgSignalUnit.adc,
      sampleRateHz: 125,
      amplitudeRange: first.amplitudeRange,
    );

    final oldLastInSecond = second.points.firstWhere(
      (point) => point.sampleIndex == 99,
    );
    const sampleStep = 750 / (750 - 1);
    expect(first.points.last.x - oldLastInSecond.x, closeTo(sampleStep, 1e-9));
    expect(second.points.last.x, closeTo(750, 1e-9));
    expect(second.viewportDurationSeconds, closeTo(6, 1e-9));
  });

  test('session amplitude range expands but never shrinks', () {
    final first = EcgWaveformGeometry.resolveAmplitudeRange(
      samples: const <double>[-10, 20],
      signalUnit: EcgSignalUnit.adc,
    );
    final second = EcgWaveformGeometry.resolveAmplitudeRange(
      samples: const <double>[-2, 4],
      signalUnit: EcgSignalUnit.adc,
      previous: first,
    );
    final third = EcgWaveformGeometry.resolveAmplitudeRange(
      samples: const <double>[-30, 25],
      signalUnit: EcgSignalUnit.adc,
      previous: second,
    );

    expect((first.min, first.max), (-10, 20));
    expect((second.min, second.max), (-10, 20));
    expect((third.min, third.max), (-30, 25));
  });

  test('millivolt input starts with a physical plus/minus two mV scale', () {
    final range = EcgWaveformGeometry.resolveAmplitudeRange(
      samples: const <double>[-0.2, 0.8],
      signalUnit: EcgSignalUnit.millivolt,
    );

    expect((range.min, range.max), (-2, 2));
  });

  test(
    'pixel-bucket decimation retains narrow positive and negative peaks',
    () {
      final samples = List<double>.filled(1000, 0)
        ..[333] = 99
        ..[667] = -88;
      final layout = EcgWaveformGeometry.layout(
        samples: samples,
        width: 10,
        height: 200,
        signalUnit: EcgSignalUnit.adc,
        sampleRateHz: 100,
        viewportDuration: const Duration(seconds: 10),
      );

      expect(layout.points.length, lessThanOrEqualTo(20));
      expect(layout.points.map((point) => point.value), contains(99));
      expect(layout.points.map((point) => point.value), contains(-88));
    },
  );
}
