import 'package:equatable/equatable.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_daily_summary.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';

enum BandDetailKind {
  heartRate,
  bloodPressure,
  spo2,
  temperature,
  stress,
  steps,
  calories,
  distance,
  sleep,
  met,
  ecg,
}

extension BandDetailKindX on BandDetailKind {
  bool get usesDailySummary => switch (this) {
    BandDetailKind.steps ||
    BandDetailKind.calories ||
    BandDetailKind.distance ||
    BandDetailKind.sleep => true,
    _ => false,
  };

  String? get recordType => switch (this) {
    BandDetailKind.heartRate => 'heart_rate',
    BandDetailKind.bloodPressure => 'blood_pressure',
    BandDetailKind.spo2 => 'spo2',
    BandDetailKind.temperature => 'temperature',
    BandDetailKind.stress => 'stress',
    BandDetailKind.met => 'met',
    BandDetailKind.steps => 'steps',
    BandDetailKind.ecg => 'ecg',
    BandDetailKind.calories ||
    BandDetailKind.distance ||
    BandDetailKind.sleep => null,
  };
}

class BandDayStatistics extends Equatable {
  const BandDayStatistics({
    required this.date,
    required this.count,
    this.latest,
    this.minimum,
    this.maximum,
    this.average,
    this.secondaryLatest,
    this.secondaryMinimum,
    this.secondaryMaximum,
    this.secondaryAverage,
  });

  final DateTime date;
  final int count;
  final double? latest;
  final double? minimum;
  final double? maximum;
  final double? average;
  final double? secondaryLatest;
  final double? secondaryMinimum;
  final double? secondaryMaximum;
  final double? secondaryAverage;

  bool get hasData => count > 0 && latest != null;

  @override
  List<Object?> get props => <Object?>[
    date,
    count,
    latest,
    minimum,
    maximum,
    average,
    secondaryLatest,
    secondaryMinimum,
    secondaryMaximum,
    secondaryAverage,
  ];
}

class BandTrendPoint extends Equatable {
  const BandTrendPoint({
    required this.date,
    required this.value,
    this.secondaryValue,
  });

  final DateTime date;
  final double value;
  final double? secondaryValue;

  @override
  List<Object?> get props => <Object?>[date, value, secondaryValue];
}

class BandDetailSnapshot extends Equatable {
  const BandDetailSnapshot({
    required this.kind,
    required this.selectedDate,
    this.dailySummary,
    this.statistics,
    this.records = const <BandRecord>[],
    this.trend = const <BandTrendPoint>[],
  });

  final BandDetailKind kind;
  final DateTime selectedDate;
  final BandDailySummary? dailySummary;
  final BandDayStatistics? statistics;
  final List<BandRecord> records;
  final List<BandTrendPoint> trend;

  bool get hasData =>
      dailySummary != null || statistics?.hasData == true || records.isNotEmpty;

  @override
  List<Object?> get props => <Object?>[
    kind,
    selectedDate,
    dailySummary,
    statistics,
    records,
    trend,
  ];
}
