use crate::models::{
    AppSettings, BellSlot, LessonItem, LiveScheduleStatus, ScheduledAlarmSpec, TutorSessionItem,
    WeeklySchedule, WeeklyTutorSchedule,
};
use chrono::{Datelike, Duration, Local, NaiveDate, NaiveTime, TimeZone};
use std::collections::HashMap;

pub const WEEKDAY_KEYS: &[&str] = &["mon", "tue", "wed", "thu", "fri", "sat"];

const KK_MONTHS_GENITIVE: &[&str] = &[
    "қаңтар", "ақпан", "наурыз", "сәуір", "мамыр", "маусым",
    "шілде", "тамыз", "қыркүйек", "қазан", "қараша", "желтоқсан",
];
const KK_MONTHS_SHORT: &[&str] = &[
    "қаң", "ақп", "нау", "сәу", "мам", "мау",
    "шіл", "там", "қыр", "қаз", "қар", "жел",
];
const KK_WEEKDAYS_FULL: &[&str] = &[
    "жексенбі", "дүйсенбі", "сейсенбі", "сәрсенбі", "бейсенбі", "жұма", "сенбі",
];

const RU_MONTHS_GENITIVE: &[&str] = &[
    "января", "февраля", "марта", "апреля", "мая", "июня",
    "июля", "августа", "сентября", "октября", "ноября", "декабря",
];
const RU_MONTHS_SHORT: &[&str] = &[
    "янв", "фев", "мар", "апр", "май", "июн",
    "июл", "авг", "сен", "окт", "ноя", "дек",
];
const RU_WEEKDAYS_FULL: &[&str] = &[
    "воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота",
];

const EN_MONTHS_FULL: &[&str] = &[
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
];
const EN_MONTHS_SHORT: &[&str] = &[
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];
const EN_WEEKDAYS_FULL: &[&str] = &[
    "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
];

const UK_MONTHS_GENITIVE: &[&str] = &[
    "січня", "лютого", "березня", "квітня", "травня", "червня",
    "липня", "серпня", "вересня", "жовтня", "листопада", "грудня",
];
const UK_MONTHS_SHORT: &[&str] = &[
    "січ", "лют", "бер", "кві", "тра", "чер",
    "лип", "сер", "вер", "жов", "лис", "гру",
];
const UK_WEEKDAYS_FULL: &[&str] = &[
    "неділя", "понеділок", "вівторок", "середа", "четвер", "пʼятниця", "субота",
];

pub fn default_bells() -> Vec<BellSlot> {
    vec![
        BellSlot { number: 1, start_time: "08:30".into(), end_time: "09:15".into() },
        BellSlot { number: 2, start_time: "09:25".into(), end_time: "10:10".into() },
        BellSlot { number: 3, start_time: "10:25".into(), end_time: "11:10".into() },
        BellSlot { number: 4, start_time: "11:30".into(), end_time: "12:15".into() },
        BellSlot { number: 5, start_time: "12:25".into(), end_time: "13:10".into() },
        BellSlot { number: 6, start_time: "13:20".into(), end_time: "14:05".into() },
        BellSlot { number: 7, start_time: "14:15".into(), end_time: "15:00".into() },
    ]
}

fn l(
    id: &str,
    number: i32,
    start: &str,
    end: &str,
    subject: &str,
    room: &str,
    homework: &str,
    done: bool,
) -> LessonItem {
    LessonItem {
        id: id.into(),
        number,
        start_time: start.into(),
        end_time: end.into(),
        subject: subject.into(),
        room: room.into(),
        homework: homework.into(),
        done,
        assessment_type: None,
        assessment_note: None,
    }
}

