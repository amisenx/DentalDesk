import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/dd_colors.dart';
import '../utils/fa.dart';

/// Page inset shared by every main screen. Directional, so the RTL
/// shell keeps the same gap on both sides of the content.
abstract final class DDInsets {
  static const page = EdgeInsetsDirectional.fromSTEB(24, 20, 24, 24);
}

/// Crisp white surface card used everywhere in the app — the structured
/// document block elevated against the warm cream canvas.
class DDCard extends StatefulWidget {
  const DDCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
    this.radius = 10,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  State<DDCard> createState() => _DDCardState();
}

class _DDCardState extends State<DDCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.color ?? DDColors.surface,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
          color: interactive && _hovered
              ? DDColors.primary.withValues(alpha: 0.55)
              : (widget.borderColor ?? DDColors.border),
        ),
        boxShadow: DDColors.cardShadow,
      ),
      child: widget.child,
    );
    if (!interactive) {
      return card;
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(onTap: widget.onTap, child: card),
    );
  }
}

/// The desktop toolbar shared by every main page.
///
/// Physical layout, independent of RTL: actions on the left (the last
/// child is the primary action, so it is the leftmost), the clinic date
/// in the center, and the section title on the right.
class DDToolbar extends StatelessWidget {
  const DDToolbar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: DDColors.toolbar,
        border: Border(bottom: BorderSide(color: DDColors.toolbarBorder)),
      ),
      child: Row(
        textDirection: TextDirection.ltr,
        children: [
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: _actions()),
          ),
          _date(),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: _title()),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    return Row(
      textDirection: TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = actions.length - 1; i >= 0; i--) ...[
          if (i < actions.length - 1) const SizedBox(width: 8),
          actions[i],
        ],
      ],
    );
  }

  Widget _date() {
    return Row(
      textDirection: TextDirection.rtl,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.calendar_today_rounded,
          size: 14,
          color: DDColors.textMuted,
        ),
        const SizedBox(width: 6),
        Text(
          faDateLong(DateTime.now()),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: DDColors.text,
          ),
        ),
      ],
    );
  }

  Widget _title() {
    return Row(
      textDirection: TextDirection.rtl,
      children: [
        Flexible(
          flex: 0,
          fit: FlexFit.loose,
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: DDColors.text,
              ),
            ),
          ),
        ),
        if (subtitle != null)
          Flexible(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: DDColors.textMuted,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Square icon button used for toolbar commands such as refresh.
class DDIconButton extends StatelessWidget {
  const DDIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: DDColors.surface,
        foregroundColor: DDColors.text,
        disabledBackgroundColor: DDColors.surfaceLavender,
        side: const BorderSide(color: DDColors.border),
        fixedSize: const Size(34, 34),
        minimumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

/// Subpage bar. Matches the shell toolbar: toolbar fill, hairline, 52px.
class DDAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DDAppBar({super.key, required this.title});

  final Widget title;

  @override
  Size get preferredSize => const Size.fromHeight(53);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 52,
      backgroundColor: DDColors.toolbar,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: title,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: SizedBox(
          height: 1,
          child: ColoredBox(color: DDColors.toolbarBorder),
        ),
      ),
    );
  }
}

/// Page title row: big headline on the start side, actions on the other.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: DDColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Circular bubble with the patient's initials.
class AvatarBubble extends StatelessWidget {
  const AvatarBubble({
    super.key,
    required this.name,
    this.size = 46,
    this.color,
    this.foreground,
  });

  final String name;
  final double size;
  final Color? color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${_safe(parts[0])}${_safe(parts[1])}'
        : (parts.isEmpty || parts[0].isEmpty ? '؟' : _safe(parts[0]));
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? DDColors.surfaceLavender,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: foreground ?? DDColors.primaryDark,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.32,
        ),
      ),
    );
  }

  String _safe(String s) => s.isEmpty ? '' : s.substring(0, 1);
}

/// Colored label chip. Used for statuses, record numbers, flags…
class DDChip extends StatelessWidget {
  const DDChip({
    super.key,
    required this.label,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.textStyle,
  });

