use crate::models::{
    AppSettings, BellSlot, MemoryBest, MinesBest, State2048, TttStats, WeeklySchedule,
    WeeklyTutorSchedule,
};
use crate::storage::{
    load_bells_from, load_fav_formulas_from, load_games_records_from, load_quick_notes_from,
    load_schedule_from, load_settings_from, load_tutor_schedule_from, load_weekly_schedules_from,
    normalize_settings, save_bells_to, save_fav_formulas_to, save_games_records_to,
    save_quick_notes_to, save_schedule_to, save_settings_to, save_tutor_schedule_to,
    save_weekly_schedules_to,
};
use chrono::Utc;
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::path::Path;

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SettingsExportPayload {
    #[serde(rename = "type")]
    pub kind: String,
    pub version: i32,
    pub exported_at: String,
    pub settings: AppSettings,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FullBackupPayload {
    #[serde(rename = "type")]
    pub kind: String,
    pub version: i32,
    pub exported_at: String,
    pub settings: AppSettings,
    pub schedule: Option<WeeklySchedule>,
    pub weekly_schedules: HashMap<String, WeeklySchedule>,
    pub tutor_schedule: Option<WeeklyTutorSchedule>,
    pub quick_notes: String,
    pub bells: Option<Vec<BellSlot>>,
    pub best2048: i32,
    pub state2048: Option<State2048>,
    pub mines_best: MinesBest,
    pub memory_best: MemoryBest,
    pub reaction_best: i64,
    pub ttt_stats: Option<TttStats>,
    /// Included in backups; older backups without this field still import cleanly.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub fav_formulas: Option<Vec<String>>,
}

pub fn export_settings_json_from(dir: &Path) -> Result<String, String> {
    let payload = SettingsExportPayload {
        kind: "studyhub_settings".to_string(),
        version: 2,
        exported_at: Utc::now().to_rfc3339(),
        settings: load_settings_from(dir),
    };
    serde_json::to_string_pretty(&payload).map_err(|e| format!("Export error: {e}"))
}

pub fn export_all_json_from(dir: &Path) -> Result<String, String> {
    let games = load_games_records_from(dir);
    let favs = load_fav_formulas_from(dir);
    let payload = FullBackupPayload {
        kind: "studyhub_backup".to_string(),
        version: 2,
        exported_at: Utc::now().to_rfc3339(),
        settings: load_settings_from(dir),
        schedule: Some(load_schedule_from(dir)),
        weekly_schedules: load_weekly_schedules_from(dir),
        tutor_schedule: Some(load_tutor_schedule_from(dir)),
        quick_notes: load_quick_notes_from(dir),
        bells: Some(load_bells_from(dir)),
        best2048: games.best_2048,
        state2048: games.state_2048,
        mines_best: games.mines_best,
        memory_best: games.memory_best,
        reaction_best: games.reaction_best.unwrap_or(0),
        ttt_stats: Some(games.ttt_stats),
        fav_formulas: Some(favs),
    };
    serde_json::to_string_pretty(&payload).map_err(|e| format!("Export error: {e}"))
}

pub fn import_json_to(dir: &Path, json_str: &str) -> Result<AppSettings, String> {
    let val: serde_json::Value =
        serde_json::from_str(json_str).map_err(|e| format!("Invalid JSON: {e}"))?;
    let obj = val
        .as_object()
        .ok_or_else(|| "JSON root must be an object".to_string())?;

    if let Some(settings_val) = obj.get("settings") {
        if let Ok(parsed) = serde_json::from_value::<AppSettings>(settings_val.clone()) {
            save_settings_to(dir, normalize_settings(parsed))?;
        }
    } else if obj.contains_key("theme") || obj.contains_key("language") {
        if let Ok(parsed) = serde_json::from_value::<AppSettings>(val.clone()) {
            save_settings_to(dir, normalize_settings(parsed))?;
        }
    }

    if let Some(sched_val) = obj.get("schedule").filter(|v| !v.is_null()) {
        if let Ok(sched) = serde_json::from_value::<WeeklySchedule>(sched_val.clone()) {
            save_schedule_to(dir, sched)?;
        }
    }
    if let Some(weekly_val) = obj.get("weeklySchedules").and_then(|v| v.as_object()) {
        let mut map = HashMap::new();
        for (k, v) in weekly_val {
            if let Ok(s) = serde_json::from_value::<WeeklySchedule>(v.clone()) {
                map.insert(k.clone(), s);
            }
        }
        save_weekly_schedules_to(dir, map)?;
    }
    if let Some(tutor_val) = obj.get("tutorSchedule").filter(|v| !v.is_null()) {
        if let Ok(t) = serde_json::from_value::<WeeklyTutorSchedule>(tutor_val.clone()) {
            save_tutor_schedule_to(dir, t)?;
        }
    }
    if let Some(notes) = obj.get("quickNotes").and_then(|v| v.as_str()) {
        save_quick_notes_to(dir, notes)?;
    }
    if let Some(bells_val) = obj.get("bells").filter(|v| !v.is_null()) {
        if let Ok(bells) = serde_json::from_value::<Vec<BellSlot>>(bells_val.clone()) {
            save_bells_to(dir, bells)?;
        }
    }

    let mut games = load_games_records_from(dir);
    let mut games_changed = false;
    if let Some(best) = obj.get("best2048").and_then(|v| v.as_i64()) {
        games.best_2048 = best as i32;
        games_changed = true;
    }
    if let Some(st) = obj.get("state2048").filter(|v| !v.is_null()) {
        if let Ok(parsed) = serde_json::from_value::<State2048>(st.clone()) {
            games.state_2048 = Some(parsed);
            games_changed = true;
        }
    }
    if let Some(mb) = obj.get("minesBest").filter(|v| !v.is_null()) {
        if let Ok(parsed) = serde_json::from_value::<MinesBest>(mb.clone()) {
            games.mines_best = parsed;
            games_changed = true;
        }
    }
    if let Some(mem) = obj.get("memoryBest").filter(|v| !v.is_null()) {
        if let Ok(parsed) = serde_json::from_value::<MemoryBest>(mem.clone()) {
            games.memory_best = parsed;
            games_changed = true;
        }
    }
    if let Some(rb) = obj.get("reactionBest").and_then(|v| v.as_i64()) {
        if rb > 0 {
            games.reaction_best = Some(rb);
            games_changed = true;
        }
    }
    if let Some(ttt) = obj.get("tttStats").filter(|v| !v.is_null()) {
        if let Ok(parsed) = serde_json::from_value::<TttStats>(ttt.clone()) {
            games.ttt_stats = parsed;
            games_changed = true;
        }
    }
    if games_changed {
        save_games_records_to(dir, games)?;
    }

    // Optional favFormulas — older backups without it still succeed
    if let Some(fav_val) = obj.get("favFormulas").and_then(|v| v.as_array()) {
        let favs: Vec<String> = fav_val
            .iter()
            .filter_map(|x| x.as_str().map(|s| s.to_string()))
            .collect();
        save_fav_formulas_to(dir, favs)?;
    }

    Ok(load_settings_from(dir))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::path::PathBuf;
    use std::time::{SystemTime, UNIX_EPOCH};

    fn temp_dir(name: &str) -> PathBuf {
        let nanos = SystemTime::now().duration_since(UNIX_EPOCH).unwrap().as_nanos();
        let d = std::env::temp_dir().join(format!("studyhub_backup_{name}_{nanos}"));
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn test_export_and_import_with_fav_formulas() {
        let dir = temp_dir("with_favs");
        save_fav_formulas_to(&dir, vec!["alg-13".into(), "phys-3".into()]).unwrap();
        save_quick_notes_to(&dir, "Купить тетради").unwrap();

        let json = export_all_json_from(&dir).unwrap();
        assert!(json.contains("favFormulas"));
        assert!(json.contains("alg-13"));

        let dir2 = temp_dir("restore_favs");
        import_json_to(&dir2, &json).unwrap();
        assert_eq!(load_fav_formulas_from(&dir2), vec!["alg-13", "phys-3"]);
        assert_eq!(load_quick_notes_from(&dir2), "Купить тетради");

        let _ = fs::remove_dir_all(&dir);
        let _ = fs::remove_dir_all(&dir2);
    }

    #[test]
    fn test_import_legacy_backup_without_fav_formulas() {
        let dir = temp_dir("legacy");
        let legacy_json = r#"{
            "type": "studyhub_backup",
            "version": 2,
            "exportedAt": "2026-12-24T00:00:00Z",
            "quickNotes": "Старая заметка",
            "best2048": 1024
        }"#;
        let res = import_json_to(&dir, legacy_json);
        assert!(res.is_ok());
        assert_eq!(load_quick_notes_from(&dir), "Старая заметка");
        assert_eq!(load_games_records_from(&dir).best_2048, 1024);
        assert!(load_fav_formulas_from(&dir).is_empty());
        let _ = fs::remove_dir_all(&dir);
    }
}