pub fn default_schedule() -> WeeklySchedule {
    WeeklySchedule {
        mon: vec![
            l("mon-1", 1, "08:30", "09:15", "Алгебра", "каб. 304", "№ 412 (а, б), № 415", false),
            l("mon-2", 2, "09:25", "10:10", "Физика", "каб. 211", "§ 24, выучить законы Ньютона", true),
            l("mon-3", 3, "10:25", "11:10", "Русский язык", "каб. 108", "Упр. 187 письменно", false),
            l("mon-4", 4, "11:30", "12:15", "История", "каб. 205", "Подготовить даты по § 14", false),
            l("mon-5", 5, "12:25", "13:10", "Английский язык", "каб. 402", "Workbook p. 44 ex. 3", false),
        ],
        tue: vec![
            l("tue-1", 1, "08:30", "09:15", "Геометрия", "каб. 304", "Доказать теорему косинусов", false),
            l("tue-2", 2, "09:25", "10:10", "Информатика", "каб. 310", "Решить задачи на циклы", true),
            l("tue-3", 3, "10:25", "11:10", "Литература", "каб. 108", "Прочитать главы 3–5", false),
            l("tue-4", 4, "11:30", "12:15", "Химия", "каб. 214", "Уравнять 5 реакций в тетради", false),
        ],
        wed: vec![
            l("wed-1", 1, "08:30", "09:15", "Алгебра", "каб. 304", "Подготовка к самостоятельной", false),
            l("wed-2", 2, "09:25", "10:10", "Обществознание", "каб. 205", "§ 11, ответить на вопросы 1–4", false),
            l("wed-3", 3, "10:25", "11:10", "Биология", "каб. 218", "Таблица строения клетки", true),
            l("wed-4", 4, "11:30", "12:15", "Физкультура", "Спортзал", "Не забыть форму", false),
        ],
        thu: vec![
            l("thu-1", 1, "08:30", "09:15", "Физика", "каб. 211", "Лабораторная работа № 4", false),
            l("thu-2", 2, "09:25", "10:10", "География", "каб. 112", "Контурная карта стр. 8", false),
            l("thu-3", 3, "10:25", "11:10", "Русский язык", "каб. 108", "Повторить причастный оборот", false),
            l("thu-4", 4, "11:30", "12:15", "Английский язык", "каб. 402", "Выучить 15 слов из Module 4", false),
        ],
        fri: vec![
            l("fri-1", 1, "08:30", "09:15", "Геометрия", "каб. 304", "№ 521, № 524", false),
            l("fri-2", 2, "09:25", "10:10", "История", "каб. 205", "Доклад по реформам XIX века", false),
            l("fri-3", 3, "10:25", "11:10", "Химия", "каб. 214", "Задачи на массовую долю", false),
            l("fri-4", 4, "11:30", "12:15", "Литература", "каб. 108", "Цитатная характеристика героя", false),
        ],
        sat: vec![
            l("sat-1", 1, "08:30", "09:15", "Информатика", "каб. 310", "Проект на Python / JS", false),
            l("sat-2", 2, "09:25", "10:10", "Алгебра", "каб. 304", "Вариант ОГЭ / ЕГЭ № 7", false),
            l("sat-3", 3, "10:25", "11:10", "Физкультура", "Спортзал", "", false),
        ],
    }
}

pub fn get_day_lessons<'a>(schedule: &'a WeeklySchedule, day: &str) -> &'a [LessonItem] {
    match day {
        "mon" => &schedule.mon,
        "tue" => &schedule.tue,
        "wed" => &schedule.wed,
        "thu" => &schedule.thu,
        "fri" => &schedule.fri,
        "sat" => &schedule.sat,
        _ => &[],
    }
}

pub fn get_day_lessons_mut<'a>(schedule: &'a mut WeeklySchedule, day: &str) -> Option<&'a mut Vec<LessonItem>> {
    match day {
        "mon" => Some(&mut schedule.mon),
        "tue" => Some(&mut schedule.tue),
        "wed" => Some(&mut schedule.wed),
        "thu" => Some(&mut schedule.thu),
        "fri" => Some(&mut schedule.fri),
        "sat" => Some(&mut schedule.sat),
        _ => None,
    }
}

pub fn get_tutor_day_mut<'a>(
    schedule: &'a mut WeeklyTutorSchedule,
    day: &str,
) -> Option<&'a mut Vec<TutorSessionItem>> {
    match day {
        "mon" => Some(&mut schedule.mon),
        "tue" => Some(&mut schedule.tue),
        "wed" => Some(&mut schedule.wed),
        "thu" => Some(&mut schedule.thu),
        "fri" => Some(&mut schedule.fri),
        "sat" => Some(&mut schedule.sat),
        _ => None,
    }
}

