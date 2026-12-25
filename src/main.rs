use axum::{
    extract::{ConnectInfo, DefaultBodyLimit, State},
    http::{HeaderMap, HeaderValue, Method, StatusCode},
    response::{IntoResponse, Response},
    routing::post,
    Json, Router,
};
use chrono::{Datelike, Duration, NaiveDate, Utc};
use serde::{Deserialize, Serialize};
use serde_json::json;
use std::{
    collections::{HashMap, HashSet},
    net::{IpAddr, SocketAddr},
    sync::{Arc, Mutex},
    time::{Duration as StdDuration, Instant},
};
use tower_http::cors::{AllowOrigin, CorsLayer};

const DEFAULT_FREE_MODEL: &str = "gemini-3.5-flash-lite";
const MAX_BODY_BYTES: usize = 10 * 1024 * 1024;
const MAX_IMAGE_BASE64_LEN: usize = 6_000_000;

#[derive(Clone)]
struct AppState {
    http: reqwest::Client,
    gemini_api_key: String,
    client_token: String,
    daily_quota: Arc<Mutex<DailyQuotaTracker>>,
    rate_limiter: Arc<Mutex<IpRateLimiter>>,
}

struct DailyQuotaTracker {
    date_utc: NaiveDate,
    count: u32,
    limit: u32,
}

impl DailyQuotaTracker {
    fn new(limit: u32) -> Self {
        Self {
            date_utc: Utc::now().date_naive(),
            count: 0,
            limit,
        }
    }

    fn check_and_increment(&mut self, today: NaiveDate) -> Result<(), (u32, u32)> {
        if today != self.date_utc {
            self.date_utc = today;
            self.count = 0;
        }
        if self.count >= self.limit {
            return Err((self.count, self.limit));
        }
        self.count += 1;
        Ok(())
    }
}

struct IpRateLimiter {
    limit_per_min: u32,
    hits: HashMap<IpAddr, Vec<Instant>>,
}

impl IpRateLimiter {
    fn new(limit_per_min: u32) -> Self {
        Self {
            limit_per_min,
            hits: HashMap::new(),
        }
    }

