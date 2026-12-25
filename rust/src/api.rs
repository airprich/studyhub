use crate::backup::{export_all_json_from, export_settings_json_from, import_json_to};
use crate::games::{
    choose_ttt_bot_move, create_memory_deck, get_ttt_winner, move_2048, new_game_2048,
    new_mines_game, reveal_mines_cell, toggle_mines_flag, undo_2048, GamesRecords, MemoryCard,
    MinesGameState, TttWinnerResult,
};
use crate::models::{
    AppBootstrapState, AppSettings, BellSlot, LiveScheduleStatus, PomodoroSnapshot,
    ScheduledAlarmSpec, ServerConfig, State2048, WeeklySchedule, WeeklyTutorSchedule,
};
use crate::schedule::{
    compute_live_schedule_status, compute_upcoming_bell_alarms, format_hhmm_display,
    format_long_date_localized, format_mmss, format_week_range, generate_bells_from_settings,
    get_effective_schedule, get_week_start_iso, shift_week_start_iso,
};
use crate::settings_search::{search_settings_localized, SearchableSettingItem};
use crate::solver::{
    solve_average, solve_linear, solve_percent, solve_proportion, solve_quadratic,
    solve_vieta_reverse, AverageCalcResult, LinearSolveResult, PercentCalcResult,
    ProportionCalcResult, QuadraticSolveResult, VietaReverseResult,
};
use crate::storage::{
    clear_all_data_in, get_data_dir, load_active_tab_from, load_bells_from, load_fav_formulas_from,
    load_games_records_from, load_pomodoro_from, load_quick_notes_from, load_schedule_from,
    load_server_config_from, load_settings_from, load_tutor_schedule_from,
    load_weekly_schedules_from, save_active_tab_to, save_bells_to, save_fav_formulas_to,
    save_games_records_to, save_pomodoro_to, save_quick_notes_to, save_schedule_to,
    save_server_config_to, save_settings_to, save_tutor_schedule_to, save_weekly_schedules_to,
    set_data_dir,
};
use chrono::{Local, Timelike};
use std::collections::HashMap;
use std::path::PathBuf;

pub fn init_app(data_dir: String) -> Result<AppBootstrapState, String> {
    let path = PathBuf::from(data_dir);
    set_data_dir(path.clone())?;
    Ok(AppBootstrapState {
        settings: load_settings_from(&path),
        active_tab: load_active_tab_from(&path),
        server_config: load_server_config_from(&path),
    })
}

pub fn get_settings() -> Result<AppSettings, String> {
    Ok(load_settings_from(&get_data_dir()?))
}

pub fn save_settings(settings: AppSettings) -> Result<AppSettings, String> {
    let dir = get_data_dir()?;
    save_settings_to(&dir, settings)
}

pub fn reset_all_settings() -> Result<AppSettings, String> {
    let dir = get_data_dir()?;
    save_settings_to(&dir, AppSettings::default())
}

pub fn get_active_tab() -> Result<String, String> {
    Ok(load_active_tab_from(&get_data_dir()?))
}

pub fn set_active_tab(tab_id: String) -> Result<String, String> {
    save_active_tab_to(&get_data_dir()?, &tab_id)
}

pub fn get_server_config() -> Result<ServerConfig, String> {
    Ok(load_server_config_from(&get_data_dir()?))
}

pub fn save_server_config(config: ServerConfig) -> Result<ServerConfig, String> {
    save_server_config_to(&get_data_dir()?, config)
}

// ==================== SCHEDULE & WEEKS & ALARMS ====================

pub fn get_schedule() -> Result<WeeklySchedule, String> {
    Ok(load_schedule_from(&get_data_dir()?))
}

pub fn save_schedule(schedule: WeeklySchedule) -> Result<(), String> {
    save_schedule_to(&get_data_dir()?, schedule)
}

pub fn get_weekly_schedules_map() -> Result<HashMap<String, WeeklySchedule>, String> {
    Ok(load_weekly_schedules_from(&get_data_dir()?))
}

pub fn save_weekly_schedules_map(map: HashMap<String, WeeklySchedule>) -> Result<(), String> {
    save_weekly_schedules_to(&get_data_dir()?, map)
}

pub fn get_effective_schedule_for_week(week_start_iso: String) -> Result<WeeklySchedule, String> {
    let dir = get_data_dir()?;
    let base = load_schedule_from(&dir);
    let map = load_weekly_schedules_from(&dir);
    Ok(get_effective_schedule(&week_start_iso, &base, &map).clone())
}

pub fn get_tutor_schedule() -> Result<WeeklyTutorSchedule, String> {
    Ok(load_tutor_schedule_from(&get_data_dir()?))
}