pub fn parse_time_to_seconds(hhmm: &str) -> i64 {
    let mut parts = hhmm.split(':');
    let h: i64 = parts.next().and_then(|s| s.parse().ok()).unwrap_or(0);
    let m: i64 = parts.next().and_then(|s| s.parse().ok()).unwrap_or(0);
    h * 3600 + m * 60
}

pub fn format_mmss(total_seconds: i64) -> String {
    let clamped = total_seconds.max(0);
    let hrs = clamped / 3600;
    let mins = (clamped % 3600) / 60;
    let secs = clamped % 60;
    if hrs > 0 {
        format!("{hrs:02}:{mins:02}:{secs:02}")
    } else {
        format!("{mins:02}:{secs:02}")
    }
}

pub fn format_hhmm_display(hhmm: &str, clock_format: &str) -> String {
    if !hhmm.contains(':') || clock_format == "24h" {
        return hhmm.to_string();
    }
    let mut parts = hhmm.split(':');
    let h: i32 = match parts.next().and_then(|s| s.parse().ok()) {
        Some(v) => v,
        None => return hhmm.to_string(),
    };
    let m: i32 = match parts.next().and_then(|s| s.parse().ok()) {
        Some(v) => v,
        None => return hhmm.to_string(),
    };
    let period = if h >= 12 { "PM" } else { "AM" };
    let h12 = if h % 12 == 0 { 12 } else { h % 12 };
    format!("{h12}:{m:02} {period}")
}

pub fn generate_bells_from_settings(settings: &AppSettings) -> Vec<BellSlot> {
    let mut parts = settings.bell_start_time.split(':');
    let start_h: i32 = parts.next().and_then(|s| s.parse().ok()).unwrap_or(8);
    let start_m: i32 = parts.next().and_then(|s| s.parse().ok()).unwrap_or(30);
    let mut cursor_min = start_h * 60 + start_m;

    let count = settings.lessons_per_day.clamp(1, 12);
    let lesson_dur = settings.lesson_duration_min.clamp(15, 90);
    let break_dur = settings.break_duration_min.clamp(5, 60);
    let long_break_dur = settings.long_break_duration_min.clamp(5, 60);
    let long_after = settings.long_break_after_lesson.max(1);

    let format_hhmm = |total_min: i32| -> String {
        let normalized = ((total_min % 1440) + 1440) % 1440;
        format!("{:02}:{:02}", normalized / 60, normalized % 60)
    };

    let mut slots = Vec::with_capacity(count as usize);
    for i in 1..=count {
        let start_time = format_hhmm(cursor_min);
        cursor_min += lesson_dur;
        let end_time = format_hhmm(cursor_min);
        slots.push(BellSlot {
            number: i,
            start_time,
            end_time,
        });
        cursor_min += if i == long_after {
            long_break_dur
        } else {
            break_dur
        };
    }
    slots
}

pub fn get_weekday_key(date: NaiveDate) -> &'static str {
    match date.weekday() {
        chrono::Weekday::Mon => "mon",
        chrono::Weekday::Tue => "tue",
        chrono::Weekday::Wed => "wed",
        chrono::Weekday::Thu => "thu",
        chrono::Weekday::Fri => "fri",
        chrono::Weekday::Sat => "sat",
        chrono::Weekday::Sun => "sun",
    }
}

pub fn get_week_start_iso(date: NaiveDate) -> String {
    let days_from_mon = date.weekday().num_days_from_monday() as i64;
    let monday = date - Duration::days(days_from_mon);
    monday.format("%Y-%m-%d").to_string()
}

pub fn shift_week_start_iso(week_start_iso: &str, delta_weeks: i64) -> String {
    let base = NaiveDate::parse_from_str(week_start_iso.trim(), "%Y-%m-%d")
        .unwrap_or_else(|_| Local::now().date_naive());
    let shifted = base + Duration::weeks(delta_weeks);
    get_week_start_iso(shifted)
}

pub fn normalize_week_start_iso(iso: &str) -> Option<String> {
    NaiveDate::parse_from_str(iso.trim(), "%Y-%m-%d")
        .ok()
        .map(get_week_start_iso)
}

