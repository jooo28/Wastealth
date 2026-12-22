import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../core/widgets/app_preference_actions.dart';

String _t(BuildContext context, String en, String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

/// Opt-in, process-local aggregate counters. No stack traces, messages, user
/// IDs, network requests, persistence or changes to default error handling.
class DiagnosticCounters {
  int frames = 0, slowFrames = 0, frameworkErrors = 0;
  void recordFrame(Duration build, Duration raster) {
    frames++;
    if (build.inMicroseconds > 16667 || raster.inMicroseconds > 16667) slowFrames++;
  }
  void recordError() { frameworkErrors++; }
  void reset() { frames = 0; slowFrames = 0; frameworkErrors = 0; }
}

class LocalDiagnostics {
  LocalDiagnostics._();
  static final instance = LocalDiagnostics._();
  final counters = DiagnosticCounters();
  bool enabled = false;
  void Function(FlutterErrorDetails)? _previous, _handler;
  void _frames(List<FrameTiming> timings) {
    if (!enabled) return;
    for (final frame in timings) {
      counters.recordFrame(frame.buildDuration, frame.rasterDuration);
    }
  }
  void start() {
    if (enabled) return;
    counters.reset();
    _previous = FlutterError.onError;
    final previous = _previous;
    _handler = (details) {
      if (enabled) counters.recordError();
      previous?.call(details);
    };
    FlutterError.onError = _handler;
    enabled = true;
    SchedulerBinding.instance.addTimingsCallback(_frames);
  }
  void stop() {
    if (!enabled) return;
    enabled = false;
    SchedulerBinding.instance.removeTimingsCallback(_frames);
    if (identical(FlutterError.onError, _handler)) FlutterError.onError = _previous;
    _handler = null;
    _previous = null;
    counters.reset();
  }
}

class LocalDiagnosticsScreen extends StatefulWidget {
  const LocalDiagnosticsScreen({super.key});
  @override State<LocalDiagnosticsScreen> createState() => _LocalDiagnosticsScreenState();
}
class _LocalDiagnosticsScreenState extends State<LocalDiagnosticsScreen> {
  final diagnostics = LocalDiagnostics.instance;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Device diagnostics', 'ডিভাইস পর্যবেক্ষণ'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16) > 20 ? 80 : 56, actions: const [AppPreferenceActions()]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(_t(context, 'Local performance check', 'স্থানীয় পারফরম্যান্স পরীক্ষা'), style: Theme.of(context).textTheme.headlineSmall),
      Text(_t(context, 'Optional session-only counters. No personal data, logs or reports are saved or sent. Stop to clear. Monitoring continues until stopped or the app process exits.', 'ঐচ্ছিক চলতি সেশনের হিসাব। ব্যক্তিগত তথ্য, লগ বা রিপোর্ট সংরক্ষণ বা পাঠানো হয় না। বন্ধ করলে হিসাব মুছে যাবে। বন্ধ না করা পর্যন্ত বা অ্যাপের প্রসেস শেষ হওয়া পর্যন্ত পর্যবেক্ষণ চলবে।')),
      SwitchListTile(key: const ValueKey('diagnostics-switch'), title: Text(_t(context, 'Enable local diagnostics', 'স্থানীয় পর্যবেক্ষণ চালু করুন')), value: diagnostics.enabled, onChanged: (value) => setState(() { if (value) { diagnostics.start(); } else { diagnostics.stop(); } })),
      if (diagnostics.enabled) ...[
        Card(child: ListTile(title: Text(_t(context, 'Measured frames', 'পরিমাপ করা ফ্রেম')), subtitle: Text('${diagnostics.counters.frames}'))),
        Card(child: ListTile(title: Text(_t(context, 'Frames over 16.7 ms (build or raster)', '১৬.৭ মিলিসেকেন্ডের বেশি ফ্রেম (বিল্ড বা রাস্টার)')), subtitle: Text('${diagnostics.counters.slowFrames}'))),
        Card(child: ListTile(title: Text(_t(context, 'Reported Flutter framework errors', 'রিপোর্ট করা Flutter ফ্রেমওয়ার্ক ত্রুটি')), subtitle: Text('${diagnostics.counters.frameworkErrors}'))),
        OutlinedButton.icon(onPressed: () => setState(() {}), icon: const Icon(Icons.refresh), label: Text(_t(context, 'Refresh counters', 'হিসাব হালনাগাদ'))),
      ],
      Text(_t(context, 'The frame threshold is a 60 Hz reference, not measured FPS. This does not capture native crashes, all asynchronous failures, or guarantee crash-free operation.', 'ফ্রেমের সীমা ৬০ হার্টজের তুলনামূলক মান, পরিমাপ করা FPS নয়। এটি নেটিভ ক্র্যাশ বা সব অ্যাসিঙ্ক্রোনাস ত্রুটি ধরে না এবং ক্র্যাশমুক্ত থাকার নিশ্চয়তা নয়।')),
    ]),
  );
}
