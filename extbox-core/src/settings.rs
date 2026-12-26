use rusqlite::Connection;
use serde::{Deserialize, Serialize};

use crate::error::CoreError;
use crate::ext::{clean_user_ext, normalize_ext, validate_new_ext};
use crate::models::{ImportMode, ImportSummary, CATEGORY_COLUMNS};
use crate::{db, seed};

const SUPPORTED_VERSION: i64 = 1;

#[derive(Debug, Serialize, Deserialize)]
pub struct SettingsFile {
    pub version: Option<i64>,
    #[serde(default)]
    pub theme: Option<String>,
    #[serde(default)]
    pub custom: Vec<CustomFormatFile>,
    #[serde(default)]
    pub order: Vec<String>,
    #[serde(default)]
    pub pinned: Vec<String>,
    #[serde(default)]
    pub hidden: Vec<String>,
    #[serde(default)]
    pub edits: Vec<EditFile>,
}

#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct CustomFormatFile {
    pub name: String,
    pub ext: String,
    pub icon: String,
    pub color: i64,
}

#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct EditFile {
    pub ext: String,
    pub icon: String,
    pub color: i64,
}

struct Validated {
    theme: Option<String>,
    custom: Vec<CustomFormatFile>,
    order: Vec<String>,
    pinned: Vec<String>,
    hidden: Vec<String>,
    edits: Vec<EditFile>,
}

pub fn export_settings(conn: &Connection) -> Result<String, CoreError> {
    let sql = format!("SELECT {CATEGORY_COLUMNS} FROM categories ORDER BY sort_index ASC, id ASC");
    let mut stmt = conn.prepare(&sql)?;
    let categories: Vec<crate::models::Category> = stmt
        .query_map([], crate::models::Category::from_row)?
        .collect::<Result<Vec<_>, _>>()?;

    let custom = categories
        .iter()
        .filter(|c| !c.is_builtin)
        .map(|c| CustomFormatFile {
            name: c.name.clone(),
            ext: c.ext.clone(),
            icon: c.icon.clone(),
            color: c.color,
        })
        .collect();
    let order = categories.iter().map(|c| c.ext.clone()).collect();
    let pinned = categories
        .iter()
        .filter(|c| c.is_pinned)
        .map(|c| c.ext.clone())
        .collect();
    let hidden = categories
        .iter()
        .filter(|c| c.is_hidden)
        .map(|c| c.ext.clone())
        .collect();
    let edits = categories
        .iter()
        .filter(|c| c.is_builtin)
        .filter(|c| {
            seed::seed_entry(&c.ext)
                .map(|s| s.icon != c.icon || s.color != c.color)
                .unwrap_or(false)
        })
        .map(|c| EditFile {
            ext: c.ext.clone(),
            icon: c.icon.clone(),
            color: c.color,
        })
        .collect();

    let file = SettingsFile {
        version: Some(SUPPORTED_VERSION),
        theme: Some(db::get_setting(conn, "theme")?.unwrap_or_else(|| "system".to_string())),
        custom,
        order,
        pinned,
        hidden,
        edits,
    };
    serde_json::to_string_pretty(&file).map_err(|e| CoreError::invalid(e.to_string()))
}

fn validate_name(raw: &str) -> Result<String, CoreError> {
    let name = raw.trim();
    if name.is_empty() {
        return Err(CoreError::invalid("Name is required"));
    }
    if name.chars().count() > 20 {
        return Err(CoreError::invalid("Name is too long (max 20 characters)"));
    }
    Ok(name.to_string())
}

fn validate_icon(raw: &str) -> Result<String, CoreError> {
    let icon = raw.trim();
    if icon.is_empty() {
        return Err(CoreError::invalid("Icon is required"));
    }
    Ok(icon.to_string())
}

