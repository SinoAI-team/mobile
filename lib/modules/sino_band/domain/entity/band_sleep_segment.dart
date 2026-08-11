import 'package:equatable/equatable.dart';

enum BandSleepStage { awake, insomnia, rem, light, deep }

class BandSleepSegment extends Equatable {
  const BandSleepSegment({
    required this.stage,
    required this.startedAt,
    required this.durationMin,
    this.isInferred = false,
  });

  final BandSleepStage stage;
  final DateTime startedAt;
  final int durationMin;

  /// True only for an app-derived gap between adjacent vendor sessions.
  /// Vendor-reported awake stages keep this false so raw and inferred data
  /// remain distinguishable throughout persistence and presentation.
  final bool isInferred;

  DateTime get endedAt => startedAt.add(Duration(minutes: durationMin));

  @override
  List<Object?> get props => <Object?>[
    stage,
    startedAt,
    durationMin,
    isInferred,
  ];
}
