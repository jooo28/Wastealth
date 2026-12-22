import 'package:flutter/material.dart';

/// Keep results reachable when translated controls wrap, the keyboard opens,
/// or accessibility text grows. The controls scroll independently if needed.
class AdaptiveFeed extends StatelessWidget {
  const AdaptiveFeed({super.key, required this.header, required this.content,
    this.headerFraction = .48});
  final List<Widget> header;
  final Widget content;
  final double headerFraction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    return Column(children: [
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight * headerFraction),
        child: SingleChildScrollView(
          primary: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: header),
        ),
      ),
      Expanded(child: content),
    ]);
  });
}

class FeedLoadError extends StatelessWidget {
  const FeedLoadError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    return Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.cloud_off_outlined, size: 32, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(height: 8),
        Text(bn ? 'লোড করা যায়নি। সংযোগ ও শিক্ষার্থী যাচাই পরীক্ষা করুন।' : 'Unable to load. Check your connection and student verification.', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(bn ? 'আবার চেষ্টা করুন' : 'Try again')),
      ]),
    ));
  }
}

/// No synthetic progress percentages, continuous shimmer, or network writes.
class FeedSkeleton extends StatelessWidget {
  const FeedSkeleton({super.key});
  @override Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    final s = Theme.of(context).colorScheme;
    return Semantics(liveRegion: true, label: bn ? 'তথ্য লোড হচ্ছে' : 'Loading information', child: ListView(padding: const EdgeInsets.all(16), children: [
      const LinearProgressIndicator(),
      const SizedBox(height: 12),
      Text(bn ? 'তথ্য লোড হচ্ছে…' : 'Loading information…'),
      for (var i=0;i<3;i++) Card(child:Padding(padding:const EdgeInsets.all(16),child:ExcludeSemantics(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Container(width:120,height:14,decoration:BoxDecoration(color:s.surfaceContainerHighest,borderRadius:BorderRadius.circular(6))),
        const SizedBox(height:12),
        Container(width:double.infinity,height:12,decoration:BoxDecoration(color:s.surfaceContainerHighest,borderRadius:BorderRadius.circular(6))),
        const SizedBox(height:8),
        Container(width:80,height:12,decoration:BoxDecoration(color:s.surfaceContainerHighest,borderRadius:BorderRadius.circular(6))),
      ])))),
    ]));
  }
}

/// A cached/pending snapshot is not proof of connectivity or a committed write.
class DataFreshnessNotice extends StatelessWidget {
  const DataFreshnessNotice({super.key, required this.cached});
  final bool cached;
  @override Widget build(BuildContext context) {
    final bn=Localizations.localeOf(context).languageCode=='bn';
    final s=Theme.of(context).colorScheme;
    if (!cached) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(children: [
        Icon(Icons.cloud_off_outlined, size: 18, color: s.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(
          bn ? 'তথ্য হালনাগাদ না হওয়া পর্যন্ত কিছু কাজ বন্ধ থাকবে।' : 'Some actions are unavailable until information updates.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
        )),
      ]),
    );
  }
}

/// Only a neutral read-only summary is rendered until Firestore confirms the
/// snapshot. Canonical online actions and their validation are unchanged.
class CachedTransactionView extends StatelessWidget {
  const CachedTransactionView({super.key, required this.title, required this.pending, required this.onRetry});
  final String title;
  final bool pending;
  final VoidCallback onRetry;
  @override Widget build(BuildContext context) {
    final bn=Localizations.localeOf(context).languageCode=='bn';
    final scheme=Theme.of(context).colorScheme;
    return ListView(padding:const EdgeInsets.all(16),children:[
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(Icons.cloud_off_outlined,color:scheme.primary,size:32),
        const SizedBox(height:12),
        Text(title,style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:8),
        Text(pending?(bn?'আপনার পরিবর্তন নিশ্চিত হচ্ছে…':'Confirming your changes…'):(bn?'সংযোগ প্রয়োজন':'Connection needed'),style:Theme.of(context).textTheme.titleMedium),
        const SizedBox(height:8),
        Text(bn?'সর্বশেষ অবস্থা দেখতে ও লেনদেন চালিয়ে যেতে সংযোগ দিন।':'Reconnect to view the latest status and continue your transaction.'),
        const SizedBox(height:12),
        OutlinedButton.icon(onPressed:onRetry,icon:const Icon(Icons.refresh),label:Text(bn?'আবার সংযোগ করুন':'Reconnect')),
      ]))),
    ]);
  }
}
