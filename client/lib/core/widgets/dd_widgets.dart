import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/dd_colors.dart';

/// Crisp white surface card used everywhere in the app — the structured
/// document block elevated against the warm cream canvas.
class DDCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? DDColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? DDColors.border),
      ),
      child: child,
    );
    if (onTap == null) {
      return card;
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: card),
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
      padding: const EdgeInsets.only(bottom: 22),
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
                    style: const TextStyle(color: DDColors.textMuted, fontSize: 13),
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
            style: textStyle ??
                TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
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
                foregroundColor: DDColors.primary,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

/// Card showing one dashboard stat.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.bubbleColor,
    this.iconColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color bubbleColor;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 21, color: iconColor ?? DDColors.primaryDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: DDColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: DDColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
                    : Border.all(
                        color: DDColors.textMuted,
                        width: 1.4,
                      ),
              ),
              child: active
                  ? const Icon(Icons.check_rounded,
                      size: 12, color: Colors.white)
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
