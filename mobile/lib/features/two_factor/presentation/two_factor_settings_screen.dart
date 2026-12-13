import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/connectivity_provider.dart';
import '../../../core/text/date_formats.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/context_extensions.dart';
import '../../../core/theme/tokens/anchor_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/notice.dart';
import '../../../core/widgets/shimmer.dart';
import '../../../l10n/l10n.dart';
import '../../notes/domain/note_dates.dart';
import '../domain/two_factor.dart';
import 'two_factor_status_provider.dart';

class TwoFactorSettingsScreen extends ConsumerWidget {
  const TwoFactorSettingsScreen({super.key});

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    TwoFactorTask task,
  ) async {
    await context.push<void>(AppRoutes.twoFactorFlow, extra: task);
    ref.invalidate(twoFactorStatusProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final density = context.density;
    final isOnline = ref.watch(isOnlineProvider);
    final status = ref.watch(twoFactorStatusProvider);
    final data = status.value;
    final isOff = data != null && !data.totp.isEnabled;

    return FormPage(
      title: l10n.twoFactorTitle,
      bottomBar: isOff && data.isAvailable
          ? AppButton(
              label: l10n.twoFactorSetUp,
              hasShadow: true,
              onPressed: isOnline
                  ? () => _start(context, ref, const SetUpTwoFactor())
                  : null,
            )
          : null,
      children: [
        Text(
          l10n.twoFactorHelp,
          style: AppTypography.secondary.copyWith(
            color: context.anchor.appMuted,
          ),
        ),
        SizedBox(height: density.space24),
        FormNotices(offlineText: l10n.twoFactorOffline),
        if (data == null && status.hasError)
          Notice(
            icon: LucideIcons.circleAlert,
            kind: NoticeKind.danger,
            text: l10n.twoFactorLoadFailed,
            action: AppButton(
              label: l10n.commonTryAgain,
              kind: AppButtonKind.secondary,
              size: AppButtonSize.small,
              isExpanded: false,
              onPressed: () => ref.invalidate(twoFactorStatusProvider),
            ),
          )
        else if (data == null)
          const _Loading()
        else if (!data.isAvailable)
          Notice(text: l10n.twoFactorUnavailable)
        else
          ..._rows(context, ref, data, isOnline),
      ],
    );
  }

  List<Widget> _rows(
    BuildContext context,
    WidgetRef ref,
    TwoFactorStatus data,
    bool isOnline,
  ) {
    final l10n = context.l10n;
    final density = context.density;
    final totp = data.totp;
    void start(TwoFactorTask task) => _start(context, ref, task);
    return [
      if (data.isRequired) ...[
        Notice(icon: LucideIcons.info, text: l10n.twoFactorRequiredNotice),
        SizedBox(height: density.space16),
      ],
      GroupedList(
        children: [
          GroupedListTile(
            icon: totp.isEnabled
                ? LucideIcons.shieldCheck
                : LucideIcons.smartphone,
            label: l10n.twoFactorApp,
            subtitle: totp.isEnabled ? _details(context, totp) : null,
            value: totp.isEnabled ? l10n.twoFactorOn : l10n.twoFactorOff,
          ),
          if (totp.isEnabled)
            GroupedListTile(
              icon: LucideIcons.keyRound,
              label: l10n.twoFactorRecoveryCodes,
              subtitle: l10n.twoFactorRecoveryCodesHelp,
              value: l10n.twoFactorRecoveryCodesLeft(
                totp.recoveryCodesRemaining,
                recoveryCodeCount,
              ),
              isValueWarning: totp.recoveryCodesRemaining <= fewRecoveryCodes,
            ),
        ],
      ),
      if (totp.isEnabled) ...[
        SizedBox(height: Section.gapOf(context)),
        GroupedList(
          children: [
            GroupedListTile(
              icon: LucideIcons.refreshCw,
              label: l10n.twoFactorReplace,
              showChevron: true,
              enabled: isOnline,
              onTap: () => start(const ReplaceAuthenticator()),
            ),
            GroupedListTile(
              icon: LucideIcons.listRestart,
              label: l10n.twoFactorNewCodes,
              showChevron: true,
              enabled: isOnline,
              onTap: () => start(const NewRecoveryCodes()),
            ),
            if (data.canTurnOff)
              GroupedListTile(
                icon: LucideIcons.shieldOff,
                label: l10n.twoFactorTurnOff,
                isDanger: true,
                showChevron: true,
                enabled: isOnline,
                onTap: () => start(const TurnOffTwoFactor()),
              ),
          ],
        ),
      ],
    ];
  }

  String _details(BuildContext context, TotpStatus totp) {
    final l10n = context.l10n;
    final locale = dateLocale;
    final turnedOn = totp.enabledAt == null
        ? ''
        : shortDate(totp.enabledAt!, locale);
    return l10n.twoFactorAppDetails(
      turnedOn,
      lastUsedLabel(totp, l10n, locale),
    );
  }
}

/// “Last used today”, “Last used yesterday”, “Last used Sep 22”.
String lastUsedLabel(TotpStatus totp, AppLocalizations l10n, String locale) {
  final lastUsed = totp.lastUsedAt;
  if (lastUsed == null) return l10n.twoFactorNeverUsed;
  return switch (daysFromToday(lastUsed, DateTime.now())) {
    0 => l10n.twoFactorLastUsedToday,
    -1 => l10n.twoFactorLastUsedYesterday,
    _ => l10n.twoFactorLastUsedOn(shortDate(lastUsed, locale)),
  };
}

/// “Sep 22”, or “Sep 22, 2025” in another year.
String shortDate(DateTime date, String locale) =>
    (date.year == DateTime.now().year
            ? DateFormat.MMMd(locale)
            : DateFormat.yMMMd(locale))
        .format(date);

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AnchorTokens.radius2xl),
      child: SizedBox(
        height: context.density.control,
        child: Shimmer(color: context.anchor.appSubtle),
      ),
    );
  }
}
