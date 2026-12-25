use crate::games::GamesRecords;
use crate::models::{AppSettings, BellSlot, CustomTabIcon, ServerConfig, WeeklySchedule, WeeklyTutorSchedule};
use crate::pomodoro::PomodoroStateData;
use crate::schedule::{default_bells, default_schedule};
use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

static DATA_DIR: Mutex<Option<PathBuf>> = Mutex::new(None);

pub const VALID_TABS: &[&str] = &["home", "schedule", "games", "tools", "settings"];
pub const VALID_LANGUAGES: &[&str] = &["ru", "en", "kk", "uk"];
pub const VALID_BG_MODES: &[&str] = &["solid", "gradient", "image"];
pub const VALID_GRADIENTS: &[&str] = &[
    "midnight", "cyber-grid", "crimson", "aurora", "sunset-glow", "forest", "pearl", "peach",
];
pub const VALID_BORDER_STYLES: &[&str] = &["none", "subtle", "strong", "accent"];
pub const VALID_SHADOW_STYLES: &[&str] = &["flat", "soft", "deep", "glow"];
pub const VALID_BAR_STYLES: &[&str] = &["glass", "solid", "borderless"];
pub const VALID_NAV_MODES: &[&str] = &["icons-labels", "icons-only"];
pub const VALID_NAV_INDICATORS: &[&str] = &["bar", "pill", "dot", "none"];
pub const VALID_ICON_STROKES: &[&str] = &["thin", "regular", "bold"];
pub const VALID_ICON_PACKS: &[&str] = &["classic", "minimal", "academic", "vibrant"];

pub fn preset_base_theme(preset: &str) -> Option<&'static str> {
    match preset {
        "amoled" => Some("amoled"),
        "dark" | "cyber" | "neon" | "ocean" | "sunset" | "emerald" | "graphite" => Some("dark"),
        "light" | "pastel" => Some("light"),
        _ => None,
    }
}

pub fn is_valid_hex_color(value: &str) -> bool {
    let v = value.trim();
    v.len() == 7 && v.starts_with('#') && v[1..].chars().all(|c| c.is_ascii_hexdigit())
}

pub fn set_data_dir(path: PathBuf) -> Result<(), String> {
    fs::create_dir_all(&path).map_err(|e| format!("Failed to create data dir: {e}"))?;
    let mut guard = DATA_DIR
        .lock()
        .map_err(|_| "DATA_DIR lock poisoned".to_string())?;
    *guard = Some(path);
    Ok(())
}

pub fn get_data_dir() -> Result<PathBuf, String> {
    let guard = DATA_DIR
        .lock()
        .map_err(|_| "DATA_DIR lock poisoned".to_string())?;
    guard
        .clone()
        .ok_or_else(|| "Data directory is not initialized".to_string())
}

fn read_json_or<T: serde::de::DeserializeOwned>(path: &Path, fallback: impl FnOnce() -> T) -> T {
    match fs::read_to_string(path) {
        Ok(content) => serde_json::from_str(&content).unwrap_or_else(|_| fallback()),
        Err(_) => fallback(),
    }
}

fn write_json_atomic<T: serde::Serialize>(path: &Path, value: &T) -> Result<(), String> {
    let json = serde_json::to_string_pretty(value)
        .map_err(|e| format!("Serialization error: {e}"))?;
    let tmp = path.with_extension("tmp");
    fs::write(&tmp, json).map_err(|e| format!("Write temp error: {e}"))?;
    fs::rename(&tmp, path).map_err(|e| format!("Rename error: {e}"))?;
    Ok(())
}