pub fn save_tutor_schedule(schedule: WeeklyTutorSchedule) -> Result<(), String> {
    save_tutor_schedule_to(&get_data_dir()?, schedule)
}

pub fn get_bells() -> Result<Vec<BellSlot>, String> {
    Ok(load_bells_from(&get_data_dir()?))
}

pub fn save_bells(bells: Vec<BellSlot>) -> Result<(), String> {
    save_bells_to(&get_data_dir()?, bells)
}

pub fn regenerate_bells_from_settings(settings: AppSettings) -> Result<Vec<BellSlot>, String> {
    let dir = get_data_dir()?;
    let bells = generate_bells_from_settings(&settings);
    save_bells_to(&dir, bells.clone())?;
    Ok(bells)
}

pub fn get_quick_notes() -> Result<String, String> {
    Ok(load_quick_notes_from(&get_data_dir()?))
}

pub fn save_quick_notes(notes: String) -> Result<(), String> {
    save_quick_notes_to(&get_data_dir()?, &notes)
}

pub fn get_current_week_start_iso() -> String {
    get_week_start_iso(Local::now().date_naive())
}

pub fn shift_week_iso(week_start_iso: String, delta_weeks: i64) -> String {
    shift_week_start_iso(&week_start_iso, delta_weeks)
}

pub fn get_week_range_label(week_start_iso: String, lang: String) -> String {
    format_week_range(&week_start_iso, &lang)
}

pub fn get_today_long_date(lang: String) -> String {
    format_long_date_localized(Local::now().date_naive(), &lang)
}

pub fn format_time_display(hhmm: String, clock_format: String) -> String {
    format_hhmm_display(&hhmm, &clock_format)
}

pub fn format_duration_mmss(total_seconds: i64) -> String {
    format_mmss(total_seconds)
}

pub fn get_live_schedule_status() -> Result<LiveScheduleStatus, String> {
    let dir = get_data_dir()?;
    let now = Local::now();
    let date = now.date_naive();
    let now_sec = (now.hour() * 3600 + now.minute() * 60 + now.second()) as i64;
    let base = load_schedule_from(&dir);
    let map = load_weekly_schedules_from(&dir);
    let bells = load_bells_from(&dir);
    let week_key = get_week_start_iso(date);
    let eff = get_effective_schedule(&week_key, &base, &map);
    Ok(compute_live_schedule_status(date, now_sec, eff, &bells))
}

pub fn get_upcoming_bell_alarms(days_ahead: i64) -> Result<Vec<ScheduledAlarmSpec>, String> {
    let dir = get_data_dir()?;
    let settings = load_settings_from(&dir);
    let base = load_schedule_from(&dir);
    let map = load_weekly_schedules_from(&dir);
    let now_ms = Local::now().timestamp_millis();
    Ok(compute_upcoming_bell_alarms(
        now_ms,
        settings.notify_before_bell_min,
        &settings.clock_format,
        &base,
        &map,
        days_ahead,
    ))
}

// ==================== POMODORO ====================

pub fn pomodoro_sync(now_ms: i64) -> Result<(PomodoroSnapshot, Option<String>), String> {
    let dir = get_data_dir()?;
    let mut state = load_pomodoro_from(&dir);
    let (snap, done) = state.sync_and_snapshot(now_ms);
    if done.is_some() {
        save_pomodoro_to(&dir, &state)?;
    }
    Ok((snap, done))
}

pub fn pomodoro_select_preset(preset: String, now_ms: i64) -> Result<PomodoroSnapshot, String> {
    let dir = get_data_dir()?;
    let mut state = load_pomodoro_from(&dir);
    state.select_preset(&preset);
    save_pomodoro_to(&dir, &state)?;
    Ok(state.sync_and_snapshot(now_ms).0)
}

pub fn pomodoro_switch_phase(phase: String, now_ms: i64) -> Result<PomodoroSnapshot, String> {
    let dir = get_data_dir()?;
    let mut state = load_pomodoro_from(&dir);
    state.switch_phase(&phase);
    save_pomodoro_to(&dir, &state)?;
    Ok(state.sync_and_snapshot(now_ms).0)
}

pub fn pomodoro_toggle_running(now_ms: i64) -> Result<PomodoroSnapshot, String> {
    let dir = get_data_dir()?;
    let mut state = load_pomodoro_from(&dir);
    state.toggle_running(now_ms);
    save_pomodoro_to(&dir, &state)?;
    Ok(state.sync_and_snapshot(now_ms).0)
}