  final String label;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;
  final EdgeInsetsGeometry padding;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final fg = foregroundColor ?? DDColors.text;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? DDColors.primarySoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style:
                textStyle ??
                TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Friendly empty/error state.
class DDEmptyState extends StatelessWidget {
  const DDEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.bubbleColor,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? bubbleColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bubbleColor ?? DDColors.surfaceLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: DDColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: DDColors.textMuted, fontSize: 13.5),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: DDColors.primarySoft,
                foregroundColor: DDColors.primaryDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card showing one dashboard stat. The label sits above the value so
/// the number is read as the answer to a question, not as a headline.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.bubbleColor,
    this.iconColor,
    this.detail,
    this.detailColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color bubbleColor;
  final Color? iconColor;
  final String? detail;
  final Color? detailColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: iconColor ?? DDColors.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: DDColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: DDColors.text,
                  height: 1.25,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Text(
                detail ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: detail == null
                      ? Colors.transparent
                      : (detailColor ?? DDColors.textMuted),
                  height: 1.35,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays stat cards out in a row that wraps to two columns, then one.
class DDMetricGrid extends StatelessWidget {
  const DDMetricGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1040
            ? 4
            : constraints.maxWidth >= 640
            ? 2
            : 1;
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += columns) {
          final end = i + columns > children.length
              ? children.length
              : i + columns;
          final slice = children.sublist(i, end);
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var j = 0; j < slice.length; j++) ...[
                  if (j > 0) const SizedBox(width: 16),
                  Expanded(child: slice[j]),
                ],
              ],
            ),
          );
        }
        return Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              rows[i],
            ],
          ],
        );
      },
    );
  }
}

/// Sentence describing this month against the previous one.
String monthChangeLabel({
  required num current,
  required num previous,
  required bool money,
}) {
  final diff = current - previous;
  if (diff == 0) return S.sameAsLastMonth;
  final shown = money ? faMoney(diff.abs()) : faNumber(diff.abs());
  final word = diff > 0 ? S.moreThanLastMonth : S.lessThanLastMonth;
  return '$shown $word';
}

/// Green when the change is the desirable direction.
Color monthChangeColor({
  required num current,
  required num previous,
  bool higherIsBetter = true,
}) {
  final diff = current - previous;
  if (diff == 0) return DDColors.textMuted;
  final good = higherIsBetter ? diff > 0 : diff < 0;
  return good ? DDColors.success : DDColors.error;
}

/// Small label above a form field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, right: 2),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: DDColors.text,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: DDColors.error),
              ),
          ],
        ),
      ),
    );
  }
}

/// The signature building block of form and detail views: a crisp white
/// card topped with a muted apricot banner header — the structure of
/// a printed clinical form section.
///
/// The banner corners follow the card radius; body content sits on the
/// white block with generous padding.
class DDFormSection extends StatelessWidget {
  const DDFormSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.icon,
    this.padding = const EdgeInsets.all(18),
  });

  /// Banner title — bold white on apricot.
  final String title;

  /// Optional widget on the far side of the banner (a count, a toggle…).
  final Widget? trailing;

  /// Optional leading banner icon.
  final IconData? icon;

  /// The section body.
  final Widget child;

  /// Padding around the section body.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: DDColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DDColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Apricot banner header strip.
          Container(
            color: DDColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (trailing != null)
                  DefaultTextStyle(
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    child: trailing!,
                  ),
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Toggle chip for boolean medical/clinical flags.
///
/// Renders the app's document-style checkbox: a small rounded box that
/// fills with the muted status tone and gains a white check when active.
class FlagChip extends StatelessWidget {
  const FlagChip({
    super.key,
    required this.label,
    required this.value,
    this.onChanged,
  });

  final String label;
  final bool? value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value ?? false;
    return GestureDetector(
      onTap: onChanged == null
          ? null
          : () {
              final next = value == true ? false : true;
              onChanged!(next);
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: active ? DDColors.mint : DDColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? DDColors.success : DDColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: active ? DDColors.success : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: active
                    ? null
                    : Border.all(color: DDColors.textMuted, width: 1.4),
              ),
              child: active
                  ? const Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? DDColors.success : DDColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading / error body for pages backed by a Future.
class ApiBody<T> extends StatelessWidget {
  const ApiBody({
    super.key,
    required this.future,
    required this.builder,
    this.onRetry,
    this.emptyIcon,
    this.emptyMessage,
    this.isEmpty,
  });

  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  final VoidCallback? onRetry;
  final IconData? emptyIcon;
  final String? emptyMessage;
  final bool Function(T)? isEmpty;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2.4),
          );
        }
        if (snapshot.hasError) {
          return DDEmptyState(
            icon: Icons.cloud_off_rounded,
            message: snapshot.error.toString(),
            actionLabel: onRetry != null ? S.retry : null,
            onAction: onRetry,
          );
        }
        final data = snapshot.data as T;
        if (isEmpty != null && isEmpty!(data)) {
          return DDEmptyState(
            icon: emptyIcon ?? Icons.inbox_rounded,
            message: emptyMessage ?? '',
          );
        }
        return builder(context, data);
      },
    );
  }
}
