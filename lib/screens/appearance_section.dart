import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../i18n/app_translations.dart';
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../utils/tab_icons.dart';
import '../widgets/ui_primitives.dart';

const List<(String, Color)> _accentPresets = [
  ('Фиолетовый', Color(0xFFDA6EFF)),
  ('Красный', Color(0xFFFF3B3B)),
  ('Изумруд', Color(0xFF10B981)),
  ('Синий', Color(0xFF3B82F6)),
  ('Янтарь', Color(0xFFF59E0B)),
  ('Голубой', Color(0xFF00D4FF)),
];

class AppearanceSection extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onUpdateSettings;

  const AppearanceSection({
    super.key,
    required this.settings,
    required this.onUpdateSettings,
  });

  @override
  State<AppearanceSection> createState() => _AppearanceSectionState();
}

class _AppearanceSectionState extends State<AppearanceSection> {
  String _subTab = 'themes';
  String _selectedIconTab = 'home';
  String _iconKindTab = 'lucide';

  AppSettings _copyWith({
    String? cardDensity,
    String? theme,
    String? themePreset,
    String? accentColor,
    String? fontChoice,
    String? textSize,
    String? radiusStyle,
    bool? animationsEnabled,
    bool? highContrast,
    String? bgMode,
    String? bgGradientId,
    String? bgImageDataUrl,
    int? bgBlur,
    int? bgDim,
    int? bgCardOpacity,
    String? cardBorderStyle,
    String? cardShadowStyle,
    String? barStyle,
    String? navMode,
    String? navIndicator,
    String? iconStroke,
    String? iconPack,
    Map<String, CustomTabIcon>? customTabIcons,
    String? customBgColor,
    String? customSurfaceColor,
    String? customTextPrimary,
    String? customTextSecondary,
  }) {
    final s = widget.settings;
    return AppSettings(
      cardDensity: cardDensity ?? s.cardDensity,
      theme: theme ?? s.theme,
      themePreset: themePreset ?? s.themePreset,
      accentColor: accentColor ?? s.accentColor,
      fontChoice: fontChoice ?? s.fontChoice,
      textSize: textSize ?? s.textSize,
      radiusStyle: radiusStyle ?? s.radiusStyle,
      animationsEnabled: animationsEnabled ?? s.animationsEnabled,
      highContrast: highContrast ?? s.highContrast,
      bgMode: bgMode ?? s.bgMode,
      bgGradientId: bgGradientId ?? s.bgGradientId,
      bgImageDataUrl: bgImageDataUrl ?? s.bgImageDataUrl,
      bgBlur: bgBlur ?? s.bgBlur,
      bgDim: bgDim ?? s.bgDim,
      bgCardOpacity: bgCardOpacity ?? s.bgCardOpacity,
      cardBorderStyle: cardBorderStyle ?? s.cardBorderStyle,
      cardShadowStyle: cardShadowStyle ?? s.cardShadowStyle,
      barStyle: barStyle ?? s.barStyle,
      navMode: navMode ?? s.navMode,
      navIndicator: navIndicator ?? s.navIndicator,
      iconStroke: iconStroke ?? s.iconStroke,
      iconPack: iconPack ?? s.iconPack,
      customTabIcons: customTabIcons ?? s.customTabIcons,
      customBgColor: customBgColor ?? s.customBgColor,
      customSurfaceColor: customSurfaceColor ?? s.customSurfaceColor,
      customTextPrimary: customTextPrimary ?? s.customTextPrimary,
      customTextSecondary: customTextSecondary ?? s.customTextSecondary,
      homeBlocks: s.homeBlocks,
      showClockSeconds: s.showClockSeconds,
      clockFormat: s.clockFormat,
      tutorModeEnabled: s.tutorModeEnabled,
      language: s.language,
      bellStartTime: s.bellStartTime,
      lessonDurationMin: s.lessonDurationMin,
      breakDurationMin: s.breakDurationMin,
      longBreakDurationMin: s.longBreakDurationMin,
      longBreakAfterLesson: s.longBreakAfterLesson,
      lessonsPerDay: s.lessonsPerDay,
      notifyBeforeBellMin: s.notifyBeforeBellMin,
      soundVolume: s.soundVolume,
      appTitle: s.appTitle,
      nickname: s.nickname,
    );
  }