fn normalize_list_exts(raw: &[String]) -> Vec<String> {
    let mut out = Vec::new();
    for e in raw {
        let c = clean_user_ext(e);
        if c.is_empty() || c.chars().count() > 10 {
            continue;
        }
        if !c
            .chars()
            .all(|ch| ch.is_ascii_lowercase() || ch.is_ascii_digit())
        {
            continue;
        }
        let mapped = normalize_ext(&format!("x.{c}"));
        let val = if mapped.is_empty() { c } else { mapped };
        if !out.contains(&val) {
            out.push(val);
        }
    }
    out
}

fn parse_and_validate(json: &str) -> Result<Validated, CoreError> {
    let parsed: SettingsFile =
        serde_json::from_str(json).map_err(|_| CoreError::invalid("Invalid settings file"))?;
    let version = parsed
        .version
        .ok_or_else(|| CoreError::invalid("Invalid settings file"))?;
    if version > SUPPORTED_VERSION {
        return Err(CoreError::invalid("Update the app"));
    }
    if version < 1 {
        return Err(CoreError::invalid("Unsupported settings version"));
    }

    let mut custom = Vec::new();
    let mut seen = Vec::new();
    for c in parsed.custom {
        let ext = validate_new_ext(&c.ext)?;
        if seen.contains(&ext) {
            return Err(CoreError::invalid(format!("Duplicate extension: {ext}")));
        }
        let name = validate_name(&c.name)?;
        let icon = validate_icon(&c.icon)?;
        seen.push(ext.clone());
        custom.push(CustomFormatFile {
            name,
            ext,
            icon,
            color: c.color,
        });
    }

    let mut edits = Vec::new();
    for e in parsed.edits {
        let ext = validate_edit_ext(&e.ext)?;
        let icon = validate_icon(&e.icon).unwrap_or_else(|_| "file".to_string());
        edits.push(EditFile {
            ext,
            icon,
            color: e.color,
        });
    }

    Ok(Validated {
        theme: parsed.theme.filter(|t| !t.trim().is_empty()),
        custom,
        order: normalize_list_exts(&parsed.order),
        pinned: normalize_list_exts(&parsed.pinned),
        hidden: normalize_list_exts(&parsed.hidden),
        edits,
    })
}

fn validate_edit_ext(raw: &str) -> Result<String, CoreError> {
    let ext = clean_user_ext(raw);
    if ext.is_empty()
        || ext.chars().count() > 10
        || !ext
            .chars()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit())
    {
        return Err(CoreError::invalid(format!("Invalid extension: {raw}")));
    }
    let mapped = normalize_ext(&format!("x.{ext}"));
    Ok(if mapped.is_empty() { ext } else { mapped })
}

pub fn preview_import(json: &str) -> Result<ImportSummary, CoreError> {
    let v = parse_and_validate(json)?;
    let to_i32 = |n: usize| i32::try_from(n).unwrap_or(i32::MAX);
    Ok(ImportSummary {
        custom: to_i32(v.custom.len()),
        pinned: to_i32(v.pinned.len()),
        hidden: to_i32(v.hidden.len()),
        edits: to_i32(v.edits.len()),
    })
}