pub fn normalize_settings(mut s: AppSettings) -> AppSettings {
    let defaults = AppSettings::default();

    if let Some(base) = preset_base_theme(&s.theme_preset) {
        s.theme = base.to_string();
    } else if let Some(base) = preset_base_theme(&s.theme) {
        s.theme_preset = s.theme.clone();
        s.theme = base.to_string();
    } else {
        s.theme_preset = defaults.theme_preset.clone();
        s.theme = defaults.theme.clone();
    }

    if !VALID_BG_MODES.contains(&s.bg_mode.as_str()) {
        s.bg_mode = defaults.bg_mode;
    }
    if !VALID_GRADIENTS.contains(&s.bg_gradient_id.as_str()) {
        s.bg_gradient_id = defaults.bg_gradient_id;
    }
    if !s.bg_image_data_url.starts_with("data:image/") {
        s.bg_image_data_url.clear();
    }
    s.bg_blur = s.bg_blur.clamp(0, 20);
    s.bg_dim = s.bg_dim.clamp(0, 85);
    s.bg_card_opacity = s.bg_card_opacity.clamp(35, 100);

    if !VALID_BORDER_STYLES.contains(&s.card_border_style.as_str()) {
        s.card_border_style = defaults.card_border_style;
    }
    if !VALID_SHADOW_STYLES.contains(&s.card_shadow_style.as_str()) {
        s.card_shadow_style = defaults.card_shadow_style;
    }
    if !VALID_BAR_STYLES.contains(&s.bar_style.as_str()) {
        s.bar_style = defaults.bar_style;
    }
    if !VALID_NAV_MODES.contains(&s.nav_mode.as_str()) {
        s.nav_mode = defaults.nav_mode;
    }
    if !VALID_NAV_INDICATORS.contains(&s.nav_indicator.as_str()) {
        s.nav_indicator = defaults.nav_indicator;
    }
    if !VALID_ICON_STROKES.contains(&s.icon_stroke.as_str()) {
        s.icon_stroke = defaults.icon_stroke;
    }
    if !VALID_ICON_PACKS.contains(&s.icon_pack.as_str()) {
        s.icon_pack = defaults.icon_pack;
    }

    let mut clean_icons: HashMap<String, CustomTabIcon> = HashMap::new();
    for (tab_id, icon) in s.custom_tab_icons.into_iter() {
        if !VALID_TABS.contains(&tab_id.as_str()) {
            continue;
        }
        match icon {
            CustomTabIcon::Lucide { name } if !name.is_empty() => {
                clean_icons.insert(tab_id, CustomTabIcon::Lucide { name });
            }
            CustomTabIcon::Emoji { value } if !value.trim().is_empty() => {
                let truncated: String = value.trim().chars().take(8).collect();
                clean_icons.insert(tab_id, CustomTabIcon::Emoji { value: truncated });
            }
            CustomTabIcon::Image { data_url } if data_url.starts_with("data:image/") => {
                clean_icons.insert(tab_id, CustomTabIcon::Image { data_url });
            }
            _ => {}
        }
    }
    s.custom_tab_icons = clean_icons;

    if !is_valid_hex_color(&s.custom_bg_color) {
        s.custom_bg_color.clear();
    }
    if !is_valid_hex_color(&s.custom_surface_color) {
        s.custom_surface_color.clear();
    }
    if !is_valid_hex_color(&s.custom_text_primary) {
        s.custom_text_primary.clear();
    }
    if !is_valid_hex_color(&s.custom_text_secondary) {
        s.custom_text_secondary.clear();
    }
    if !is_valid_hex_color(&s.accent_color) {
        s.accent_color = defaults.accent_color;
    }
    if !VALID_LANGUAGES.contains(&s.language.as_str()) {
        s.language = defaults.language;
    }
    s.sound_volume = if s.sound_volume.is_nan() {
        defaults.sound_volume
    } else {
        s.sound_volume.clamp(0.0, 1.0)
    };
    s.notify_before_bell_min = s.notify_before_bell_min.clamp(0, 15);
    s.lesson_duration_min = s.lesson_duration_min.clamp(20, 90);
    s.break_duration_min = s.break_duration_min.clamp(5, 30);
    s.long_break_duration_min = s.long_break_duration_min.clamp(5, 45);
    s.long_break_after_lesson = s.long_break_after_lesson.clamp(1, 10);
    s.lessons_per_day = s.lessons_per_day.clamp(1, 12);

    s
}

