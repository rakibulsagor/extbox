use std::path::Path;

use rusqlite::Connection;

use crate::error::CoreError;
use crate::ext::normalize_ext;
use crate::models::FileEntry;

pub fn get_file(conn: &Connection, path: &str) -> Result<Option<FileEntry>, CoreError> {
    let mut stmt = conn.prepare(
        "SELECT id, path, name, ext, size_bytes, modified_at FROM files WHERE path = ?1",
    )?;
    let mut rows = stmt.query([path])?;
    if let Some(row) = rows.next()? {
        Ok(Some(FileEntry {
            id: row.get(0)?,
            path: row.get(1)?,
            name: row.get(2)?,
            ext: row.get(3)?,
            size_bytes: row.get(4)?,
            modified_at: row.get(5)?,
        }))
    } else {
        Ok(None)
    }
}

pub fn rename_file(conn: &Connection, path: &str, new_name: &str) -> Result<FileEntry, CoreError> {
    if new_name.trim().is_empty() {
        return Err(CoreError::invalid("File name cannot be empty"));
    }
    if new_name.contains('/') || new_name.contains('\\') || new_name.contains('\0') {
        return Err(CoreError::invalid("File name cannot contain a slash"));
    }
    if new_name == "." || new_name == ".." {
        return Err(CoreError::invalid("Invalid file name"));
    }

    let source = Path::new(path);
    let meta = match std::fs::metadata(source) {
        Ok(m) => m,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => {
            return Err(CoreError::not_found("File no longer exists"));
        }
        Err(e) => return Err(CoreError::from(e)),
    };
    if !meta.is_file() {
        return Err(CoreError::invalid("Not a file"));
    }
    let parent = source
        .parent()
        .ok_or_else(|| CoreError::invalid("Invalid file path"))?;
    let target = parent.join(new_name);
    let target_str = target.to_string_lossy().to_string();
    if target_str != path && target.exists() {
        return Err(CoreError::conflict("A file with that name already exists"));
    }

    std::fs::rename(source, &target)?;

    let ext = normalize_ext(new_name);
    let tx = conn.unchecked_transaction()?;
    let updated = tx.execute(
        "UPDATE files SET path = ?1, name = ?2, ext = ?3 WHERE path = ?4",
        rusqlite::params![target_str, new_name, ext, path],
    )?;
    if updated == 0 {
        tx.execute(
            "INSERT INTO files(path, name, ext, size_bytes, modified_at, last_seen)
             VALUES(?1, ?2, ?3, ?4, ?5, 0)",
            rusqlite::params![
                target_str,
                new_name,
                ext,
                meta.len() as i64,
                modified_epoch_ms(&meta)
            ],
        )?;
    }
    tx.commit()?;
    get_file(conn, &target_str)?
        .ok_or_else(|| CoreError::not_found("Renamed file is not in the index"))
}

fn modified_epoch_ms(meta: &std::fs::Metadata) -> i64 {
    meta.modified()
        .ok()
        .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

pub fn delete_file(conn: &Connection, path: &str) -> Result<(), CoreError> {
    match std::fs::remove_file(path) {
        Ok(()) => {}
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => {}
        Err(e) => return Err(CoreError::from(e)),
    }
    conn.execute("DELETE FROM files WHERE path = ?1", [path])?;
    Ok(())
}

pub fn forget_file(conn: &Connection, path: &str) -> Result<(), CoreError> {
    conn.execute("DELETE FROM files WHERE path = ?1", [path])?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::db;

    fn setup() -> (tempfile::TempDir, Connection, String) {
        let dir = tempfile::tempdir().unwrap();
        let db_path = dir.path().join("test.db");
        let conn = db::open(db_path.to_str().unwrap()).unwrap();
        let file = dir.path().join("photo.JPG");
        std::fs::write(&file, "hello").unwrap();
        let path = file.to_string_lossy().to_string();
        conn.execute(
            "INSERT INTO files(path, name, ext, size_bytes, modified_at, last_seen)
             VALUES(?1, 'photo.JPG', 'jpg', 5, 1, 1)",
            [&path],
        )
        .unwrap();
        (dir, conn, path)
    }

    #[test]
    fn rename_updates_disk_and_row() {
        let (dir, conn, path) = setup();
        let entry = rename_file(&conn, &path, "notes.PDF").unwrap();
        assert_eq!(entry.name, "notes.PDF");
        assert_eq!(entry.ext, "pdf");
        assert!(entry.path.ends_with("notes.PDF"));
        assert!(!Path::new(&path).exists());
        assert!(Path::new(&entry.path).exists());
        let old: i64 = conn
            .query_row("SELECT COUNT(*) FROM files WHERE path = ?1", [&path], |r| {
                r.get(0)
            })
            .unwrap();
        assert_eq!(old, 0);
        drop(dir);
    }

    #[test]
    fn rename_conflict() {
        let (dir, conn, path) = setup();
        std::fs::write(dir.path().join("exists.txt"), "x").unwrap();
        let err = rename_file(&conn, &path, "exists.txt").unwrap_err();
        assert!(matches!(err, CoreError::Conflict { .. }));
        // Source unchanged.
        assert!(Path::new(&path).exists());
    }

    #[test]
    fn rename_invalid_and_missing() {
        let (dir, conn, path) = setup();
        assert!(matches!(
            rename_file(&conn, &path, "").unwrap_err(),
            CoreError::Invalid { .. }
        ));
        assert!(matches!(
            rename_file(&conn, &path, "a/b").unwrap_err(),
            CoreError::Invalid { .. }
        ));
        let missing = dir.path().join("missing.txt");
        assert!(matches!(
            rename_file(&conn, missing.to_str().unwrap(), "x.txt").unwrap_err(),
            CoreError::NotFound { .. }
        ));
    }

    #[test]
    fn delete_twice_is_ok() {
        let (dir, conn, path) = setup();
        delete_file(&conn, &path).unwrap();
        assert!(!Path::new(&path).exists());
        delete_file(&conn, &path).unwrap();
        let n: i64 = conn
            .query_row("SELECT COUNT(*) FROM files", [], |r| r.get(0))
            .unwrap();
        assert_eq!(n, 0);
        drop(dir);
    }
}