pub fn get_date_for_weekday(week_start_iso: &str, day: &str) -> Option<NaiveDate> {
    let start = NaiveDate::parse_from_str(week_start_iso.trim(), "%Y-%m-%d").ok()?;
    let offset = match day {
        "mon" => 0,
        "tue" => 1,
        "wed" => 2,
        "thu" => 3,
        "fri" => 4,
        "sat" => 5,
        _ => return None,
    };
    Some(start + Duration::days(offset))
}

fn capitalize_first(s: &str) -> String {
    let mut chars = s.chars();
    match chars.next() {
        None => String::new(),
        Some(first) => first.to_uppercase().collect::<String>() + chars.as_str(),
    }
}

pub fn format_long_date_localized(date: NaiveDate, lang: &str) -> String {
    let wd_idx = date.weekday().num_days_from_sunday() as usize;
    let mo_idx = (date.month() - 1) as usize;
    let day = date.day();

    let text = match lang {
        "kk" => format!("{}, {} {}", KK_WEEKDAYS_FULL[wd_idx], day, KK_MONTHS_GENITIVE[mo_idx]),
        "en" => format!("{}, {} {}", EN_WEEKDAYS_FULL[wd_idx], EN_MONTHS_FULL[mo_idx], day),
        "uk" => format!("{}, {} {}", UK_WEEKDAYS_FULL[wd_idx], day, UK_MONTHS_GENITIVE[mo_idx]),
        _ => format!("{}, {} {}", RU_WEEKDAYS_FULL[wd_idx], day, RU_MONTHS_GENITIVE[mo_idx]),
    };
    capitalize_first(&text)
}

pub fn format_week_range(week_start_iso: &str, lang: &str) -> String {
    let start = match NaiveDate::parse_from_str(week_start_iso.trim(), "%Y-%m-%d") {
        Ok(d) => d,
        Err(_) => return week_start_iso.to_string(),
    };
    let end = start + Duration::days(5);
    let months = match lang {
        "kk" => KK_MONTHS_SHORT,
        "en" => EN_MONTHS_SHORT,
        "uk" => UK_MONTHS_SHORT,
        _ => RU_MONTHS_SHORT,
    };
    let start_m = months[(start.month() - 1) as usize];
    let end_m = months[(end.month() - 1) as usize];
    if start.month() == end.month() {
        format!("{}–{} {}", start.day(), end.day(), end_m)
    } else {
        format!("{} {} – {} {}", start.day(), start_m, end.day(), end_m)
    }
}

pub fn get_effective_schedule<'a>(
    week_start_iso: &str,
    base: &'a WeeklySchedule,
    weekly_map: &'a HashMap<String, WeeklySchedule>,
) -> &'a WeeklySchedule {
    weekly_map.get(week_start_iso).unwrap_or(base)
}

pub fn get_effective_schedule_for_date<'a>(
    date: NaiveDate,
    base: &'a WeeklySchedule,
    weekly_map: &'a HashMap<String, WeeklySchedule>,
) -> &'a WeeklySchedule {
    let key = get_week_start_iso(date);
    weekly_map.get(&key).unwrap_or(base)
}