pub fn load_settings_from(dir: &Path) -> AppSettings {
    let path = dir.join("studyhub_settings_v1.json");
    normalize_settings(read_json_or(&path, AppSettings::default))
}

pub fn save_settings_to(dir: &Path, settings: AppSettings) -> Result<AppSettings, String> {
    let normalized = normalize_settings(settings);
    write_json_atomic(&dir.join("studyhub_settings_v1.json"), &normalized)?;
    Ok(normalized)
}

pub fn load_active_tab_from(dir: &Path) -> String {
    match fs::read_to_string(dir.join("studyhub_active_tab_v2.txt")) {
        Ok(val) if VALID_TABS.contains(&val.trim()) => val.trim().to_string(),
        _ => "home".to_string(),
    }
}

pub fn save_active_tab_to(dir: &Path, tab_id: &str) -> Result<String, String> {
    let normalized = if VALID_TABS.contains(&tab_id) {
        tab_id.to_string()
    } else {
        "home".to_string()
    };
    fs::write(dir.join("studyhub_active_tab_v2.txt"), &normalized)
        .map_err(|e| format!("Failed to save active tab: {e}"))?;
    Ok(normalized)
}

pub fn load_server_config_from(dir: &Path) -> ServerConfig {
    read_json_or(&dir.join("studyhub_server_config_v1.json"), ServerConfig::default)
}

pub fn save_server_config_to(dir: &Path, config: ServerConfig) -> Result<ServerConfig, String> {
    let cleaned = ServerConfig {
        base_url: config.base_url.trim().trim_end_matches('/').to_string(),
        client_token: config.client_token.trim().to_string(),
    };
    write_json_atomic(&dir.join("studyhub_server_config_v1.json"), &cleaned)?;
    Ok(cleaned)
}

pub fn load_schedule_from(dir: &Path) -> WeeklySchedule {
    read_json_or(&dir.join("studyhub_schedule_v1.json"), default_schedule)
}

pub fn save_schedule_to(dir: &Path, sched: WeeklySchedule) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_schedule_v1.json"), &sched)
}

pub fn load_weekly_schedules_from(dir: &Path) -> HashMap<String, WeeklySchedule> {
    read_json_or(&dir.join("studyhub_weekly_schedules_v1.json"), HashMap::new)
}

pub fn save_weekly_schedules_to(
    dir: &Path,
    map: HashMap<String, WeeklySchedule>,
) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_weekly_schedules_v1.json"), &map)
}

pub fn load_tutor_schedule_from(dir: &Path) -> WeeklyTutorSchedule {
    read_json_or(
        &dir.join("studyhub_tutor_schedule_v1.json"),
        WeeklyTutorSchedule::default,
    )
}

pub fn save_tutor_schedule_to(dir: &Path, sched: WeeklyTutorSchedule) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_tutor_schedule_v1.json"), &sched)
}

pub fn load_bells_from(dir: &Path) -> Vec<BellSlot> {
    read_json_or(&dir.join("studyhub_bells_v1.json"), default_bells)
}

pub fn save_bells_to(dir: &Path, bells: Vec<BellSlot>) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_bells_v1.json"), &bells)
}

pub fn load_quick_notes_from(dir: &Path) -> String {
    fs::read_to_string(dir.join("studyhub_quick_notes_v1.txt")).unwrap_or_default()
}

pub fn save_quick_notes_to(dir: &Path, notes: &str) -> Result<(), String> {
    fs::write(dir.join("studyhub_quick_notes_v1.txt"), notes)
        .map_err(|e| format!("Failed to save notes: {e}"))
}

pub fn load_fav_formulas_from(dir: &Path) -> Vec<String> {
    read_json_or(&dir.join("studyhub_fav_formulas_v1.json"), Vec::new)
}

pub fn save_fav_formulas_to(dir: &Path, ids: Vec<String>) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_fav_formulas_v1.json"), &ids)
}