  String _colorToHex(Color c) {
    final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;

    final subTabs = [
      ('themes', tr(lang, 'appSubThemes')),
      ('background', tr(lang, 'appSubBackground')),
      ('cards', tr(lang, 'appSubCards')),
      ('bars', tr(lang, 'appSubBars')),
      ('icons', tr(lang, 'appSubIcons')),
      ('colors', tr(lang, 'appSubColors')),
      ('text', tr(lang, 'appSubText')),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiInset(
          padding: const EdgeInsets.all(4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: subTabs.map((t) {
                final active = _subTab == t.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _subTab = t.$1),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: active
                          ? BoxDecoration(
                              color: tokens.accent,
                              borderRadius: BorderRadius.circular(tokens.radiusControl),
                            )
                          : null,
                      child: Text(
                        t.$2,
                        style: TextStyle(
                          fontSize: 12 * tokens.textScale,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active ? tokens.accentFg : tokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_subTab == 'themes') _buildThemesTab(tokens),
        if (_subTab == 'background') _buildBackgroundTab(tokens),
        if (_subTab == 'cards') _buildCardsTab(tokens),
        if (_subTab == 'bars') _buildBarsTab(tokens),
        if (_subTab == 'icons') _buildIconsTab(tokens, lang),
        if (_subTab == 'colors') _buildColorsTab(tokens),
        if (_subTab == 'text') _buildTextTab(tokens),
      ],
    );
  }

  Widget _buildThemesTab(ResolvedThemeTokens tokens) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 64,
      ),
      itemCount: themePresets.length,
      itemBuilder: (_, idx) {
        final p = themePresets[idx];
        final active = widget.settings.themePreset == p.id;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            widget.onUpdateSettings(
              _copyWith(
                themePreset: p.id,
                theme: p.baseTheme,
                accentColor: _colorToHex(p.accent),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: Border.all(
                color: active ? tokens.accent : p.borderStrong,
                width: active ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: p.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13 * tokens.textScale,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (active) Icon(LucideIcons.check, size: 15, color: p.accent),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBackgroundTab(ResolvedThemeTokens tokens) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ('solid', 'Сплошной'),
            ('gradient', 'Градиент'),
            ('image', 'Фото'),
          ].map((m) {
            final sel = s.bgMode == m.$1;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onUpdateSettings(_copyWith(bgMode: m.$1)),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? tokens.accent : tokens.bgInset,
                      borderRadius: BorderRadius.circular(tokens.radiusControl),
                    ),
                    child: Text(
                      m.$2,
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: sel ? tokens.accentFg : tokens.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (s.bgMode == 'gradient')
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 56,
            ),
            itemCount: bgGradients.length,
            itemBuilder: (_, idx) {
              final g = bgGradients[idx];
              final active = s.bgGradientId == g.id;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onUpdateSettings(_copyWith(bgGradientId: g.id)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: g.gradient,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                    border: Border.all(
                      color: active ? tokens.accent : tokens.borderStrong,
                      width: active ? 2 : 1,
                    ),
                  ),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    g.name,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: g.isLight ? const Color(0xFF111318) : Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
        if (s.bgMode == 'image') ...[
          UiAccentButton(
            minHeight: 44,
            onTap: () async {
              final picker = ImagePicker();
              final file = await picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: 1440,
                imageQuality: 80,
              );
              if (file == null) return;
              final bytes = await file.readAsBytes();
              final b64 = base64Encode(bytes);
              widget.onUpdateSettings(
                _copyWith(bgMode: 'image', bgImageDataUrl: 'data:image/jpeg;base64,$b64'),
              );
            },
            child: const Text('Выбрать фото обоев'),
          ),
          if (s.bgImageDataUrl.isNotEmpty) ...[
            const SizedBox(height: 8),
            UiOutlineButton(
              minHeight: 40,
              onTap: () => widget.onUpdateSettings(_copyWith(bgMode: 'solid', bgImageDataUrl: '')),
              child: Text('Убрать обои', style: TextStyle(color: tokens.colorDanger)),
            ),
          ],
        ],
        if (s.bgMode == 'gradient' || (s.bgMode == 'image' && s.bgImageDataUrl.isNotEmpty)) ...[
          const SizedBox(height: 12),
          _SliderRow(
            label: 'Размытие: ${s.bgBlur} px',
            value: s.bgBlur.toDouble(),
            min: 0,
            max: 20,
            onChanged: (v) => widget.onUpdateSettings(_copyWith(bgBlur: v.round())),
          ),
          _SliderRow(
            label: 'Затемнение: ${s.bgDim}%',
            value: s.bgDim.toDouble(),
            min: 0,
            max: 85,
            onChanged: (v) => widget.onUpdateSettings(_copyWith(bgDim: v.round())),
          ),
          _SliderRow(
            label: 'Прозрачность карточек: ${s.bgCardOpacity}%',
            value: s.bgCardOpacity.toDouble(),
            min: 35,
            max: 100,
            onChanged: (v) => widget.onUpdateSettings(_copyWith(bgCardOpacity: v.round())),
          ),
        ],
      ],
    );
  }

  Widget _buildCardsTab(ResolvedThemeTokens tokens) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionGroup(
          title: 'Плотность',
          options: const [('compact', 'Компакт'), ('normal', 'Обычная'), ('spacious', 'Просторная')],
          selected: s.cardDensity,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(cardDensity: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Скругление',
          options: const [('sharp', 'Чёткое'), ('medium', 'Среднее'), ('round', 'Круглое')],
          selected: s.radiusStyle,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(radiusStyle: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Рамка карточек',
          options: const [
            ('none', 'Нет'),
            ('subtle', 'Тонкая'),
            ('strong', 'Чёткая'),
            ('accent', 'Акцент'),
          ],
          selected: s.cardBorderStyle,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(cardBorderStyle: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Тень карточек',
          options: const [
            ('flat', 'Плоская'),
            ('soft', 'Мягкая'),
            ('deep', 'Глубокая'),
            ('glow', 'Свечение'),
          ],
          selected: s.cardShadowStyle,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(cardShadowStyle: v)),
        ),
      ],
    );
  }

  Widget _buildBarsTab(ResolvedThemeTokens tokens) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionGroup(
          title: 'Стиль шапки и панели',
          options: const [('glass', 'Стекло'), ('solid', 'Сплошной'), ('borderless', 'Без рамок')],
          selected: s.barStyle,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(barStyle: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Подписи навигации',
          options: const [('icons-labels', 'Иконки + текст'), ('icons-only', 'Только иконки')],
          selected: s.navMode,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(navMode: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Индикатор вкладки',
          options: const [('bar', 'Полоска'), ('pill', 'Капсула'), ('dot', 'Точка'), ('none', 'Нет')],
          selected: s.navIndicator,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(navIndicator: v)),
        ),
      ],
    );
  }