pub fn compute_live_schedule_status(
    date: NaiveDate,
    now_sec: i64,
    schedule: &WeeklySchedule,
    bells: &[BellSlot],
) -> LiveScheduleStatus {
    let today_key = get_weekday_key(date);

    let mut mon_lessons = schedule.mon.clone();
    mon_lessons.sort_by(|a, b| {
        parse_time_to_seconds(&a.start_time)
            .cmp(&parse_time_to_seconds(&b.start_time))
            .then_with(|| a.number.cmp(&b.number))
    });
    let mon_first_start = mon_lessons
        .first()
        .map(|l| l.start_time.clone())
        .unwrap_or_else(|| "—".to_string());
    let mon_count = mon_lessons.len() as i32;

    if today_key == "sun" {
        return LiveScheduleStatus {
            kind: "weekend".into(),
            lesson_number: None,
            next_lesson_number: mon_lessons.first().map(|l| l.number),
            current_subject: None,
            current_room: None,
            next_subject: mon_lessons.first().map(|l| l.subject.clone()),
            next_room: None,
            remaining_seconds: 0,
            progress: 100,
            left_stat_value: mon_first_start.clone(),
            right_stat_value: mon_count.to_string(),
            current_lesson: None,
            next_lesson: mon_lessons.first().cloned(),
            today_lessons: vec![],
            mon_first_start,
            mon_count,
        };
    }

    let raw_lessons = get_day_lessons(schedule, today_key);
    let mut today_lessons: Vec<LessonItem> = if !raw_lessons.is_empty() {
        let mut copy = raw_lessons.to_vec();
        copy.sort_by(|a, b| {
            parse_time_to_seconds(&a.start_time)
                .cmp(&parse_time_to_seconds(&b.start_time))
                .then_with(|| a.number.cmp(&b.number))
        });
        copy
    } else {
        let mut sorted_bells = bells.to_vec();
        sorted_bells.sort_by_key(|b| b.number);
        sorted_bells
            .into_iter()
            .map(|b| LessonItem {
                id: format!("bell-{}", b.number),
                number: b.number,
                start_time: b.start_time,
                end_time: b.end_time,
                subject: format!("Урок {}", b.number),
                room: String::new(),
                homework: String::new(),
                done: false,
                assessment_type: None,
                assessment_note: None,
            })
            .collect()
    };

    if today_lessons.is_empty() {
        return LiveScheduleStatus {
            kind: "after".into(),
            lesson_number: None,
            next_lesson_number: None,
            current_subject: None,
            current_room: None,
            next_subject: None,
            next_room: None,
            remaining_seconds: 0,
            progress: 0,
            left_stat_value: "—".into(),
            right_stat_value: "—".into(),
            current_lesson: None,
            next_lesson: None,
            today_lessons,
            mon_first_start,
            mon_count,
        };
    }

    let first_lesson = today_lessons.first().unwrap().clone();
    let last_lesson = today_lessons.last().unwrap().clone();
    let first_start_sec = parse_time_to_seconds(&first_lesson.start_time);
    let last_end_sec = parse_time_to_seconds(&last_lesson.end_time);

    if now_sec < first_start_sec {
        let rem_sec = first_start_sec - now_sec;
        let window_sec = 3600;
        let progress = if rem_sec <= window_sec {
            (((window_sec - rem_sec) as f64 / window_sec as f64) * 100.0)
                .round()
                .min(99.0) as i32
        } else {
            0
        };
        return LiveScheduleStatus {
            kind: "before".into(),
            lesson_number: None,
            next_lesson_number: Some(first_lesson.number),
            current_subject: None,
            current_room: None,
            next_subject: Some(first_lesson.subject.clone()),
            next_room: if first_lesson.room.is_empty() {
                None
            } else {
                Some(first_lesson.room.clone())
            },
            remaining_seconds: rem_sec,
            progress,
            left_stat_value: first_lesson.start_time.clone(),
            right_stat_value: last_lesson.end_time.clone(),
            current_lesson: None,
            next_lesson: Some(first_lesson),
            today_lessons,
            mon_first_start,
            mon_count,
        };
    }

    if now_sec >= last_end_sec {
        return LiveScheduleStatus {
            kind: "after".into(),
            lesson_number: None,
            next_lesson_number: None,
            current_subject: None,
            current_room: None,
            next_subject: None,
            next_room: None,
            remaining_seconds: 0,
            progress: 100,
            left_stat_value: first_lesson.start_time,
            right_stat_value: last_lesson.end_time,
            current_lesson: None,
            next_lesson: None,
            today_lessons,
            mon_first_start,
            mon_count,
        };
    }

    for i in 0..today_lessons.len() {
        let lesson = &today_lessons[i];
        let start_sec = parse_time_to_seconds(&lesson.start_time);
        let end_sec = parse_time_to_seconds(&lesson.end_time);

        if now_sec >= start_sec && now_sec < end_sec {
            let total = (end_sec - start_sec).max(1);
            let elapsed = now_sec - start_sec;
            let rem_sec = end_sec - now_sec;
            let next_lesson = today_lessons.get(i + 1).cloned();
            return LiveScheduleStatus {
                kind: "lesson".into(),
                lesson_number: Some(lesson.number),
                next_lesson_number: next_lesson.as_ref().map(|n| n.number),
                current_subject: Some(lesson.subject.clone()),
                current_room: if lesson.room.is_empty() {
                    None
                } else {
                    Some(lesson.room.clone())
                },
                next_subject: next_lesson.as_ref().map(|n| n.subject.clone()),
                next_room: None,
                remaining_seconds: rem_sec,
                progress: (((elapsed as f64 / total as f64) * 100.0).round() as i32).min(100),
                left_stat_value: if next_lesson.is_some() {
                    lesson.end_time.clone()
                } else {
                    first_lesson.start_time
                },
                right_stat_value: last_lesson.end_time,
                current_lesson: Some(lesson.clone()),
                next_lesson,
                today_lessons,
                mon_first_start,
                mon_count,
            };
        }

        if let Some(next) = today_lessons.get(i + 1) {
            let next_start_sec = parse_time_to_seconds(&next.start_time);
            if now_sec >= end_sec && now_sec < next_start_sec {
                let total = (next_start_sec - end_sec).max(1);
                let elapsed = now_sec - end_sec;
                let rem_sec = next_start_sec - now_sec;
                return LiveScheduleStatus {
                    kind: "break".into(),
                    lesson_number: Some(lesson.number),
                    next_lesson_number: Some(next.number),
                    current_subject: None,
                    current_room: None,
                    next_subject: Some(next.subject.clone()),
                    next_room: if next.room.is_empty() {
                        None
                    } else {
                        Some(next.room.clone())
                    },
                    remaining_seconds: rem_sec,
                    progress: (((elapsed as f64 / total as f64) * 100.0).round() as i32).min(100),
                    left_stat_value: next.start_time.clone(),
                    right_stat_value: last_lesson.end_time,
                    current_lesson: None,
                    next_lesson: Some(next.clone()),
                    today_lessons,
                    mon_first_start,
                    mon_count,
                };
            }
        }
    }

    today_lessons.clear();
    LiveScheduleStatus {
        kind: "after".into(),
        lesson_number: None,
        next_lesson_number: None,
        current_subject: None,
        current_room: None,
        next_subject: None,
        next_room: None,
        remaining_seconds: 0,
        progress: 100,
        left_stat_value: first_lesson.start_time,
        right_stat_value: last_lesson.end_time,
        current_lesson: None,
        next_lesson: None,
        today_lessons,
        mon_first_start,
        mon_count,
    }
}