pub fn load_pomodoro_from(dir: &Path) -> PomodoroStateData {
    read_json_or(&dir.join("studyhub_pomodoro_v1.json"), PomodoroStateData::default)
}

pub fn save_pomodoro_to(dir: &Path, state: &PomodoroStateData) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_pomodoro_v1.json"), state)
}

pub fn load_games_records_from(dir: &Path) -> GamesRecords {
    read_json_or(&dir.join("studyhub_games_records_v1.json"), GamesRecords::default)
}

pub fn save_games_records_to(dir: &Path, rec: GamesRecords) -> Result<(), String> {
    write_json_atomic(&dir.join("studyhub_games_records_v1.json"), &rec)
}

pub fn clear_all_data_in(dir: &Path) -> Result<AppSettings, String> {
    let files = [
        "studyhub_schedule_v1.json",
        "studyhub_weekly_schedules_v1.json",
        "studyhub_tutor_schedule_v1.json",
        "studyhub_bells_v1.json",
        "studyhub_quick_notes_v1.txt",
        "studyhub_fav_formulas_v1.json",
        "studyhub_pomodoro_v1.json",
        "studyhub_games_records_v1.json",
    ];
    for f in files {
        let p = dir.join(f);
        if p.exists() {
            let _ = fs::remove_file(p);
        }
    }
    save_settings_to(dir, AppSettings::default())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{SystemTime, UNIX_EPOCH};

    fn temp_test_dir(name: &str) -> PathBuf {
        let nanos = SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_nanos();
        let dir = std::env::temp_dir().join(format!("studyhub_test_{name}_{nanos}"));
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn test_normalize_settings_clamps_and_validates() {
        let mut s = AppSettings::default();
        s.theme_preset = "unknown_preset".to_string();
        s.theme = "light".to_string();
        s.bg_blur = 999;
        s.bg_dim = -5;
        s.bg_card_opacity = 10;
        s.sound_volume = 2.5;
        s.notify_before_bell_min = 45;
        s.custom_bg_color = "not-hex".to_string();
        s.language = "fr".to_string();

        let normalized = normalize_settings(s);
        assert_eq!(normalized.theme_preset, "light");
        assert_eq!(normalized.theme, "light");
        assert_eq!(normalized.bg_blur, 20);
        assert_eq!(normalized.bg_dim, 0);
        assert_eq!(normalized.bg_card_opacity, 35);
        assert!((normalized.sound_volume - 1.0).abs() < f64::EPSILON);
        assert_eq!(normalized.notify_before_bell_min, 15);
        assert_eq!(normalized.custom_bg_color, "");
        assert_eq!(normalized.language, "ru");
    }

    #[test]
    fn test_settings_persistence_roundtrip() {
        let dir = temp_test_dir("settings_rt");
        let mut s = AppSettings::default();
        s.theme_preset = "cyber".to_string();
        s.nickname = "Nox".to_string();
        s.custom_tab_icons.insert(
            "home".to_string(),
            CustomTabIcon::Emoji { value: "🚀".to_string() },
        );
        let saved = save_settings_to(&dir, s).unwrap();
        assert_eq!(saved.theme, "dark");
        assert_eq!(load_settings_from(&dir), saved);
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn test_active_tab_and_server_config_persistence() {
        let dir = temp_test_dir("tab_srv");
        save_active_tab_to(&dir, "schedule").unwrap();
        assert_eq!(load_active_tab_from(&dir), "schedule");
        save_active_tab_to(&dir, "invalid").unwrap();
        assert_eq!(load_active_tab_from(&dir), "home");

        let cfg = ServerConfig {
            base_url: " https://api.example.com/ ".to_string(),
            client_token: " tok ".to_string(),
        };
        let saved = save_server_config_to(&dir, cfg).unwrap();
        assert_eq!(saved.base_url, "https://api.example.com");
        assert_eq!(load_server_config_from(&dir), saved);
        let _ = fs::remove_dir_all(&dir);
    }
}
