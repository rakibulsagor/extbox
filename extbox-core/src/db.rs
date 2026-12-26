use std::path::Path;
use std::time::Duration;

use rusqlite::Connection;

use crate::error::CoreError;
use crate::seed;

const MIGRATION_1: &str = r#"
CREATE TABLE IF NOT EXISTS categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    ext TEXT NOT NULL UNIQUE,
    icon TEXT NOT NULL,
    color INTEGER NOT NULL,
    is_builtin INTEGER NOT NULL DEFAULT 0,
    is_hidden INTEGER NOT NULL DEFAULT 0,
    is_pinned INTEGER NOT NULL DEFAULT 0,
    sort_index INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS files (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    path TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    ext TEXT NOT NULL,
    size_bytes INTEGER NOT NULL,
    modified_at INTEGER NOT NULL,
    last_seen INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_files_ext ON files(ext);
CREATE INDEX IF NOT EXISTS idx_files_last_seen ON files(last_seen);
"#;

pub fn open(path: &str) -> Result<Connection, CoreError> {
    if path != ":memory:" {
        if let Some(parent) = Path::new(path).parent() {
            if !parent.as_os_str().is_empty() {
                std::fs::create_dir_all(parent)?;
            }
        }
    }
    let mut conn = Connection::open(path)?;
    conn.busy_timeout(Duration::from_secs(10))?;
    conn.execute_batch(
        "PRAGMA journal_mode=WAL;
         PRAGMA synchronous=NORMAL;
         PRAGMA foreign_keys=ON;",
    )?;
    migrate(&mut conn)?;
    seed::seed(&conn)?;
    Ok(conn)
}

pub fn migrate(conn: &mut Connection) -> Result<(), CoreError> {
    let version: i64 = conn.query_row("PRAGMA user_version", [], |r| r.get(0))?;
    if version < 1 {
        let tx = conn.transaction()?;
        tx.execute_batch(MIGRATION_1)?;
        tx.pragma_update(None, "user_version", 1)?;
        tx.commit()?;
    }
    Ok(())
}

pub fn get_setting(conn: &Connection, key: &str) -> Result<Option<String>, CoreError> {
    let mut stmt = conn.prepare("SELECT value FROM settings WHERE key = ?1")?;
    let mut rows = stmt.query([key])?;
    if let Some(row) = rows.next()? {
        Ok(Some(row.get(0)?))
    } else {
        Ok(None)
    }
}

pub fn set_setting(conn: &Connection, key: &str, value: &str) -> Result<(), CoreError> {
    conn.execute(
        "INSERT INTO settings(key, value) VALUES(?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        rusqlite::params![key, value],
    )?;
    Ok(())
}

pub fn next_sort_index(conn: &Connection) -> Result<i32, CoreError> {
    let max: i64 = conn.query_row(
        "SELECT COALESCE(MAX(sort_index), -1) FROM categories",
        [],
        |r| r.get(0),
    )?;
    Ok((max + 1) as i32)
}

pub fn category_exists(conn: &Connection, ext: &str) -> Result<bool, CoreError> {
    let count: i64 = conn.query_row(
        "SELECT COUNT(*) FROM categories WHERE ext = ?1",
        [ext],
        |r| r.get(0),
    )?;
    Ok(count > 0)
}

/// Insert a custom category at the end of the order.
pub fn insert_custom_category(
    conn: &Connection,
    name: &str,
    ext: &str,
    icon: &str,
    color: i64,
) -> Result<i64, CoreError> {
    let sort_index = next_sort_index(conn)?;
    conn.execute(
        "INSERT INTO categories(name, ext, icon, color, is_builtin, is_hidden, is_pinned, sort_index)
         VALUES(?1, ?2, ?3, ?4, 0, 0, 0, ?5)",
        rusqlite::params![name, ext, icon, color, sort_index],
    )?;
    Ok(conn.last_insert_rowid())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::models::CATEGORY_COLUMNS;

    #[test]
    fn migrate_twice_is_ok() {
        let mut conn = Connection::open_in_memory().unwrap();
        migrate(&mut conn).unwrap();
        migrate(&mut conn).unwrap();
        let v: i64 = conn
            .query_row("PRAGMA user_version", [], |r| r.get(0))
            .unwrap();
        assert_eq!(v, 1);
    }

    #[test]
    fn seed_inserts_twelve_once() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("test.db");
        let conn = open(path.to_str().unwrap()).unwrap();
        let n: i64 = conn
            .query_row("SELECT COUNT(*) FROM categories", [], |r| r.get(0))
            .unwrap();
        assert_eq!(n, 12);
        seed::seed(&conn).unwrap();
        let n: i64 = conn
            .query_row("SELECT COUNT(*) FROM categories", [], |r| r.get(0))
            .unwrap();
        assert_eq!(n, 12);
        let first: (String, i32) = conn
            .query_row(
                &format!(
                    "SELECT ext, sort_index FROM categories ORDER BY {CATEGORY_COLUMNS} LIMIT 1"
                ),
                [],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .unwrap();
        assert_eq!(first, ("pdf".to_string(), 0));
        let last: (String, i32) = conn
            .query_row(
                "SELECT ext, sort_index FROM categories ORDER BY sort_index DESC LIMIT 1",
                [],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .unwrap();
        assert_eq!(last, ("apk".to_string(), 11));
    }
}
