import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_weights.dart';
import '../src/rust/models.dart';

class IconPackDefinition {
  final String id;
  final String name;
  final String description;
  final Map<String, String> icons;

  const IconPackDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.icons,
  });
}

const List<IconPackDefinition> iconPacks = [
  IconPackDefinition(
    id: 'classic',
    name: 'Классика',
    description: 'Стандартные иконки',
    icons: {
      'home': 'home',
      'schedule': 'calendarDays',
      'games': 'gamepad2',
      'tools': 'calculator',
      'settings': 'settings',
    },
  ),
  IconPackDefinition(
    id: 'minimal',
    name: 'Минимал',
    description: 'Лёгкие контуры',
    icons: {
      'home': 'layoutGrid',
      'schedule': 'calendar',
      'games': 'joystick',
      'tools': 'bookOpen',
      'settings': 'sliders',
    },
  ),
  IconPackDefinition(
    id: 'academic',
    name: 'Учебный',
    description: 'Для школы и вуза',
    icons: {
      'home': 'compass',
      'schedule': 'calendarCheck',
      'games': 'trophy',
      'tools': 'graduationCap',
      'settings': 'settings2',
    },
  ),
  IconPackDefinition(
    id: 'vibrant',
    name: 'Яркий',
    description: 'Энергичный стиль',
    icons: {
      'home': 'rocket',
      'schedule': 'clock',
      'games': 'dices',
      'tools': 'atom',
      'settings': 'palette',
    },
  ),
];

const List<String> emojiIconChoices = [
  '🏠', '⭐', '🔥', '🚀', '✨', '🧠',
  '💬', '🤖', '📅', '🕒', '📝', '🎓',
  '📚', '🧮', '⚡', '🎮', '🏆', '🎯',
  '🎵', '🧪', '🎨', '⚙️', '💡', '💜',
];

IconData resolveLucideIcon(String name, String strokeWeight, bool isActive) {
  // Select weight variant from lucide_icons_flutter to match thin/regular/bold
  if (strokeWeight == 'thin' && !isActive) {
    return _thinIcons[name] ?? _regularIcons[name] ?? LucideIcons300.house;
  }
  if (strokeWeight == 'bold' || (strokeWeight == 'regular' && isActive)) {
    return _boldIcons[name] ?? _regularIcons[name] ?? LucideIcons500.house;
  }
  return _regularIcons[name] ?? LucideIcons.house;
}

const Map<String, IconData> _regularIcons = {
  'home': LucideIcons.house,
  'compass': LucideIcons.compass,
  'layoutGrid': LucideIcons.layoutGrid,
  'star': LucideIcons.star,
  'flame': LucideIcons.flame,
  'rocket': LucideIcons.rocket,
  'heart': LucideIcons.heart,
  'zap': LucideIcons.zap,
  'messageSquareText': LucideIcons.messageSquareText,
  'messageCircle': LucideIcons.messageCircle,
  'bot': LucideIcons.bot,
  'sparkles': LucideIcons.sparkles,
  'brain': LucideIcons.brain,
  'lightbulb': LucideIcons.lightbulb,
  'calendarDays': LucideIcons.calendarDays,
  'calendar': LucideIcons.calendar,
  'calendarCheck': LucideIcons.calendarCheck,
  'calendarRange': LucideIcons.calendarRange,
  'clock': LucideIcons.clock,
  'clipboardList': LucideIcons.clipboardList,
  'gamepad2': LucideIcons.gamepad2,
  'joystick': LucideIcons.joystick,
  'dices': LucideIcons.dices,
  'trophy': LucideIcons.trophy,
  'award': LucideIcons.award,
  'target': LucideIcons.target,
  'calculator': LucideIcons.calculator,
  'bookOpen': LucideIcons.bookOpen,
  'bookMarked': LucideIcons.bookMarked,
  'library': LucideIcons.libraryBig,
  'graduationCap': LucideIcons.graduationCap,
  'notebookPen': LucideIcons.notebookPen,
  'atom': LucideIcons.atom,
  'flaskConical': LucideIcons.flaskConical,
  'music': LucideIcons.music,
  'settings': LucideIcons.settings,
  'settings2': LucideIcons.settings2,
  'sliders': LucideIcons.slidersHorizontal,
  'cog': LucideIcons.cog,
  'palette': LucideIcons.palette,
};