    fn check(&mut self, ip: IpAddr, now: Instant) -> bool {
        let cutoff = now - StdDuration::from_secs(60);
        let entry = self.hits.entry(ip).or_default();
        entry.retain(|&t| t > cutoff);
        if entry.len() as u32 >= self.limit_per_min {
            return false;
        }
        entry.push(now);
        true
    }
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ImageInput {
    mime_type: Option<String>,
    data: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct BellInput {
    number: Option<i32>,
    start_time: Option<String>,
    end_time: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct ParseScheduleRequest {
    text: Option<String>,
    image: Option<ImageInput>,
    bells: Option<Vec<BellInput>>,
    current_date: Option<String>,
    language: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
struct NormalizedLesson {
    day: String,
    number: i32,
    start_time: String,
    end_time: String,
    subject: String,
    room: String,
    homework: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    assessment_type: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    assessment_note: Option<String>,
}

fn error_response(
    status: StatusCode,
    api_status: Option<&str>,
    message: &str,
    hint: Option<&str>,
) -> Response {
    let body = json!({
        "error": {
            "httpStatus": status.as_u16(),
            "apiStatus": api_status,
            "message": message,
            "hint": hint,
        }
    });
    (status, Json(body)).into_response()
}

fn check_client_token(headers: &HeaderMap, expected: &str) -> bool {
    if expected.is_empty() {
        return true;
    }
    let Some(auth) = headers.get("authorization").and_then(|v| v.to_str().ok()) else {
        return false;
    };
    let Some(token) = auth.strip_prefix("Bearer ") else {
        return false;
    };
    token.trim() == expected
}

fn to_monday_iso(raw: &str) -> String {
    let Ok(dt) = NaiveDate::parse_from_str(raw.trim(), "%Y-%m-%d") else {
        return String::new();
    };
    let diff = dt.weekday().num_days_from_monday() as i64;
    (dt - Duration::days(diff)).format("%Y-%m-%d").to_string()
}

fn is_hhmm(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 5
        && b[0].is_ascii_digit()
        && b[1].is_ascii_digit()
        && b[2] == b':'
        && b[3].is_ascii_digit()
        && b[4].is_ascii_digit()
}

fn fallback_time_for(num: i32) -> (&'static str, &'static str) {
    match num {
        1 => ("08:30", "09:15"),
        2 => ("09:25", "10:10"),
        3 => ("10:25", "11:10"),
        4 => ("11:30", "12:15"),
        5 => ("12:30", "13:15"),
        6 => ("13:25", "14:10"),
        7 => ("14:20", "15:05"),
        8 => ("15:15", "16:00"),
        _ => ("08:30", "09:15"),
    }
}

fn day_order(day: &str) -> usize {
    match day {
        "mon" => 0,
        "tue" => 1,
        "wed" => 2,
        "thu" => 3,
        "fri" => 4,
        "sat" => 5,
        _ => 6,
    }
}

fn normalize_lessons(
    raw_lessons: &[serde_json::Value],
    bells_map: &HashMap<i32, (String, String)>,
) -> Vec<NormalizedLesson> {
    let valid_days: HashSet<&str> = ["mon", "tue", "wed", "thu", "fri", "sat"].into_iter().collect();
    let valid_assessments: HashSet<&str> =
        ["sor", "soch", "formative", "control", "baseline"].into_iter().collect();

    let mut out: Vec<NormalizedLesson> = raw_lessons
        .iter()
        .filter_map(|item| {
            let rec = item.as_object()?;
            let day = rec
                .get("day")
                .and_then(|v| v.as_str())
                .filter(|d| valid_days.contains(d))
                .unwrap_or("mon")
                .to_string();
            let subject: String = rec
                .get("subject")
                .and_then(|v| v.as_str())
                .map(|s| s.trim().chars().take(80).collect())
                .unwrap_or_default();
            if subject.is_empty() {
                return None;
            }
            let num = rec
                .get("number")
                .and_then(|v| v.as_i64())
                .unwrap_or(1)
                .clamp(1, 12) as i32;
            let (fb_start, fb_end) = fallback_time_for(num);
            let bell = bells_map
                .get(&num)
                .map(|(s, e)| (s.as_str(), e.as_str()))
                .unwrap_or((fb_start, fb_end));

            let start_raw = rec.get("startTime").and_then(|v| v.as_str()).unwrap_or("").trim();
            let end_raw = rec.get("endTime").and_then(|v| v.as_str()).unwrap_or("").trim();
            let start_time = if is_hhmm(start_raw) {
                start_raw.to_string()
            } else {
                bell.0.to_string()
            };
            let end_time = if is_hhmm(end_raw) {
                end_raw.to_string()
            } else {
                bell.1.to_string()
            };
            let room: String = rec
                .get("room")
                .and_then(|v| v.as_str())
                .map(|s| s.trim().chars().take(40).collect())
                .unwrap_or_default();
            let homework: String = rec
                .get("homework")
                .and_then(|v| v.as_str())
                .map(|s| s.trim().chars().take(280).collect())
                .unwrap_or_default();

            let raw_assess = rec
                .get("assessmentType")
                .and_then(|v| v.as_str())
                .map(|s| s.trim().to_lowercase())
                .unwrap_or_default();
            let assessment_type = if valid_assessments.contains(raw_assess.as_str()) {
                Some(raw_assess)
            } else {
                None
            };
            let assessment_note = if assessment_type.is_some() {
                rec.get("assessmentNote")
                    .and_then(|v| v.as_str())
                    .map(|s| s.trim().chars().take(140).collect::<String>())
                    .filter(|s| !s.is_empty())
            } else {
                None
            };

            Some(NormalizedLesson {
                day,
                number: num,
                start_time,
                end_time,
                subject,
                room,
                homework,
                assessment_type,
                assessment_note,
            })
        })
        .collect();

    out.sort_by(|a, b| {
        day_order(&a.day)
            .cmp(&day_order(&b.day))
            .then_with(|| a.number.cmp(&b.number))
    });
    out
}

fn check_guards(state: &AppState, headers: &HeaderMap, ip: IpAddr) -> Result<(), Response> {
    if !check_client_token(headers, &state.client_token) {
        return Err(error_response(
            StatusCode::UNAUTHORIZED,
            Some("UNAUTHORIZED"),
            "Недействительный токен клиента.",
            None,
        ));
    }
    if state.gemini_api_key.is_empty() {
        return Err(error_response(
            StatusCode::INTERNAL_SERVER_ERROR,
            Some("MISSING_SERVER_KEY"),
            "Серверный API-ключ (GEMINI_API_KEY) не настроен.",
            None,
        ));
    }
    {
        let mut limiter = state.rate_limiter.lock().unwrap();
        if !limiter.check(ip, Instant::now()) {
            return Err(error_response(
                StatusCode::TOO_MANY_REQUESTS,
                Some("RATE_LIMITED"),
                "Слишком много запросов. Подождите минуту.",
                None,
            ));
        }
    }
    {
        let mut quota = state.daily_quota.lock().unwrap();
        if quota.check_and_increment(Utc::now().date_naive()).is_err() {
            return Err(error_response(
                StatusCode::TOO_MANY_REQUESTS,
                Some("DAILY_QUOTA_EXCEEDED"),
                "Дневной лимит запросов к Gemini исчерпан.",
                None,
            ));
        }
    }
    Ok(())
}

async fn handle_parse_schedule(
    State(state): State<AppState>,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
    headers: HeaderMap,
    Json(body): Json<ParseScheduleRequest>,
) -> Response {
    if let Err(resp) = check_guards(&state, &headers, addr.ip()) {
        return resp;
    }

    let raw_text: String = body
        .text
        .as_deref()
        .map(|s| s.trim().chars().take(14000).collect())
        .unwrap_or_default();

    let allowed_mimes: HashSet<&str> = ["image/jpeg", "image/png", "image/webp", "image/gif"]
        .into_iter()
        .collect();

    let valid_image = body.image.as_ref().and_then(|img| {
        let mime = img.mime_type.as_deref()?;
        let data = img.data.as_deref()?;
        if allowed_mimes.contains(mime)
            && !data.is_empty()
            && data.len() <= MAX_IMAGE_BASE64_LEN
            && data
                .bytes()
                .all(|b| b.is_ascii_alphanumeric() || b == b'+' || b == b'/' || b == b'=')
        {
            Some((mime.to_string(), data.to_string()))
        } else {
            None
        }
    });

    if raw_text.is_empty() && valid_image.is_none() {
        return error_response(
            StatusCode::BAD_REQUEST,
            Some("INVALID_ARGUMENT"),
            "Введите текст расписания или прикрепите фото расписания.",
            None,
        );
    }

    let current_date = body
        .current_date
        .as_deref()
        .filter(|d| NaiveDate::parse_from_str(d, "%Y-%m-%d").is_ok())
        .map(|d| d.to_string())
        .unwrap_or_else(|| Utc::now().date_naive().format("%Y-%m-%d").to_string());

    let lang_name = match body.language.as_deref() {
        Some("en") => "English",
        Some("kk") => "Kazakh",
        Some("uk") => "Ukrainian",
        _ => "Russian",
    };

    let mut bells_map = HashMap::new();
    let mut bells_list = Vec::new();
    if let Some(bells) = body.bells {
        for b in bells {
            if let (Some(num), Some(start), Some(end)) = (b.number, b.start_time, b.end_time) {
                let st = start.trim().to_string();
                let en = end.trim().to_string();
                if (1..=12).contains(&num) && is_hhmm(&st) && is_hhmm(&en) {
                    bells_list.push(format!("{num}: {st}-{en}"));
                    bells_map.insert(num, (st, en));
                }
            }
        }
    }

    let mut prompt = format!(
        "Ты — умный парсер школьного расписания. Сегодня: {current_date}. Язык: {lang_name}.\n\
        Извлеки weekStart (YYYY-MM-DD понедельника или \"\"), weekLabel и массив lessons (day: mon..sat, number: 1..12, startTime, endTime, subject, room, homework, assessmentType, assessmentNote).\n"
    );
    if !bells_list.is_empty() {
        prompt.push_str(&format!("Сетка звонков: {}.\n", bells_list.join(", ")));
    }
    if !raw_text.is_empty() {
        prompt.push_str(&format!("Текст расписания:\n{raw_text}"));
    } else {
        prompt.push_str("Распознай полное расписание с прикреплённого изображения.");
    }

    let mut parts = vec![json!({ "text": prompt })];
    if let Some((mime, data)) = valid_image {
        parts.push(json!({ "inlineData": { "mimeType": mime, "data": data } }));
    }

    let url = format!(
        "https://generativelanguage.googleapis.com/v1beta/models/{DEFAULT_FREE_MODEL}:generateContent?key={}",
        state.gemini_api_key
    );
    let req_body = json!({
        "contents": [{ "parts": parts }],
        "generationConfig": { "responseMimeType": "application/json" }
    });

    match state.http.post(&url).json(&req_body).send().await {
        Ok(resp) => {
            let status = resp.status();
            let text_body = resp.text().await.unwrap_or_default();
            if !status.is_success() {
                return error_response(
                    StatusCode::from_u16(status.as_u16()).unwrap_or(StatusCode::BAD_GATEWAY),
                    Some("GEMINI_ERROR"),
                    &text_body,
                    None,
                );
            }
            let parsed_resp: serde_json::Value =
                serde_json::from_str(&text_body).unwrap_or(json!({}));
            let out_text = parsed_resp["candidates"][0]["content"]["parts"][0]["text"]
                .as_str()
                .unwrap_or("")
                .trim();

            let parsed_json: serde_json::Value =
                serde_json::from_str(out_text).unwrap_or(json!({}));
            let raw_week = parsed_json["weekStart"].as_str().unwrap_or("").trim();
            let week_start = if raw_week.is_empty() {
                String::new()
            } else {
                to_monday_iso(raw_week)
            };
            let week_label: String = parsed_json["weekLabel"]
                .as_str()
                .unwrap_or("")
                .trim()
                .chars()
                .take(60)
                .collect();

            let raw_lessons = parsed_json["lessons"].as_array().cloned().unwrap_or_default();
            let normalized = normalize_lessons(&raw_lessons, &bells_map);
            let mut subjects_set: HashSet<String> = HashSet::new();
            for l in &normalized {
                subjects_set.insert(l.subject.clone());
            }
            let mut subjects: Vec<String> = subjects_set.into_iter().collect();
            subjects.sort();

            (
                StatusCode::OK,
                Json(json!({
                    "weekStart": week_start,
                    "weekLabel": week_label,
                    "lessons": normalized,
                    "subjects": subjects,
                })),
            )
                .into_response()
        }
        Err(e) => error_response(
            StatusCode::BAD_GATEWAY,
            Some("UPSTREAM_UNREACHABLE"),
            &format!("Не удалось подключиться к Gemini API: {e}"),
            None,
        ),
    }
}

async fn handle_test(
    State(state): State<AppState>,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
    headers: HeaderMap,
) -> Response {
    if let Err(resp) = check_guards(&state, &headers, addr.ip()) {
        return resp;
    }
    let url = format!(
        "https://generativelanguage.googleapis.com/v1beta/models/{DEFAULT_FREE_MODEL}:generateContent?key={}",
        state.gemini_api_key
    );
    let body = json!({
        "contents": [{ "parts": [{ "text": "Reply with one word: OK" }] }]
    });
    match state.http.post(&url).json(&body).send().await {
        Ok(resp) if resp.status().is_success() => (
            StatusCode::OK,
            Json(json!({
                "ok": true,
                "model": DEFAULT_FREE_MODEL,
                "message": format!("{DEFAULT_FREE_MODEL} connected"),
            })),
        )
            .into_response(),
        Ok(resp) => error_response(
            StatusCode::from_u16(resp.status().as_u16()).unwrap_or(StatusCode::BAD_GATEWAY),
            Some("GEMINI_ERROR"),
            "Gemini API returned an error",
            None,
        ),
        Err(e) => error_response(
            StatusCode::BAD_GATEWAY,
            Some("UPSTREAM_UNREACHABLE"),
            &e.to_string(),
            None,
        ),
    }
}

#[tokio::main]
async fn main() {
    dotenvy::dotenv().ok();

    let port: u16 = std::env::var("PORT")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(3000);
    let daily_limit: u32 = std::env::var("DAILY_GEMINI_LIMIT")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(200);
    let rate_limit: u32 = std::env::var("RATE_LIMIT_PER_MIN")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(20);
    let gemini_api_key = std::env::var("GEMINI_API_KEY").unwrap_or_default().trim().to_string();
    let client_token = std::env::var("STUDYHUB_CLIENT_TOKEN").unwrap_or_default().trim().to_string();

    let allowed_origins: Vec<HeaderValue> = std::env::var("ALLOWED_ORIGINS")
        .unwrap_or_else(|_| "http://localhost:3000".to_string())
        .split(',')
        .filter_map(|s| HeaderValue::from_str(s.trim()).ok())
        .collect();

    let cors = CorsLayer::new()
        .allow_origin(AllowOrigin::list(allowed_origins))
        .allow_methods([Method::POST])
        .allow_headers([
            axum::http::header::CONTENT_TYPE,
            axum::http::header::AUTHORIZATION,
        ]);

    let state = AppState {
        http: reqwest::Client::new(),
        gemini_api_key,
        client_token,
        daily_quota: Arc::new(Mutex::new(DailyQuotaTracker::new(daily_limit))),
        rate_limiter: Arc::new(Mutex::new(IpRateLimiter::new(rate_limit))),
    };

    let app = Router::new()
        .route("/api/gemini/parse-schedule", post(handle_parse_schedule))
        .route("/api/gemini/test", post(handle_test))
        .layer(DefaultBodyLimit::max(MAX_BODY_BYTES))
        .layer(cors)
        .with_state(state);

    let addr = SocketAddr::from(([0, 0, 0, 0], port));
    println!("StudyHub Rust Axum server listening on http://{addr}");
    let listener = tokio::net::TcpListener::bind(addr).await.unwrap();
    axum::serve(
        listener,
        app.into_make_service_with_connect_info::<SocketAddr>(),
    )
    .await
    .unwrap();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_to_monday_iso() {
        assert_eq!(to_monday_iso("2026-12-24"), "2026-12-21");
        assert_eq!(to_monday_iso("2026-12-27"), "2026-12-21");
        assert_eq!(to_monday_iso("bad"), "");
    }

    #[test]
    fn test_daily_quota_and_reset() {
        let d1 = NaiveDate::from_ymd_opt(2026, 12, 24).unwrap();
        let d2 = NaiveDate::from_ymd_opt(2026, 12, 25).unwrap();
        let mut tracker = DailyQuotaTracker {
            date_utc: d1,
            count: 0,
            limit: 2,
        };
        assert!(tracker.check_and_increment(d1).is_ok());
        assert!(tracker.check_and_increment(d1).is_ok());
        assert!(tracker.check_and_increment(d1).is_err());
        // Next UTC day resets count
        assert!(tracker.check_and_increment(d2).is_ok());
    }

    #[test]
    fn test_rate_limiter_per_ip() {
        let mut limiter = IpRateLimiter::new(2);
        let ip: IpAddr = "127.0.0.1".parse().unwrap();
        let now = Instant::now();
        assert!(limiter.check(ip, now));
        assert!(limiter.check(ip, now));
        assert!(!limiter.check(ip, now));
    }

    #[test]
    fn test_client_token_validation() {
        let mut headers = HeaderMap::new();
        headers.insert("authorization", HeaderValue::from_static("Bearer secret123"));
        assert!(check_client_token(&headers, "secret123"));
        assert!(!check_client_token(&headers, "wrong"));
    }
}