/// Computes upcoming exact bell alarms for the next `days_ahead` days (including today)
/// so Android AlarmManager can schedule them even when the app is closed or rebooted.
pub fn compute_upcoming_bell_alarms(
    now_epoch_ms: i64,
    notify_before_min: i32,
    clock_format: &str,
    base_schedule: &WeeklySchedule,
    weekly_map: &HashMap<String, WeeklySchedule>,
    days_ahead: i64,
) -> Vec<ScheduledAlarmSpec> {
    if notify_before_min <= 0 {
        return vec![];
    }

    let now_dt = match Local.timestamp_millis_opt(now_epoch_ms).single() {
        Some(dt) => dt,
        None => return vec![],
    };
    let today = now_dt.date_naive();
    let lead_ms = (notify_before_min as i64) * 60_000;
    let mut alarms = Vec::new();
    let mut next_id = 1000i32;

    for offset in 0..=days_ahead.clamp(0, 14) {
        let day_date = today + Duration::days(offset);
        let wd_key = get_weekday_key(day_date);
        if wd_key == "sun" {
            continue;
        }
        let eff = get_effective_schedule_for_date(day_date, base_schedule, weekly_map);
        let lessons = get_day_lessons(eff, wd_key);

        for lesson in lessons {
            let mut push_if_future = |hhmm: &str, kind: &str| {
                let mut parts = hhmm.split(':');
                let h: u32 = match parts.next().and_then(|s| s.parse().ok()) {
                    Some(v) => v,
                    None => return,
                };
                let m: u32 = match parts.next().and_then(|s| s.parse().ok()) {
                    Some(v) => v,
                    None => return,
                };
                let naive_t = match NaiveTime::from_hms_opt(h, m, 0) {
                    Some(t) => t,
                    None => return,
                };
                let naive_dt = day_date.and_time(naive_t);
                if let Some(local_dt) = Local.from_local_datetime(&naive_dt).single() {
                    let trigger_ms = local_dt.timestamp_millis() - lead_ms;
                    if trigger_ms > now_epoch_ms {
                        alarms.push(ScheduledAlarmSpec {
                            id: next_id,
                            trigger_at_epoch_ms: trigger_ms,
                            kind: kind.to_string(),
                            subject: lesson.subject.clone(),
                            time_label: format_hhmm_display(hhmm, clock_format),
                            minutes_left: notify_before_min,
                        });
                        next_id += 1;
                    }
                }
            };

            push_if_future(&lesson.start_time, "bell_start");
            push_if_future(&lesson.end_time, "bell_end");
        }
    }

    alarms.sort_by_key(|a| a.trigger_at_epoch_ms);
    alarms
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_generate_bells_matches_original() {
        let settings = AppSettings::default();
        let bells = generate_bells_from_settings(&settings);
        assert_eq!(bells.len(), 7);
        assert_eq!(bells[0].start_time, "08:30");
        assert_eq!(bells[0].end_time, "09:15");
        assert_eq!(bells[2].end_time, "11:05");
        // Long break 20 min after lesson 3 -> lesson 4 starts at 11:25
        assert_eq!(bells[3].start_time, "11:25");
    }

    #[test]
    fn test_week_math_and_kazakh_dates() {
        let wed = NaiveDate::from_ymd_opt(2026, 12, 23).unwrap();
        assert_eq!(get_week_start_iso(wed), "2026-12-21");
        assert_eq!(shift_week_start_iso("2026-12-21", 1), "2026-12-28");
        assert_eq!(normalize_week_start_iso("2026-12-26"), Some("2026-12-21".to_string()));
        assert_eq!(format_long_date_localized(wed, "kk"), "Сәрсенбі, 23 желтоқсан");
        assert_eq!(format_week_range("2026-12-21", "kk"), "21–26 жел");
        assert_eq!(format_week_range("2026-12-28", "ru"), "28 дек – 2 янв");
    }

    #[test]
    fn test_compute_live_schedule_status_all_phases() {
        let sched = default_schedule();
        let bells = default_bells();
        let mon = NaiveDate::from_ymd_opt(2026, 12, 21).unwrap();

        let before = compute_live_schedule_status(mon, 8 * 3600 + 15 * 60, &sched, &bells);
        assert_eq!(before.kind, "before");
        assert_eq!(before.remaining_seconds, 15 * 60);

        let during = compute_live_schedule_status(mon, 8 * 3600 + 45 * 60, &sched, &bells);
        assert_eq!(during.kind, "lesson");
        assert_eq!(during.current_subject.as_deref(), Some("Алгебра"));
        assert_eq!(during.remaining_seconds, 30 * 60);

        let brk = compute_live_schedule_status(mon, 9 * 3600 + 20 * 60, &sched, &bells);
        assert_eq!(brk.kind, "break");
        assert_eq!(brk.next_subject.as_deref(), Some("Физика"));

        let after = compute_live_schedule_status(mon, 16 * 3600, &sched, &bells);
        assert_eq!(after.kind, "after");

        let sun = NaiveDate::from_ymd_opt(2026, 12, 27).unwrap();
        let weekend = compute_live_schedule_status(sun, 12 * 3600, &sched, &bells);
        assert_eq!(weekend.kind, "weekend");
        assert_eq!(weekend.mon_first_start, "08:30");
    }

    #[test]
    fn test_upcoming_bell_alarms() {
        let sched = default_schedule();
        let map = HashMap::new();
        let dt = Local.with_ymd_and_hms(2026, 12, 21, 8, 0, 0).single().unwrap();
        let alarms = compute_upcoming_bell_alarms(
            dt.timestamp_millis(),
            5,
            "24h",
            &sched,
            &map,
            1,
        );
        assert!(!alarms.is_empty());
        assert_eq!(alarms[0].kind, "bell_start");
        assert_eq!(alarms[0].time_label, "08:30");
        assert_eq!(alarms[0].trigger_at_epoch_ms, dt.timestamp_millis() + 25 * 60_000);
    }
}
