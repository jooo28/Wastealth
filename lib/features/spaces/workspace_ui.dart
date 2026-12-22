import '../../core/release/runtime_ui_flags.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

String workspaceText(BuildContext context, String en, String bn) =>
    Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

/// Optional local interaction flag; never gates a transaction or permission.
class WorkspaceFeedback {
  static const hapticsEnabled = bool.fromEnvironment('WASTEALTH_WORKSPACE_HAPTICS', defaultValue: true);
  static Future<void> selection() async {
    try { await HapticFeedback.selectionClick(); } catch (_) { /* Unsupported platform. */ }
  }
}

typedef WorkspaceWords = (String, String);
String workspaceWords(BuildContext context, WorkspaceWords words) =>
    workspaceText(context, words.$1, words.$2);

/// Respect the platform's reduced-motion and accessibility preferences.
bool workspaceReducedMotion(BuildContext context) {
  final media = MediaQuery.of(context);
  return media.disableAnimations || media.accessibleNavigation;
}

/// A short entrance only. Theme/locale rebuilds do not restart the animation.
class WorkspaceEntrance extends StatelessWidget {
  const WorkspaceEntrance({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (workspaceReducedMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, -8 * (1 - value)), child: child,
        ),
      ),
    );
  }
}

/// Floating appearance, but occupies normal Scaffold layout space. Quick
/// actions never overlap the scrollable content or the system navigation bar.
class WorkspaceActionDock extends StatelessWidget {
  const WorkspaceActionDock({super.key, required this.onQuickActions,
    this.onResume, this.resumeLabel});
  final VoidCallback? onQuickActions, onResume;
  final String? resumeLabel;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), s = theme.colorScheme;
    return SafeArea(top: false, minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Material(
        color: s.surface, elevation: 5, shadowColor: s.shadow.withValues(alpha: .22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: s.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: const EdgeInsets.all(6), child: Row(children: [
          Expanded(child: FilledButton(
            key: const ValueKey('workspace-quick-actions'),
            onPressed: onQuickActions,
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
            child: Row(children: [
              const Icon(Icons.dashboard_customize_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(workspaceText(context, 'Quick actions', 'দ্রুত কাজ বেছে নিন'))),
              const Icon(Icons.keyboard_arrow_up_rounded, size: 20),
            ]),
          )),
          if (resumeLabel != null) ...[
            const SizedBox(width: 6),
            IconButton(
              key: const ValueKey('workspace-resume-action'),
              tooltip: resumeLabel!, onPressed: onResume,
              color: s.primary, icon: const Icon(Icons.history_rounded),
            ),
          ],
        ])),
      ),
    );
  }
}

/// All colours derive from the currently active Material colour scheme.
class WorkspaceHero extends StatelessWidget {
  const WorkspaceHero({super.key, required this.title, required this.subtitle,
    required this.icon, required this.action, required this.onAction});
  final String title, subtitle, action;
  final IconData icon;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), s = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color.alphaBlend(s.primary.withValues(alpha: .16), s.surface), s.surface]),
        boxShadow: [BoxShadow(color: s.shadow.withValues(alpha: .09), blurRadius: 18, offset: const Offset(0, 7))],
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: Text(workspaceText(context, 'YOUR CAMPUS WORKSPACE', 'আপনার ক্যাম্পাস স্পেস'), style: theme.textTheme.labelMedium?.copyWith(color: s.primary))), Container(width: 48, height: 48, decoration: BoxDecoration(
            color: s.primary.withValues(alpha: .10), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: s.primary.withValues(alpha: .22))),
            child: Icon(icon, size: 27, color: s.primary))]),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.headlineSmall?.copyWith(color: s.onSurface, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Row(children: [Expanded(child: Text(action)), const SizedBox(width: 8), const Icon(Icons.arrow_forward_rounded)]))),
        ],
      )),
    );
  }
}

/// Content-sized tiles, with equal heights within each row. Keep the grid
/// alive when the enclosing lazy ListView scrolls past it: revealed cards do
/// not replay simply because they leave the viewport.
class WorkspaceActionGrid extends StatefulWidget {
  const WorkspaceActionGrid({super.key, required this.cards});
  final List<WorkspaceActionCard> cards;

  @override
  State<WorkspaceActionGrid> createState() => _WorkspaceActionGridState();
}