pub fn apply_import(conn: &mut Connection, json: &str, mode: ImportMode) -> Result<(), CoreError> {
    let v = parse_and_validate(json)?;
    let tx = conn.transaction()?;

    match mode {
        ImportMode::Merge => {
            for c in &v.custom {
                if !db::category_exists(&tx, &c.ext)? {
                    db::insert_custom_category(&tx, &c.name, &c.ext, &c.icon, c.color)?;
                }
            }
            for ext in &v.pinned {
                tx.execute("UPDATE categories SET is_pinned = 1 WHERE ext = ?1", [ext])?;
            }
            for ext in &v.hidden {
                tx.execute("UPDATE categories SET is_hidden = 1 WHERE ext = ?1", [ext])?;
            }
            for e in &v.edits {
                tx.execute(
                    "UPDATE categories SET icon = ?1, color = ?2 WHERE ext = ?3 AND is_builtin = 1",
                    rusqlite::params![e.icon, e.color, e.ext],
                )?;
            }
            if let Some(theme) = &v.theme {
                db::set_setting(&tx, "theme", theme)?;
            }
            // Current order is kept. New custom formats were appended at the end.
        }
        ImportMode::Replace => {
            tx.execute("DELETE FROM categories WHERE is_builtin = 0", [])?;
            tx.execute("UPDATE categories SET is_pinned = 0, is_hidden = 0", [])?;
            for c in &v.custom {
                if !db::category_exists(&tx, &c.ext)? {
                    db::insert_custom_category(&tx, &c.name, &c.ext, &c.icon, c.color)?;
                }
            }
            let mut ordered: Vec<String> = Vec::new();
            for ext in &v.order {
                if !ordered.contains(ext) && db::category_exists(&tx, ext)? {
                    ordered.push(ext.clone());
                }
            }
            // Append all remaining categories not listed in order.
            let mut stmt =
                tx.prepare("SELECT ext FROM categories ORDER BY sort_index ASC, id ASC")?;
            let all: Vec<String> = stmt
                .query_map([], |r| r.get(0))?
                .collect::<Result<Vec<_>, _>>()?;
            drop(stmt);
            for ext in all {
                if !ordered.contains(&ext) {
                    ordered.push(ext);
                }
            }
            for (i, ext) in ordered.iter().enumerate() {
                tx.execute(
                    "UPDATE categories SET sort_index = ?1 WHERE ext = ?2",
                    rusqlite::params![i as i32, ext],
                )?;
            }
            for ext in &v.pinned {
                tx.execute("UPDATE categories SET is_pinned = 1 WHERE ext = ?1", [ext])?;
            }
            for ext in &v.hidden {
                tx.execute("UPDATE categories SET is_hidden = 1 WHERE ext = ?1", [ext])?;
            }
            for e in &v.edits {
                tx.execute(
                    "UPDATE categories SET icon = ?1, color = ?2 WHERE ext = ?3 AND is_builtin = 1",
                    rusqlite::params![e.icon, e.color, e.ext],
                )?;
            }
            if let Some(theme) = &v.theme {
                db::set_setting(&tx, "theme", theme)?;
            }
        }
    }
    tx.commit()?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::models::CATEGORY_COLUMNS;

    fn categories(conn: &Connection) -> Vec<crate::models::Category> {
        let sql =
            format!("SELECT {CATEGORY_COLUMNS} FROM categories ORDER BY sort_index ASC, id ASC");
        let mut stmt = conn.prepare(&sql).unwrap();
        stmt.query_map([], crate::models::Category::from_row)
            .unwrap()
            .map(|r| r.unwrap())
            .collect()
    }

    fn fresh() -> (tempfile::TempDir, Connection) {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("test.db");
        let conn = db::open(path.to_str().unwrap()).unwrap();
        (dir, conn)
    }

    #[test]
    fn export_replace_round_trip() {
        let (_d1, a) = fresh();
        db::insert_custom_category(&a, "Books", "epub", "book", 0xFF112233).unwrap();
        a.execute("UPDATE categories SET is_pinned = 1 WHERE ext = 'pdf'", [])
            .unwrap();
        a.execute("UPDATE categories SET is_hidden = 1 WHERE ext = 'apk'", [])
            .unwrap();
        a.execute(
            "UPDATE categories SET icon = 'star', color = 7 WHERE ext = 'pdf'",
            [],
        )
        .unwrap();
        db::set_setting(&a, "theme", "dark").unwrap();
        let json = export_settings(&a).unwrap();

        // Preview on a fresh DB.
        let summary = preview_import(&json).unwrap();
        assert_eq!(summary.custom, 1);
        assert_eq!(summary.pinned, 1);
        assert_eq!(summary.hidden, 1);
        assert_eq!(summary.edits, 1);

        let (_d2, mut b) = fresh();
        apply_import(&mut b, &json, ImportMode::Replace).unwrap();
        let ca = categories(&a);
        let cb = categories(&b);
        assert_eq!(ca.len(), cb.len());
        for (x, y) in ca.iter().zip(cb.iter()) {
            assert_eq!(x.ext, y.ext);
            assert_eq!(x.name, y.name);
            assert_eq!(x.icon, y.icon);
            assert_eq!(x.color, y.color);
            assert_eq!(x.is_builtin, y.is_builtin);
            assert_eq!(x.is_pinned, y.is_pinned);
            assert_eq!(x.is_hidden, y.is_hidden);
            assert_eq!(x.sort_index, y.sort_index);
        }
        assert_eq!(
            db::get_setting(&b, "theme").unwrap().as_deref(),
            Some("dark")
        );
    }

    #[test]
    fn bad_inputs_are_invalid() {
        assert!(preview_import("{not json").is_err());
        assert!(preview_import("{}").is_err());
        assert!(preview_import(r#"{"version": 99}"#)
            .unwrap_err()
            .to_string()
            .contains("Update the app"));
        assert!(preview_import(r#"{"version": 0}"#).is_err());
        assert!(preview_import(
            r#"{"version":1,"custom":[{"name":"A","ext":"x1","icon":"file","color":1},{"name":"B","ext":"X1","icon":"file","color":1}]}"#
        )
        .is_err());
        assert!(preview_import(
            r#"{"version":1,"custom":[{"name":"A","ext":"jpeg","icon":"file","color":1}]}"#
        )
        .unwrap_err()
        .to_string()
        .contains("Use jpg"));
        assert!(preview_import(
            r#"{"version":1,"custom":[{"name":"","ext":"abc","icon":"file","color":1}]}"#
        )
        .is_err());
    }

    #[test]
    fn merge_adds_without_removing() {
        let (_d, mut conn) = fresh();
        db::insert_custom_category(&conn, "Books", "epub", "book", 1).unwrap();
        let json = r#"{"version":1,"custom":[{"name":"Logs","ext":"log","icon":"text","color":2}],"pinned":["mp3"],"hidden":["apk"]}"#;
        apply_import(&mut conn, json, ImportMode::Merge).unwrap();
        let cats = categories(&conn);
        assert_eq!(cats.len(), 14);
        assert!(cats.iter().any(|c| c.ext == "epub"));
        assert!(cats.iter().any(|c| c.ext == "log"));
        let mp3 = cats.iter().find(|c| c.ext == "mp3").unwrap();
        assert!(mp3.is_pinned);
        let apk = cats.iter().find(|c| c.ext == "apk").unwrap();
        assert!(apk.is_hidden);
        let log = cats.iter().find(|c| c.ext == "log").unwrap();
        assert_eq!(log.sort_index, 13);
    }

    #[test]
    fn replace_drops_custom_and_rebuilds_order() {
        let (_d, mut conn) = fresh();
        db::insert_custom_category(&conn, "Books", "epub", "book", 1).unwrap();
        let json = r#"{"version":1,"custom":[{"name":"Logs","ext":"log","icon":"text","color":2}],"order":["log","apk","pdf"],"hidden":["txt"]}"#;
        apply_import(&mut conn, json, ImportMode::Replace).unwrap();
        let cats = categories(&conn);
        assert!(!cats.iter().any(|c| c.ext == "epub"));
        assert_eq!(cats[0].ext, "log");
        assert_eq!(cats[1].ext, "apk");
        assert_eq!(cats[2].ext, "pdf");
        assert_eq!(cats.len(), 13);
        let txt = cats.iter().find(|c| c.ext == "txt").unwrap();
        assert!(txt.is_hidden);
        // All sort indexes are unique and sequential.
        for (i, c) in cats.iter().enumerate() {
            assert_eq!(c.sort_index, i as i32);
        }
    }
}
