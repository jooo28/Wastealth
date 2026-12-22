import 'package:flutter/material.dart';

/// Only actionable controls are shown. Confirmed, single-page live feeds do
/// not need a permanent footer. Scope remains available to accessibility and
/// the user via a tooltip whenever counts/search may cover only one page.
class QuietPageActions extends StatelessWidget {
  const QuietPageActions({super.key, this.onPrevious, this.onNext,
    this.onRefresh, this.pageScoped = false});
  final VoidCallback? onPrevious, onNext, onRefresh;
  final bool pageScoped;

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    if (onPrevious == null && onNext == null && onRefresh == null && !pageScoped) {
      return const SizedBox.shrink();
    }
    return Wrap(alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
        if (pageScoped) Tooltip(
          message: bn ? 'সংখ্যা, অনুসন্ধান ও সাজানো দেখানো তথ্যের জন্য। অন্য তথ্য দেখতে পাতা বদলান।' : 'Counts, search and filters apply to the items shown. Browse other pages for more.',
          triggerMode: TooltipTriggerMode.tap,
          child: Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        if (onPrevious != null) TextButton.icon(onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left), label: Text(bn ? 'আগের পাতা' : 'Previous')),
        if (onNext != null) TextButton.icon(onPressed: onNext,
          icon: const Icon(Icons.chevron_right), label: Text(bn ? 'পরের পাতা' : 'Next')),
        if (onRefresh != null) IconButton(onPressed: onRefresh,
          tooltip: bn ? 'হালনাগাদ' : 'Refresh', icon: const Icon(Icons.refresh)),
      ]);
  }
}