class _WorkspaceActionGridState extends State<WorkspaceActionGrid>
    with AutomaticKeepAliveClientMixin<WorkspaceActionGrid> {
  final Set<Key> _revealed = <Key>{};
  @override
  bool get wantKeepAlive => true;

  Widget _tile(int index) {
    final card = widget.cards[index];
    final id = card.key ?? ValueKey<int>(index);
    return WorkspaceScrollReveal(
      key: ValueKey<Key>(id),
      fromLeft: index.isEven,
      alreadyRevealed: _revealed.contains(id),
      onRevealed: () => _revealed.add(id),
      child: card,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      // No fixed aspect ratio: Bengali, accessibility text scaling and
      // narrower screens get as much vertical room as they need.
      final twoColumns = constraints.maxWidth >= 290 &&
          (constraints.maxWidth - 12) / 2 >= 138 * scale;
      final stride = twoColumns ? 2 : 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.cards.length; i += stride)
            Padding(
              padding: EdgeInsets.only(bottom: i + stride < widget.cards.length ? 12 : 0),
              child: twoColumns && i + 1 < widget.cards.length
                  ? IntrinsicHeight(child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _tile(i)),
                        const SizedBox(width: 12),
                        Expanded(child: _tile(i + 1)),
                      ],
                    ))
                  : _tile(i),
            ),
        ],
      );
    });
  }
}

/// Animate only when the actual (untransformed) layout bounds intersect the
/// nearest scroll viewport. The ListView can build cards ahead of time; that
/// must not start their entrances. No timers, dependencies or looping motion.
class WorkspaceScrollReveal extends StatefulWidget {
  const WorkspaceScrollReveal({super.key, required this.fromLeft,
    required this.child, this.alreadyRevealed = false, this.onRevealed});
  final bool fromLeft, alreadyRevealed;
  final VoidCallback? onRevealed;
  final Widget child;

  @override
  State<WorkspaceScrollReveal> createState() => _WorkspaceScrollRevealState();
}

class _WorkspaceScrollRevealState extends State<WorkspaceScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _eased;
  ScrollPosition? _position;
  bool _queued = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _started = widget.alreadyRevealed;
    _controller = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 360), value: _started ? 1 : 0);
    _eased = _controller.drive(CurveTween(curve: Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (_position != position) {
      _position?.removeListener(_queueCheck);
      _position = position;
      _position?.addListener(_queueCheck);
    }
    _queueCheck();
  }

  void _queueCheck() {
    if (_queued || !mounted || (_started && _controller.isCompleted)) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted) return;
      final reduced = workspaceReducedMotion(context);
      if (reduced) {
        if (!_started) {
          _started = true;
          widget.onRevealed?.call();
        }
        _controller.value = 1;
        return;
      }
      if (_started) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport is RenderBox && viewport.attached && viewport.hasSize) {
        final origin = box.localToGlobal(Offset.zero, ancestor: viewport);
        if (!origin.dx.isFinite || !origin.dy.isFinite) return;
        final bounds = origin & box.size;
        final visible = Offset.zero & viewport.size;
        if (!bounds.overlaps(visible)) return;
      }
      _started = true;
      widget.onRevealed?.call();
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _position?.removeListener(_queueCheck);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _queueCheck();
    final reduced = workspaceReducedMotion(context);
    return AnimatedBuilder(
      animation: _eased,
      child: widget.child,
      builder: (context, child) {
        final value = reduced ? 1.0 : _eased.value;
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset((widget.fromLeft ? -34 : 34) * (1 - value),
              6 * (1 - value)),
            child: IgnorePointer(ignoring: value == 0, child: child),
          ),
        );
      },
    );
  }
}

class WorkspaceActionCard extends StatefulWidget {
  const WorkspaceActionCard({super.key, required this.title, required this.subtitle,
    required this.icon, required this.onTap, this.boxed = false});
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool boxed;

  @override
  State<WorkspaceActionCard> createState() => _WorkspaceActionCardState();
}

