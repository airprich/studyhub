import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/theme_presets.dart';
import 'ui_primitives.dart';

Future<bool> showStudyHubConfirmModal({
  required BuildContext context,
  required String title,
  required String description,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final tokens = StudyHubThemeScope.of(context).tokens;
  final settings = StudyHubThemeScope.of(context).settings;

  final res = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: Colors.black.withValues(alpha: 0.70),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, a1, a2) {
      return StudyHubThemeScope(
        tokens: tokens,
        settings: settings,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 384),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    border: Border.all(color: tokens.cardBorderColor),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: tokens.borderStrong,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: tokens.colorDangerSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: tokens.colorDangerBorder),
                            ),
                            alignment: Alignment.center,
                            child: Icon(LucideIcons.trash2, size: 16, color: tokens.colorDanger),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16 * tokens.textScale,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  description,
                                  style: TextStyle(
                                    fontSize: 12 * tokens.textScale,
                                    height: 1.45,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => Navigator.of(dialogCtx).pop(false),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(LucideIcons.x, size: 16, color: tokens.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: UiOutlineButton(
                              minHeight: 44,
                              onTap: () => Navigator.of(dialogCtx).pop(false),
                              child: Text(
                                cancelLabel,
                                style: TextStyle(
                                  fontSize: 14 * tokens.textScale,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.of(dialogCtx).pop(true),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 44),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE11D48),
                                  borderRadius: BorderRadius.circular(tokens.radiusControl),
                                ),
                                child: Text(
                                  confirmLabel,
                                  style: TextStyle(
                                    fontSize: 14 * tokens.textScale,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  return res ?? false;
}