const Map<String, IconData> _thinIcons = {
  'home': LucideIcons300.house,
  'compass': LucideIcons300.compass,
  'layoutGrid': LucideIcons300.layoutGrid,
  'star': LucideIcons300.star,
  'flame': LucideIcons300.flame,
  'rocket': LucideIcons300.rocket,
  'heart': LucideIcons300.heart,
  'zap': LucideIcons300.zap,
  'messageSquareText': LucideIcons300.messageSquareText,
  'messageCircle': LucideIcons300.messageCircle,
  'bot': LucideIcons300.bot,
  'sparkles': LucideIcons300.sparkles,
  'brain': LucideIcons300.brain,
  'lightbulb': LucideIcons300.lightbulb,
  'calendarDays': LucideIcons300.calendarDays,
  'calendar': LucideIcons300.calendar,
  'calendarCheck': LucideIcons300.calendarCheck,
  'calendarRange': LucideIcons300.calendarRange,
  'clock': LucideIcons300.clock,
  'clipboardList': LucideIcons300.clipboardList,
  'gamepad2': LucideIcons300.gamepad2,
  'joystick': LucideIcons300.joystick,
  'dices': LucideIcons300.dices,
  'trophy': LucideIcons300.trophy,
  'award': LucideIcons300.award,
  'target': LucideIcons300.target,
  'calculator': LucideIcons300.calculator,
  'bookOpen': LucideIcons300.bookOpen,
  'bookMarked': LucideIcons300.bookMarked,
  'library': LucideIcons300.libraryBig,
  'graduationCap': LucideIcons300.graduationCap,
  'notebookPen': LucideIcons300.notebookPen,
  'atom': LucideIcons300.atom,
  'flaskConical': LucideIcons300.flaskConical,
  'music': LucideIcons300.music,
  'settings': LucideIcons300.settings,
  'settings2': LucideIcons300.settings2,
  'sliders': LucideIcons300.slidersHorizontal,
  'cog': LucideIcons300.cog,
  'palette': LucideIcons300.palette,
};

const Map<String, IconData> _boldIcons = {
  'home': LucideIcons500.house,
  'compass': LucideIcons500.compass,
  'layoutGrid': LucideIcons500.layoutGrid,
  'star': LucideIcons500.star,
  'flame': LucideIcons500.flame,
  'rocket': LucideIcons500.rocket,
  'heart': LucideIcons500.heart,
  'zap': LucideIcons500.zap,
  'messageSquareText': LucideIcons500.messageSquareText,
  'messageCircle': LucideIcons500.messageCircle,
  'bot': LucideIcons500.bot,
  'sparkles': LucideIcons500.sparkles,
  'brain': LucideIcons500.brain,
  'lightbulb': LucideIcons500.lightbulb,
  'calendarDays': LucideIcons500.calendarDays,
  'calendar': LucideIcons500.calendar,
  'calendarCheck': LucideIcons500.calendarCheck,
  'calendarRange': LucideIcons500.calendarRange,
  'clock': LucideIcons500.clock,
  'clipboardList': LucideIcons500.clipboardList,
  'gamepad2': LucideIcons500.gamepad2,
  'joystick': LucideIcons500.joystick,
  'dices': LucideIcons500.dices,
  'trophy': LucideIcons500.trophy,
  'award': LucideIcons500.award,
  'target': LucideIcons500.target,
  'calculator': LucideIcons500.calculator,
  'bookOpen': LucideIcons500.bookOpen,
  'bookMarked': LucideIcons500.bookMarked,
  'library': LucideIcons500.libraryBig,
  'graduationCap': LucideIcons500.graduationCap,
  'notebookPen': LucideIcons500.notebookPen,
  'atom': LucideIcons500.atom,
  'flaskConical': LucideIcons500.flaskConical,
  'music': LucideIcons500.music,
  'settings': LucideIcons500.settings,
  'settings2': LucideIcons500.settings2,
  'sliders': LucideIcons500.slidersHorizontal,
  'cog': LucideIcons500.cog,
  'palette': LucideIcons500.palette,
};

Widget buildTabIcon({
  required String tabId,
  required AppSettings settings,
  required double size,
  required Color color,
  required bool isActive,
}) {
  final custom = settings.customTabIcons[tabId];
  if (custom != null) {
    switch (custom) {
      case CustomTabIcon_Image(:final dataUrl):
        final commaIdx = dataUrl.indexOf(',');
        if (commaIdx != -1) {
          try {
            final bytes = base64Decode(dataUrl.substring(commaIdx + 1));
            return ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            );
          } catch (_) {
            // fallback to pack icon
          }
        }
      case CustomTabIcon_Emoji(:final value):
        if (value.isNotEmpty) {
          return Text(
            value,
            style: TextStyle(fontSize: size >= 22 ? 20 : 18, height: 1.0),
          );
        }
      case CustomTabIcon_Lucide(:final name):
        if (_regularIcons.containsKey(name)) {
          return Icon(
            resolveLucideIcon(name, settings.iconStroke, isActive),
            size: size,
            color: color,
          );
        }
    }
  }

  final pack = iconPacks.firstWhere(
    (p) => p.id == settings.iconPack,
    orElse: () => iconPacks.first,
  );
  final iconKey = pack.icons[tabId] ?? 'home';
  return Icon(
    resolveLucideIcon(iconKey, settings.iconStroke, isActive),
    size: size,
    color: color,
  );
}
