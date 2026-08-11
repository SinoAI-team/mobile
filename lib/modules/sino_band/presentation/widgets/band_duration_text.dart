import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/generated/app_locale_keys.dart';

const _durationKeys = AppLocaleKeys.sino_band;

/// Displays a localized hours/minutes duration with smaller, muted units.
///
/// The localized duration string is kept as the source of truth for spacing
/// and ordering. Numeric and unit tokens are styled independently after the
/// string is resolved, so Uzbek, Cyrillic Uzbek, Russian, and English keep
/// their existing formatting conventions.
class BandDurationText extends StatelessWidget {
  const BandDurationText({
    super.key,
    required this.minutes,
    required this.numberStyle,
    required this.unitStyle,
    this.textAlign = TextAlign.start,
  });

  final int minutes;
  final TextStyle numberStyle;
  final TextStyle unitStyle;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final hours = minutes ~/ 60;
    final minuteValue = minutes % 60;
    final hourUnit = _durationKeys.hourShort.tr();
    final minuteUnit = _durationKeys.minShort.tr();
    final duration = _durationKeys.displayDurationHoursMinutes.tr(
      namedArgs: <String, String>{
        'hours': '$hours',
        'hour_unit': hourUnit,
        'minutes': '$minuteValue',
        'minute_unit': minuteUnit,
      },
    );
    final spans = _styledSpans(
      duration,
      tokens: <({String text, TextStyle style})>[
        (text: '$hours', style: numberStyle),
        (text: hourUnit, style: unitStyle),
        (text: '$minuteValue', style: numberStyle),
        (text: minuteUnit, style: unitStyle),
      ],
    );

    return RichText(
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.visible,
      text: TextSpan(children: spans),
    );
  }

  List<InlineSpan> _styledSpans(
    String text, {
    required List<({String text, TextStyle style})> tokens,
  }) {
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final token in tokens) {
      final tokenStart = text.indexOf(token.text, cursor);
      if (tokenStart < 0) {
        return <InlineSpan>[TextSpan(text: text, style: numberStyle)];
      }
      if (tokenStart > cursor) {
        spans.add(
          TextSpan(
            text: text.substring(cursor, tokenStart),
            style: numberStyle,
          ),
        );
      }
      spans.add(TextSpan(text: token.text, style: token.style));
      cursor = tokenStart + token.text.length;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: numberStyle));
    }
    return spans;
  }
}
