use crate::models::PomodoroSnapshot;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct PomodoroStateData {
    pub preset: String, // "25/5" | "45/10"
    pub phase: String,  // "focus" | "break"
    pub running: bool,
    pub ends_at_epoch_ms: Option<i64>,
    pub paused_remaining_sec: i64,
}

impl Default for PomodoroStateData {
    fn default() -> Self {
        Self {
            preset: "25/5".to_string(),
            phase: "focus".to_string(),
            running: false,
            ends_at_epoch_ms: None,
            paused_remaining_sec: 25 * 60,
        }
    }
}

pub fn durations_for_preset(preset: &str) -> (i64, i64) {
    if preset == "45/10" {
        (45 * 60, 10 * 60)
    } else {
        (25 * 60, 5 * 60)
    }
}

impl PomodoroStateData {
    pub fn total_seconds(&self) -> i64 {
        let (focus, brk) = durations_for_preset(&self.preset);
        if self.phase == "break" { brk } else { focus }
    }

    pub fn select_preset(&mut self, preset: &str) {
        let p = if preset == "45/10" { "45/10" } else { "25/5" };
        let (focus, _) = durations_for_preset(p);
        self.preset = p.to_string();
        self.phase = "focus".to_string();
        self.running = false;
        self.ends_at_epoch_ms = None;
        self.paused_remaining_sec = focus;
    }

    pub fn switch_phase(&mut self, phase: &str) {
        let next_phase = if phase == "break" { "break" } else { "focus" };
        let (focus, brk) = durations_for_preset(&self.preset);
        self.phase = next_phase.to_string();
        self.running = false;
        self.ends_at_epoch_ms = None;
        self.paused_remaining_sec = if next_phase == "break" { brk } else { focus };
    }

    pub fn toggle_running(&mut self, now_ms: i64) {
        if self.running {
            if let Some(ends) = self.ends_at_epoch_ms {
                let rem = ((ends - now_ms) as f64 / 1000.0).ceil() as i64;
                self.paused_remaining_sec = rem.max(0);
            }
            self.running = false;
            self.ends_at_epoch_ms = None;
        } else {
            let safe_sec = if self.paused_remaining_sec > 0 {
                self.paused_remaining_sec
            } else {
                self.total_seconds()
            };
            self.paused_remaining_sec = safe_sec;
            self.ends_at_epoch_ms = Some(now_ms + safe_sec * 1000);
            self.running = true;
        }
    }

    pub fn reset(&mut self) {
        self.running = false;
        self.ends_at_epoch_ms = None;
        self.paused_remaining_sec = self.total_seconds();
    }

    /// Returns `(snapshot, finished_phase_if_just_completed)`
    pub fn sync_and_snapshot(&mut self, now_ms: i64) -> (PomodoroSnapshot, Option<String>) {
        let mut completed_phase = None;

        if self.running {
            if let Some(ends) = self.ends_at_epoch_ms {
                let rem = ((ends - now_ms) as f64 / 1000.0).ceil() as i64;
                if rem <= 0 {
                    let prev_phase = self.phase.clone();
                    let next_phase = if prev_phase == "focus" { "break" } else { "focus" };
                    let (focus, brk) = durations_for_preset(&self.preset);
                    self.phase = next_phase.to_string();
                    self.running = false;
                    self.ends_at_epoch_ms = None;
                    self.paused_remaining_sec = if next_phase == "break" { brk } else { focus };
                    completed_phase = Some(prev_phase);
                } else {
                    self.paused_remaining_sec = rem;
                }
            }
        }

        let total = self.total_seconds().max(1);
        let seconds_left = self.paused_remaining_sec.clamp(0, total);
        let progress = (((total - seconds_left) as f64 / total as f64) * 100.0)
            .round()
            .clamp(0.0, 100.0) as i32;

        (
            PomodoroSnapshot {
                preset: self.preset.clone(),
                phase: self.phase.clone(),
                running: self.running,
                ends_at_epoch_ms: self.ends_at_epoch_ms,
                seconds_left,
                total_seconds: total,
                progress,
            },
            completed_phase,
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_pomodoro_end_timestamp_accuracy() {
        let mut pomo = PomodoroStateData::default();
        let t0 = 1_700_000_000_000i64;
        pomo.toggle_running(t0);
        assert!(pomo.running);
        assert_eq!(pomo.ends_at_epoch_ms, Some(t0 + 25 * 60 * 1000));

        // 10 minutes later (even across tab switches / background)
        let (snap, done) = pomo.sync_and_snapshot(t0 + 10 * 60 * 1000);
        assert_eq!(done, None);
        assert_eq!(snap.seconds_left, 15 * 60);
        assert_eq!(snap.progress, 40);

        // Pause and resume
        pomo.toggle_running(t0 + 10 * 60 * 1000);
        assert!(!pomo.running);
        assert_eq!(pomo.paused_remaining_sec, 15 * 60);

        // Complete
        pomo.toggle_running(t0 + 11 * 60 * 1000);
        let (snap_done, done_phase) = pomo.sync_and_snapshot(t0 + 26 * 60 * 1000);
        assert_eq!(done_phase.as_deref(), Some("focus"));
        assert_eq!(snap_done.phase, "break");
        assert!(!snap_done.running);
        assert_eq!(snap_done.seconds_left, 5 * 60);
    }

    #[test]
    fn test_pomodoro_presets_and_reset() {
        let mut pomo = PomodoroStateData::default();
        pomo.select_preset("45/10");
        assert_eq!(pomo.paused_remaining_sec, 45 * 60);
        pomo.switch_phase("break");
        assert_eq!(pomo.paused_remaining_sec, 10 * 60);
        pomo.reset();
        assert_eq!(pomo.paused_remaining_sec, 10 * 60);
    }
}
