use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct SearchableSettingItem {
    pub id: String,
    pub section: String,
    pub title: String,
    pub keywords: String,
}

struct Entry<'a> {
    id: &'a str,
    section: &'a str,
    ru: (&'a str, &'a str),
    en: (&'a str, &'a str),
    kk: (&'a str, &'a str),
    uk: (&'a str, &'a str),
}

const ENTRIES: &[Entry<'static>] = &[
    Entry {
        id: "theme",
        section: "appearance",
        ru: ("Темы и готовые пресеты", "тема темная amoled светлая оформление пресет кибер неон океан закат изумруд графит пастель"),
        en: ("Themes & presets", "theme dark amoled light appearance preset cyber neon ocean sunset emerald graphite pastel"),
        kk: ("Тақырыптар мен пресеттер", "тақырып қараңғы amoled ашық дизайн пресет кибер неон мұхит күн батуы зүбәржат графит пастель"),
        uk: ("Теми та пресети", "тема темна amoled світла оформлення пресет кібер неон океан захід смарагд графіт пастель"),
    },
    Entry {
        id: "wallpaper",
        section: "appearance",
        ru: ("Фон и обои", "фон обои картинка фото градиент размытие затемнение прозрачность"),
        en: ("Background & wallpaper", "background wallpaper image photo gradient blur dim opacity"),
        kk: ("Фон және тұсқағаз", "фон тұсқағаз сурет фото градиент бұлдырату қараңғылау тығыздық"),
        uk: ("Фон і шпалери", "фон шпалери картинка фото градієнт розмиття затемнення прозорість"),
    },
    Entry {
        id: "icons-custom",
        section: "appearance",
        ru: ("Наборы иконок и кастомные иконки", "иконки кастомные эмодзи фото вкладки набор"),
        en: ("Icon packs & custom tab icons", "icon icons pack custom emoji image photo tabs"),
        kk: ("Белгіше жинақтары", "белгіше иконка эмодзи сурет қойынды жинақ"),
        uk: ("Набори іконок і власні іконки", "іконки набір власні емодзі фото вкладки"),
    },
    Entry {
        id: "card-density",
        section: "appearance",
        ru: ("Карточки и скругление", "размер карточек компактные обычные просторные отступы плотность обводка рамка тень свечение скругление"),
        en: ("Cards & corner radius", "card density compact normal spacious padding radius corner border shadow glow"),
        kk: ("Карточкалар мен дөңгелектеу", "карточка өлшем ықшам қалыпты кең бұрыш жиек көлеңке жарқырау"),
        uk: ("Картки та заокруглення", "картка щільність компактний рамка тінь світіння заокруглення"),
    },
    Entry {
        id: "home-blocks",
        section: "home",
        ru: ("Блоки на главной и часы", "главная блоки часы секунды формат 24 12 репетитор помодоро заметки"),
        en: ("Home blocks & clock", "home blocks clock seconds 24h 12h tutor pomodoro notes"),
        kk: ("Басты бет блоктары және сағат", "басты бет сағат секунд репетитор помодоро жазбалар"),
        uk: ("Блоки головної та годинник", "головна блоки годинник секунди репетитор помодоро нотатки"),
    },
    Entry {
        id: "bells",
        section: "bells",
        ru: ("Звонки, уведомления и громкость", "звонки расписание уроки перемена уведомление будильник громкость звук"),
        en: ("Bells, alerts & volume", "bells schedule lesson break notification alarm volume sound"),
        kk: ("Қоңырау, хабарлама және дыбыс", "қоңырау кесте сабақ үзіліс хабарлама дабыл дыбыс"),
        uk: ("Дзвінки, сповіщення та гучність", "дзвінки розклад урок перерва сповіщення будильник гучність звук"),
    },
    Entry {
        id: "ai",
        section: "ai",
        ru: ("ИИ для расписания и сервер", "ии gemini расписание фото сервер url токен тест"),
        en: ("Schedule AI & server", "ai gemini schedule photo server url token test"),
        kk: ("Кестеге арналған ЖИ және сервер", "жи gemini кесте фото сервер url токен тест"),
        uk: ("ШІ для розкладу та сервер", "ші gemini розклад фото сервер url токен тест"),
    },
    Entry {
        id: "profile-data",
        section: "profile",
        ru: ("Профиль, язык, экспорт и импорт", "профиль никнейм заголовок язык экспорт импорт json сброс"),
        en: ("Profile, language, export & import", "profile nickname title language export import json reset"),
        kk: ("Профиль, тіл, экспорт және импорт", "профиль лақап атау тіл экспорт импорт json қалпына келтіру"),
        uk: ("Профіль, мова, експорт та імпорт", "профіль нікнейм заголовок мова експорт імпорт json скидання"),
    },
];

pub fn search_settings_localized(lang: &str, query: &str) -> Vec<SearchableSettingItem> {
    let q = query.trim().to_lowercase();
    if q.is_empty() {
        return vec![];
    }
    ENTRIES
        .iter()
        .filter_map(|e| {
            let (title, keywords) = match lang {
                "en" => e.en,
                "kk" => e.kk,
                "uk" => e.uk,
                _ => e.ru,
            };
            if title.to_lowercase().contains(&q) || keywords.to_lowercase().contains(&q) {
                Some(SearchableSettingItem {
                    id: e.id.to_string(),
                    section: e.section.to_string(),
                    title: title.to_string(),
                    keywords: keywords.to_string(),
                })
            } else {
                None
            }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_search_settings_all_languages() {
        assert!(!search_settings_localized("ru", "обои").is_empty());
        assert!(!search_settings_localized("en", "wallpaper").is_empty());
        assert!(!search_settings_localized("kk", "тұсқағаз").is_empty());
        assert!(!search_settings_localized("uk", "шпалери").is_empty());
    }
}