  Widget _buildIconsTab(ResolvedThemeTokens tokens, String lang) {
    final s = widget.settings;
    const tabs = ['home', 'schedule', 'games', 'tools', 'settings'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionGroup(
          title: 'Набор иконок',
          options: [for (final p in iconPacks) (p.id, p.name)],
          selected: s.iconPack,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(iconPack: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Толщина линий',
          options: const [('thin', 'Тонкие'), ('regular', 'Обычные'), ('bold', 'Жирные')],
          selected: s.iconStroke,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(iconStroke: v)),
        ),
        const SizedBox(height: 12),
        Text(
          'Свои иконки вкладок',
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 6),
        Row(
          children: tabs.map((tId) {
            final sel = _selectedIconTab == tId;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _selectedIconTab = tId),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? tokens.accentSoft : tokens.bgInset,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                    border: Border.all(color: sel ? tokens.accent : tokens.borderSubtle),
                  ),
                  alignment: Alignment.center,
                  child: buildTabIcon(
                    tabId: tId,
                    settings: s,
                    size: 18,
                    color: sel ? tokens.accentText : tokens.textSecondary,
                    isActive: sel,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ('lucide', 'Иконки'),
            ('emoji', 'Эмодзи'),
          ].map((k) {
            final sel = _iconKindTab == k.$1;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _iconKindTab = k.$1),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? tokens.accent : tokens.bgInset,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                  ),
                  child: Text(
                    k.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? tokens.accentFg : tokens.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        if (_iconKindTab == 'emoji')
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: emojiIconChoices.map((e) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final next = Map<String, CustomTabIcon>.from(s.customTabIcons);
                  next[_selectedIconTab] = CustomTabIcon.emoji(value: e);
                  widget.onUpdateSettings(_copyWith(customTabIcons: next));
                },
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.bgInset,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Text(e, style: const TextStyle(fontSize: 18)),
                ),
              );
            }).toList(),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: ['home', 'compass', 'star', 'rocket', 'calendarDays', 'gamepad2', 'calculator', 'settings', 'sparkles', 'flame', 'heart', 'brain']
                .map((iconName) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final next = Map<String, CustomTabIcon>.from(s.customTabIcons);
                  next[_selectedIconTab] = CustomTabIcon.lucide(name: iconName);
                  widget.onUpdateSettings(_copyWith(customTabIcons: next));
                },
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.bgInset,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Icon(
                    resolveLucideIcon(iconName, s.iconStroke, false),
                    size: 18,
                    color: tokens.textPrimary,
                  ),
                ),
              );
            }).toList(),
          ),
        if (s.customTabIcons.containsKey(_selectedIconTab)) ...[
          const SizedBox(height: 8),
          UiOutlineButton(
            minHeight: 38,
            onTap: () {
              final next = Map<String, CustomTabIcon>.from(s.customTabIcons);
              next.remove(_selectedIconTab);
              widget.onUpdateSettings(_copyWith(customTabIcons: next));
            },
            child: Text(
              'Сбросить иконку (${getTabLabel(_selectedIconTab, lang)})',
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildColorsTab(ResolvedThemeTokens tokens) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Акцентный цвет',
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _accentPresets.map((p) {
            final hex = _colorToHex(p.$2);
            final sel = s.accentColor.toUpperCase() == hex;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onUpdateSettings(_copyWith(accentColor: hex)),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.$2,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: sel ? Colors.white : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                alignment: Alignment.center,
                child: sel
                    ? Icon(LucideIcons.check, size: 18, color: getContrastForeground(p.$2))
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTextTab(ResolvedThemeTokens tokens) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionGroup(
          title: 'Шрифт',
          options: const [('sans', 'Стандарт'), ('mono', 'Моно'), ('rounded', 'Округлый')],
          selected: s.fontChoice,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(fontChoice: v)),
        ),
        const SizedBox(height: 10),
        _OptionGroup(
          title: 'Размер текста',
          options: const [('small', 'Мелкий'), ('normal', 'Обычный'), ('large', 'Крупный')],
          selected: s.textSize,
          onSelect: (v) => widget.onUpdateSettings(_copyWith(textSize: v)),
        ),
        const SizedBox(height: 12),
        _SwitchRow(
          label: 'Анимации интерфейса',
          checked: s.animationsEnabled,
          onTap: () => widget.onUpdateSettings(_copyWith(animationsEnabled: !s.animationsEnabled)),
        ),
        const SizedBox(height: 8),
        _SwitchRow(
          label: 'Высокий контраст',
          checked: s.highContrast,
          onTap: () => widget.onUpdateSettings(_copyWith(highContrast: !s.highContrast)),
        ),
      ],
    );
  }
}

class _OptionGroup extends StatelessWidget {
  final String title;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelect;

  const _OptionGroup({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary)),
        const SizedBox(height: 6),
        UiInset(
          padding: const EdgeInsets.all(3),
          child: Row(
            children: options.map((o) {
              final active = selected == o.$1;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(o.$1),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    alignment: Alignment.center,
                    decoration: active
                        ? BoxDecoration(
                            color: tokens.accent,
                            borderRadius: BorderRadius.circular(tokens.radiusControl),
                          )
                        : null,
                    child: Text(
                      o.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5 * tokens.textScale,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? tokens.accentFg : tokens.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary)),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: tokens.accent,
          inactiveColor: tokens.bgElevated,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final bool checked;
  final VoidCallback onTap;

  const _SwitchRow({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return UiInset(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13 * tokens.textScale, color: tokens.textPrimary),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 48,
              height: 28,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: checked ? tokens.accent : tokens.bgElevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: checked ? Colors.transparent : tokens.borderStrong),
              ),
              alignment: checked ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