pub fn pomodoro_reset(now_ms: i64) -> Result<PomodoroSnapshot, String> {
    let dir = get_data_dir()?;
    let mut state = load_pomodoro_from(&dir);
    state.reset();
    save_pomodoro_to(&dir, &state)?;
    Ok(state.sync_and_snapshot(now_ms).0)
}

// ==================== SOLVER ====================

pub fn solver_quadratic(a: String, b: String, c: String) -> QuadraticSolveResult {
    solve_quadratic(&a, &b, &c)
}

pub fn solver_vieta_reverse(x1: String, x2: String, a: String) -> VietaReverseResult {
    solve_vieta_reverse(&x1, &x2, &a)
}

pub fn solver_linear(k: String, b: String, c: String) -> LinearSolveResult {
    solve_linear(&k, &b, &c)
}

pub fn solver_percent(mode: String, v1: String, v2: String) -> PercentCalcResult {
    solve_percent(&mode, &v1, &v2)
}

pub fn solver_proportion(a: String, b: String, c: String) -> ProportionCalcResult {
    solve_proportion(&a, &b, &c)
}

pub fn solver_average(input: String) -> AverageCalcResult {
    solve_average(&input)
}

// ==================== FAVORITE FORMULAS ====================

pub fn get_favorite_formulas() -> Result<Vec<String>, String> {
    Ok(load_fav_formulas_from(&get_data_dir()?))
}

pub fn toggle_favorite_formula(id: String) -> Result<Vec<String>, String> {
    let dir = get_data_dir()?;
    let mut favs = load_fav_formulas_from(&dir);
    if let Some(pos) = favs.iter().position(|x| x == &id) {
        favs.remove(pos);
    } else {
        favs.push(id);
    }
    save_fav_formulas_to(&dir, favs.clone())?;
    Ok(favs)
}

// ==================== GAMES ====================

pub fn get_games_records() -> Result<GamesRecords, String> {
    Ok(load_games_records_from(&get_data_dir()?))
}

pub fn save_games_records(records: GamesRecords) -> Result<(), String> {
    save_games_records_to(&get_data_dir()?, records)
}

pub fn game_2048_new() -> State2048 {
    new_game_2048()
}

pub fn game_2048_move(state: State2048, dir: String) -> (State2048, bool, bool) {
    move_2048(&state, &dir)
}

pub fn game_2048_undo(state: State2048) -> State2048 {
    undo_2048(&state)
}

pub fn game_mines_new(difficulty: String) -> MinesGameState {
    new_mines_game(&difficulty)
}

pub fn game_mines_reveal(state: MinesGameState, row: i32, col: i32) -> MinesGameState {
    reveal_mines_cell(state, row, col)
}

pub fn game_mines_toggle_flag(state: MinesGameState, row: i32, col: i32) -> MinesGameState {
    toggle_mines_flag(state, row, col)
}

pub fn game_memory_new(mode: String) -> Vec<MemoryCard> {
    create_memory_deck(&mode)
}

pub fn game_ttt_winner(board: Vec<String>) -> TttWinnerResult {
    get_ttt_winner(&board)
}

pub fn game_ttt_bot_move(board: Vec<String>, difficulty: String) -> i32 {
    choose_ttt_bot_move(&board, &difficulty)
}

// ==================== SETTINGS SEARCH & BACKUP ====================

pub fn search_settings(lang: String, query: String) -> Vec<SearchableSettingItem> {
    search_settings_localized(&lang, &query)
}

pub fn export_settings_json() -> Result<String, String> {
    export_settings_json_from(&get_data_dir()?)
}

pub fn export_all_json() -> Result<String, String> {
    export_all_json_from(&get_data_dir()?)
}

pub fn import_json(json_str: String) -> Result<AppSettings, String> {
    import_json_to(&get_data_dir()?, &json_str)
}

pub fn clear_all_data() -> Result<AppSettings, String> {
    clear_all_data_in(&get_data_dir()?)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn test_init_and_reset_flow() {
        let nanos = SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_nanos();
        let dir = std::env::temp_dir().join(format!("studyhub_api_test_{nanos}"));
        let state = init_app(dir.to_string_lossy().to_string()).unwrap();
        assert_eq!(state.active_tab, "home");
        assert_eq!(state.settings.theme_preset, "dark");

        let mut updated = state.settings;
        updated.theme_preset = "light".to_string();
        let saved = save_settings(updated).unwrap();
        assert_eq!(saved.theme, "light");

        let reset = reset_all_settings().unwrap();
        assert_eq!(reset.theme_preset, "dark");
        let _ = std::fs::remove_dir_all(&dir);
    }
}
