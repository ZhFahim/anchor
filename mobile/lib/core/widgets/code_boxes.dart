import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../text_menu/text_menu_builder.dart';
import '../theme/app_typography.dart';
import '../theme/context_extensions.dart';
import '../theme/tokens/anchor_tokens.dart';
import 'app_text_magnifier.dart';
import 'bottom_bar_frame.dart';
import 'grouped_list.dart';
import 'pressable.dart';

/// The digits of a code in a row of boxes, typed into one text field that
/// shows nothing itself.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.semanticLabel,
    this.length = 6,
    this.enabled = true,
    this.autofocus = false,
    this.hasError = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  final String semanticLabel;

  final int length;
  final bool enabled;

  final bool autofocus;
  final bool hasError;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    final fill = GroupedList.fillOf(context);
    return SizedBox(
      height: context.density.control,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([controller, focusNode]),
              builder: (context, _) {
                final digits = controller.text;
                final active = enabled && focusNode.hasFocus
                    ? digits.length
                    : -1;
                return Row(
                  spacing: AnchorTokens.space8,
                  children: [
                    for (var index = 0; index < length; index++)
                      Expanded(
                        child: Opacity(
                          opacity: enabled ? 1 : DisabledOpacity.button,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: enabled
                                  ? fill
                                  : colors.appText.withValues(alpha: 0.04),
                              border: hasError
                                  ? Border.all(
                                      color: colors.statusDanger,
                                      width: 2,
                                    )
                                  : index == active
                                  ? Border.all(
                                      color: colors.accentStrong,
                                      width: 2,
                                    )
                                  : Border.all(color: colors.appFieldLine),
                              borderRadius: BorderRadius.circular(
                                AnchorTokens.radius2xl,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                index < digits.length ? digits[index] : '',
                                style: AppTypography.sheetTitle.copyWith(
                                  color: colors.appText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: semanticLabel,
              // A long press offers Paste; what it selects stays unseen.
              child: TextSelectionTheme(
                data: const TextSelectionThemeData(
                  selectionColor: Colors.transparent,
                  selectionHandleColor: Colors.transparent,
                ),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  autofocus: autofocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  autocorrect: false,
                  enableSuggestions: false,
                  showCursor: false,
                  // A tap keeps typing at the end, behind the last digit shown.
                  onTap: () => controller.selection = TextSelection.collapsed(
                    offset: controller.text.length,
                  ),
                  maxLength: length,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: Colors.transparent),
                  cursorColor: Colors.transparent,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                    fillColor: Colors.transparent,
                  ),
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  contextMenuBuilder: textMenuBuilder,
                  magnifierConfiguration: AppTextMagnifier.configuration,
                  // The hidden text is one line at the top of the boxes.
                  scrollPadding: const EdgeInsets.all(AnchorTokens.space24)
                      .copyWith(
                        bottom:
                            AnchorTokens.space24 +
                            BottomBarInset.of(context) +
                            context.density.control,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