class _WorkspaceActionCardState extends State<WorkspaceActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), s = t.colorScheme;
    final boxed = widget.boxed;
    final reduced = workspaceReducedMotion(context);
    final badge = Container(width: 42, height: 42,
      decoration: BoxDecoration(color: s.primary.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(13)),
      child: Icon(widget.icon, color: s.primary, size: boxed ? 26 : 24));
    final label = Text(widget.title, style: t.textTheme.titleMedium?.copyWith(
      color: s.onSurface, fontWeight: FontWeight.w700));
    final detail = Text(widget.subtitle, style: t.textTheme.bodySmall?.copyWith(
      color: s.onSurfaceVariant));
    final arrow = Icon(boxed ? Icons.arrow_outward_rounded : Icons.chevron_right_rounded,
      color: s.primary, size: boxed ? 19 : 20);
    final content = boxed
      ? ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 124),
          child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [badge, const Spacer(), arrow]),
              const SizedBox(height: 12),
              label,
              const SizedBox(height: 5),
              detail,
            ]),
        )
      : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          badge, const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, const SizedBox(height: 4), detail])),
          const SizedBox(width: 8),
          Container(width: 30, height: 30,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: s.primary.withValues(alpha: .08)), child: arrow),
        ]);
    final card = Card(color: s.surface, elevation: boxed ? 3 : 1,
      shadowColor: s.shadow.withValues(alpha: boxed ? .22 : .15),
      margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(boxed ? 21 : 18),
        side: BorderSide(color: s.outlineVariant)),
      child: InkWell(onTap: () {
          if (boxed && !reduced && WorkspaceFeedback.hapticsEnabled && RuntimeUiFlags.current.value.workspaceHaptics) {
            unawaited(WorkspaceFeedback.selection());
          }
          widget.onTap();
        },
        onHighlightChanged: boxed && !reduced ? (pressed) {
          if (mounted && _pressed != pressed) setState(() => _pressed = pressed);
        } : null,
        child: Padding(padding: const EdgeInsets.all(14), child: content)));
    if (!boxed) return card;
    return AnimatedScale(scale: _pressed && !reduced ? .97 : 1,
      duration: reduced ? Duration.zero : const Duration(milliseconds: 110),
      curve: Curves.easeOut, child: card);
  }
}

class WorkspaceGuide extends StatelessWidget {
  const WorkspaceGuide({super.key, required this.steps});
  final List<WorkspaceWords> steps;
  @override Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    // Keep the expansion bool separate from the enclosing ListView's
    // PageStorage scroll offset (double), including when rebuilt offscreen.
    child: ExpansionTile(
      key: const PageStorageKey<String>('workspace-guide-expanded'),
      maintainState: true, leading: const Icon(Icons.route_outlined), title: Text(workspaceText(context, 'How it works', 'যেভাবে কাজ করে')),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
        for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: _StepLine(number: i + 1, label: workspaceWords(context, steps[i]))),
      ]));
}

class _StepLine extends StatelessWidget {
  const _StepLine({required this.number, required this.label, this.complete = false, this.current = false});
  final int number;
  final String label;
  final bool complete, current;
  @override Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 32, height: 32, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: complete || current ? s.primary : s.surfaceContainerHighest), child: complete ? Icon(Icons.check_rounded, size: 18, color: s.onPrimary) : Text('$number', style: TextStyle(color: current ? s.onPrimary : s.onSurfaceVariant))),
      const SizedBox(width: 12), Expanded(child: Padding(padding: const EdgeInsets.only(top: 5), child: Text(label, style: TextStyle(color: current ? s.primary : s.onSurface, fontWeight: current ? FontWeight.w700 : FontWeight.normal)))),
    ]);
  }
}

/// No optimistic progress: the index is derived from an actual stored status.
class WorkspaceProgress extends StatelessWidget {
  const WorkspaceProgress({super.key, required this.steps, required this.status, required this.statusLabel, this.next});
  final List<(String, WorkspaceWords)> steps;
  final String status, statusLabel;
  final String? next;
  @override Widget build(BuildContext context) {
    final index = steps.indexWhere((step) => step.$1 == status);
    final theme = Theme.of(context), s = theme.colorScheme;
    return WorkspaceSection(title: workspaceText(context, 'Your progress', 'আপনার অগ্রগতি'), icon: Icons.timeline_rounded, children: [
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: s.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(index < 0 ? Icons.info_outline : index == steps.length - 1 ? Icons.check_circle_outline : Icons.timelapse_rounded, color: s.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(child: Text(statusLabel, style: theme.textTheme.titleMedium?.copyWith(color: s.onSurfaceVariant, fontWeight: FontWeight.w700))),
      ])),
      if (index >= 0) ...[
        const SizedBox(height: 8),
        for (var i = 0; i < steps.length; i++) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: _StepLine(number: i + 1, label: workspaceWords(context, steps[i].$2), complete: i < index || (i == index && index == steps.length - 1), current: i == index)),
      ],
      if (next != null && index >= 0) ...[const SizedBox(height: 12), Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: s.secondaryContainer, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(workspaceText(context, 'Next action', 'পরবর্তী করণীয়'), style: theme.textTheme.labelLarge?.copyWith(color: s.onSecondaryContainer)),
        const SizedBox(height: 5), Text(next!, style: theme.textTheme.bodyMedium?.copyWith(color: s.onSecondaryContainer)),
      ]))],
    ]);
  }
}

class WorkspaceSection extends StatelessWidget {
  const WorkspaceSection({super.key, required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;
  @override Widget build(BuildContext context) {
    final t = Theme.of(context), s = t.colorScheme;
    return Card(margin: const EdgeInsets.only(bottom: 12), color: s.surface, elevation: 1, shadowColor: s.shadow.withValues(alpha: .12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: s.outlineVariant)),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: s.primary), const SizedBox(width: 10), Expanded(child: Text(title, style: t.textTheme.titleMedium?.copyWith(color: s.onSurface, fontWeight: FontWeight.w700)))]),
        const SizedBox(height: 12), ...children,
      ])));
  }
}

