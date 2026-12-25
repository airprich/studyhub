use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct HomeBlocksConfig {
    pub clock: bool,
    pub countdown: bool,
    pub lessons: bool,
    pub homework: bool,
    pub assessments: bool,
    pub tutor: bool,
    pub pomodoro: bool,
    pub quick_notes: bool,
}

impl Default for HomeBlocksConfig {
    fn default() -> Self {
        Self {
            clock: true,
            countdown: true,
            lessons: true,
            homework: true,
            assessments: true,
            tutor: true,
            pomodoro: true,
            quick_notes: true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(tag = "kind", rename_all = "lowercase")]
pub enum CustomTabIcon {
    Lucide { name: String },
    Emoji { value: String },
    Image {
        #[serde(rename = "dataUrl")]
        data_url: String,
    },
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct AppSettings {
    pub card_density: String,
    pub theme: String,
    pub theme_preset: String,
    pub accent_color: String,
    pub font_choice: String,
    pub text_size: String,
    pub radius_style: String,
    pub animations_enabled: bool,
    pub high_contrast: bool,

    pub bg_mode: String,
    pub bg_gradient_id: String,
    pub bg_image_data_url: String,
    pub bg_blur: i32,
    pub bg_dim: i32,
    pub bg_card_opacity: i32,
    pub card_border_style: String,
    pub card_shadow_style: String,
    pub bar_style: String,
    pub nav_mode: String,
    pub nav_indicator: String,
    pub icon_stroke: String,
    pub icon_pack: String,
    pub custom_tab_icons: HashMap<String, CustomTabIcon>,
    pub custom_bg_color: String,
    pub custom_surface_color: String,
    pub custom_text_primary: String,
    pub custom_text_secondary: String,

    pub home_blocks: HomeBlocksConfig,
    pub show_clock_seconds: bool,
    pub clock_format: String,
    pub tutor_mode_enabled: bool,

    pub language: String,

    pub bell_start_time: String,
    pub lesson_duration_min: i32,
    pub break_duration_min: i32,
    pub long_break_duration_min: i32,
    pub long_break_after_lesson: i32,
    pub lessons_per_day: i32,
    pub notify_before_bell_min: i32,
    pub sound_volume: f64,

    pub app_title: String,
    pub nickname: String,
}

impl Default for AppSettings {
    fn default() -> Self {
        Self {
            card_density: "normal".to_string(),
            theme: "dark".to_string(),
            theme_preset: "dark".to_string(),
            accent_color: "#DA6EFF".to_string(),
            font_choice: "sans".to_string(),
            text_size: "normal".to_string(),
            radius_style: "medium".to_string(),
            animations_enabled: true,
            high_contrast: false,

            bg_mode: "solid".to_string(),
            bg_gradient_id: "midnight".to_string(),
            bg_image_data_url: String::new(),
            bg_blur: 0,
            bg_dim: 45,
            bg_card_opacity: 86,
            card_border_style: "subtle".to_string(),
            card_shadow_style: "flat".to_string(),
            bar_style: "glass".to_string(),
            nav_mode: "icons-labels".to_string(),
            nav_indicator: "bar".to_string(),
            icon_stroke: "regular".to_string(),
            icon_pack: "classic".to_string(),
            custom_tab_icons: HashMap::new(),
            custom_bg_color: String::new(),
            custom_surface_color: String::new(),
            custom_text_primary: String::new(),
            custom_text_secondary: String::new(),

            home_blocks: HomeBlocksConfig::default(),
            show_clock_seconds: true,
            clock_format: "24h".to_string(),
            tutor_mode_enabled: true,

            language: "ru".to_string(),

            bell_start_time: "08:30".to_string(),
            lesson_duration_min: 45,
            break_duration_min: 10,
            long_break_duration_min: 20,
            long_break_after_lesson: 3,
            lessons_per_day: 7,
            notify_before_bell_min: 0,
            sound_volume: 0.7,

            app_title: "StudyHub".to_string(),
            nickname: String::new(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct ServerConfig {
    pub base_url: String,
    pub client_token: String,
}

impl Default for ServerConfig {
    fn default() -> Self {
        Self {
            base_url: String::new(),
            client_token: String::new(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct LessonItem {
    pub id: String,
    pub number: i32,
    pub start_time: String,
    pub end_time: String,
    pub subject: String,
    pub room: String,
    pub homework: String,
    pub done: bool,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub assessment_type: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub assessment_note: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Default)]
#[serde(rename_all = "camelCase")]
pub struct WeeklySchedule {
    #[serde(default)]
    pub mon: Vec<LessonItem>,
    #[serde(default)]
    pub tue: Vec<LessonItem>,
    #[serde(default)]
    pub wed: Vec<LessonItem>,
    #[serde(default)]
    pub thu: Vec<LessonItem>,
    #[serde(default)]
    pub fri: Vec<LessonItem>,
    #[serde(default)]
    pub sat: Vec<LessonItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct TutorSessionItem {
    pub id: String,
    pub start_time: String,
    pub end_time: String,
    pub title: String,
    pub category: String,
    pub person: String,
    pub place: String,
    pub note: String,
    pub done: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Default)]
#[serde(rename_all = "camelCase")]
pub struct WeeklyTutorSchedule {
    #[serde(default)]
    pub mon: Vec<TutorSessionItem>,
    #[serde(default)]
    pub tue: Vec<TutorSessionItem>,
    #[serde(default)]
    pub wed: Vec<TutorSessionItem>,
    #[serde(default)]
    pub thu: Vec<TutorSessionItem>,
    #[serde(default)]
    pub fri: Vec<TutorSessionItem>,
    #[serde(default)]
    pub sat: Vec<TutorSessionItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct BellSlot {
    pub number: i32,
    pub start_time: String,
    pub end_time: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct LiveScheduleStatus {
    pub kind: String, // "lesson" | "break" | "before" | "after" | "weekend"
    pub lesson_number: Option<i32>,
    pub next_lesson_number: Option<i32>,
    pub current_subject: Option<String>,
    pub current_room: Option<String>,
    pub next_subject: Option<String>,
    pub next_room: Option<String>,
    pub remaining_seconds: i64,
    pub progress: i32,
    pub left_stat_value: String,
    pub right_stat_value: String,
    pub current_lesson: Option<LessonItem>,
    pub next_lesson: Option<LessonItem>,
    pub today_lessons: Vec<LessonItem>,
    pub mon_first_start: String,
    pub mon_count: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct ScheduledAlarmSpec {
    pub id: i32,
    pub trigger_at_epoch_ms: i64,
    pub kind: String, // "bell_end" | "bell_start" | "pomodoro"
    pub subject: String,
    pub time_label: String,
    pub minutes_left: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct PomodoroSnapshot {
    pub preset: String, // "25/5" | "45/10"
    pub phase: String,  // "focus" | "break"
    pub running: bool,
    pub ends_at_epoch_ms: Option<i64>,
    pub seconds_left: i64,
    pub total_seconds: i64,
    pub progress: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct MinesBest {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub easy: Option<i64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub medium: Option<i64>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct MemoryBest {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub easy: Option<i64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub hard: Option<i64>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Default)]
#[serde(rename_all = "camelCase")]
pub struct TttStats {
    pub wins: i32,
    pub losses: i32,
    pub draws: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct State2048 {
    pub board: Vec<Vec<i32>>,
    pub score: i32,
    pub won: bool,
    pub over: bool,
    pub prev_board: Option<Vec<Vec<i32>>>,
    pub prev_score: Option<i32>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct AppBootstrapState {
    pub settings: AppSettings,
    pub active_tab: String,
    pub server_config: ServerConfig,
}