class WorkspaceFact extends StatelessWidget {
  const WorkspaceFact({super.key, required this.label, required this.value});
  final String label, value;
  @override Widget build(BuildContext context) {
    final t = Theme.of(context), s = t.colorScheme;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant)),
      const SizedBox(height: 3), Text(value, style: t.textTheme.bodyLarge?.copyWith(color: s.onSurface)),
    ]));
  }
}

/// A true step-by-step form. Offstage fields remain mounted and registered
/// with the original Form, preserving controllers and final validation.
/// Continue never sends a write. Only the original final submit does.
class WorkspaceForm extends StatefulWidget {
  const WorkspaceForm({super.key, required this.sections, this.canAdvance, this.busy = false});
  final List<(WorkspaceWords, IconData, List<Widget>)> sections;
  final bool Function(int step)? canAdvance;
  final bool busy;
  @override State<WorkspaceForm> createState() => _WorkspaceFormState();
}
class _WorkspaceFormState extends State<WorkspaceForm> {
  late final List<GlobalKey> anchors = List.generate(widget.sections.length, (_) => GlobalKey());
  int _step = 0;
  bool _validateCurrent() {
    var valid = true;
    void visit(Element element) {
      if (element is StatefulElement && element.state is FormFieldState) {
        final field = element.state as FormFieldState;
        if (!field.validate()) valid = false;
      }
      element.visitChildren(visit);
    }
    anchors[_step].currentContext?.visitChildElements(visit);
    return valid && (widget.canAdvance?.call(_step) ?? true);
  }
  void _jump(int index) {
    if (widget.busy) return;
    FocusScope.of(context).unfocus();
    if (index > _step && !_validateCurrent()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(workspaceText(context,'Check the required information in this step.','এই ধাপের প্রয়োজনীয় তথ্য যাচাই করুন।'))));
      return;
    }
    setState(() => _step = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = anchors[_step].currentContext;
      if (target != null) Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 200), alignment: 0);
    });
  }
  @override Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(workspaceText(context, 'Step ${_step+1} of ${widget.sections.length}', 'ধাপ ${_step+1} / ${widget.sections.length}'), style: Theme.of(context).textTheme.labelLarge?.copyWith(color:s.onSurface)),
      const SizedBox(height: 8),
      Row(children: [for(var i=0;i<widget.sections.length;i++) Expanded(child: Padding(padding:const EdgeInsets.symmetric(horizontal:2),child: Container(height:5,decoration:BoxDecoration(color:i<=_step?s.primary:s.outlineVariant,borderRadius:BorderRadius.circular(8)))))]),
      const SizedBox(height: 12),
      for (var i = 0; i < widget.sections.length; i++) Offstage(offstage:i!=_step, child: ExcludeFocus(excluding:i!=_step, child: TickerMode(enabled:i==_step, child: WorkspaceSection(key: anchors[i], title: workspaceWords(context, widget.sections[i].$1), icon: widget.sections[i].$2, children: widget.sections[i].$3)))),
      if (_step < widget.sections.length - 1) FilledButton.icon(key:const ValueKey('workspace-next-step'),onPressed:widget.busy?null:()=>_jump(_step+1), icon:const Icon(Icons.arrow_forward_rounded), label:Text(workspaceText(context,'Continue','পরবর্তী ধাপ'))),
      if (_step > 0) OutlinedButton.icon(key:const ValueKey('workspace-previous-step'),onPressed:widget.busy?null:()=>_jump(_step-1),icon:const Icon(Icons.arrow_back_rounded),label:Text(workspaceText(context,'Previous step','আগের ধাপ'))),
    ]);
  }
}

/// Live review of original text controllers, never a second source of data.
class WorkspaceReview extends StatelessWidget {
  const WorkspaceReview({super.key,required this.fields});
  final List<(WorkspaceWords, TextEditingController)> fields;
  @override Widget build(BuildContext context) => AnimatedBuilder(
    animation:Listenable.merge([for(final f in fields)f.$2]),
    builder:(context,_)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(final f in fields) WorkspaceFact(label:workspaceWords(context,f.$1),value:f.$2.text.trim().isEmpty?workspaceText(context,'Not entered','দেওয়া হয়নি'):f.$2.text.trim()),
      const Divider(),Text(workspaceText(context,'Check the information before submitting. Go back to edit.','জমা দেওয়ার আগে তথ্য যাচাই করুন। সংশোধনের জন্য আগের ধাপে যান।')),
    ]));
}
