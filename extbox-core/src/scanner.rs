use std::path::Path;
use std::sync::mpsc;
use std::time::UNIX_EPOCH;

use jwalk::WalkDir;
use rusqlite::params;

use crate::error::CoreError;
use crate::ext::normalize_ext;
use crate::{db, ScanListener};

const BATCH_SIZE: usize = 2000;
const COMMIT_EVERY: u64 = 5000;
const PROGRESS_EVERY: i64 = 500;

struct FileRow {
    path: String,
    name: String,
    ext: String,
    size_bytes: i64,
    modified_at: i64,
}

enum Msg {
    Batch(Vec<FileRow>),
    End { ok: bool },
}

const UPSERT_SQL: &str = "INSERT INTO files(path,name,ext,size_bytes,modified_at,last_seen)
     VALUES(?,?,?,?,?,?)
     ON CONFLICT(path) DO UPDATE SET
       name=excluded.name, ext=excluded.ext,
       size_bytes=excluded.size_bytes,
       modified_at=excluded.modified_at,
       last_seen=excluded.last_seen";

fn should_prune(path_str: &str, name: &str, show_hidden: bool) -> bool {
    path_str.ends_with("Android/data")
        || path_str.ends_with("Android/obb")
        || (!show_hidden && name.starts_with('.'))
}

fn write_rows(db_path: &str, generation: i64, rx: mpsc::Receiver<Msg>) -> Result<(), CoreError> {
    let mut conn = db::open(db_path)?;
    let mut tx = conn.transaction()?;
    let mut stmt = tx.prepare(UPSERT_SQL)?;
    let mut pending: u64 = 0;
    for msg in rx {
        match msg {
            Msg::Batch(rows) => {
                for row in rows {
                    stmt.execute(params![
                        row.path,
                        row.name,
                        row.ext,
                        row.size_bytes,
                        row.modified_at,
                        generation
                    ])?;
                    pending += 1;
                    if pending >= COMMIT_EVERY {
                        drop(stmt);
                        tx.commit()?;
                        tx = conn.transaction()?;
                        stmt = tx.prepare(UPSERT_SQL)?;
                        pending = 0;
                    }
                }
            }
            Msg::End { ok } => {
                drop(stmt);
                if ok {
                    tx.execute("DELETE FROM files WHERE last_seen < ?1", [generation])?;
                    tx.commit()?;
                } else {
                    tx.rollback()?;
                }
                return Ok(());
            }
        }
    }
    // Sender dropped without End: roll back.
    drop(stmt);
    tx.rollback()?;
    Ok(())
}

pub fn scan(
    db_path: &str,
    roots: Vec<String>,
    show_hidden: bool,
    listener: &dyn ScanListener,
) -> Result<i64, CoreError> {
    let conn = db::open(db_path)?;
    let prev: i64 = db::get_setting(&conn, "scan_generation")?
        .and_then(|v| v.parse::<i64>().ok())
        .unwrap_or(0);
    let generation = prev + 1;
    db::set_setting(&conn, "scan_generation", &generation.to_string())?;
    drop(conn);

    let (tx, rx) = mpsc::channel::<Msg>();
    let writer_db = db_path.to_string();
    let writer = std::thread::Builder::new()
        .name("extbox-scan-writer".into())
        .spawn(move || write_rows(&writer_db, generation, rx))
        .map_err(|e| CoreError::io(format!("Cannot start scan writer: {e}")))?;

    let mut total: i64 = 0;
    let mut send_failed = false;

    for root in &roots {
        if !Path::new(root).exists() {
            log::warn!("ExtBox: scan root missing: {root}");
            continue;
        }
        let walker = WalkDir::new(root).skip_hidden(false).process_read_dir(
            move |_depth, _path, _state, children| {
                for entry in children.iter_mut().flatten() {
                    if entry.file_type().is_dir() {
                        let name = entry.file_name().to_string_lossy().to_string();
                        let path_str = entry.path().to_string_lossy().replace('\\', "/");
                        if should_prune(&path_str, &name, show_hidden) {
                            entry.read_children_path = None;
                        }
                    }
                }
            },
        );

        let mut batch: Vec<FileRow> = Vec::with_capacity(BATCH_SIZE);
        for result in walker {
            let entry = match result {
                Ok(e) => e,
                Err(e) => {
                    log::warn!("ExtBox: scan error: {e}");
                    continue;
                }
            };
            if !entry.file_type().is_file() {
                continue;
            }
            let meta = match entry.metadata() {
                Ok(m) => m,
                Err(e) => {
                    log::warn!("ExtBox: metadata error: {e}");
                    continue;
                }
            };
            let path_str = entry.path().to_string_lossy().to_string();
            let name = entry.file_name().to_string_lossy().to_string();
            let ext = normalize_ext(&name);
            let modified_at = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| d.as_millis() as i64)
                .unwrap_or(0);
            batch.push(FileRow {
                path: path_str,
                name,
                ext,
                size_bytes: meta.len() as i64,
                modified_at,
            });
            total += 1;
            if total % PROGRESS_EVERY == 0 {
                listener.on_progress(total);
            }
            if batch.len() >= BATCH_SIZE {
                let chunk = std::mem::replace(&mut batch, Vec::with_capacity(BATCH_SIZE));
                if tx.send(Msg::Batch(chunk)).is_err() {
                    send_failed = true;
                    break;
                }
            }
        }
        if send_failed {
            break;
        }
        if !batch.is_empty() && tx.send(Msg::Batch(batch)).is_err() {
            send_failed = true;
            break;
        }
    }

    if send_failed {
        drop(tx);
        let _ = writer.join();
        return Err(CoreError::io(
            "Scan writer stopped before the walk finished",
        ));
    }

    let _ = tx.send(Msg::End { ok: true });
    drop(tx);
    match writer.join() {
        Ok(Ok(())) => {
            listener.on_done(total);
            Ok(total)
        }
        Ok(Err(e)) => Err(e),
        Err(_) => Err(CoreError::io("Scan writer stopped unexpectedly")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::path::PathBuf;
    use std::sync::atomic::{AtomicI64, Ordering};
    use std::sync::Arc;

    struct TestListener {
        done: AtomicI64,
    }

    impl ScanListener for TestListener {
        fn on_progress(&self, _files_seen: i64) {}
        fn on_done(&self, total: i64) {
            self.done.store(total, Ordering::SeqCst);
        }
        fn on_error(&self, _message: String) {}
    }

    fn touch(path: &PathBuf, content: &str) {
        fs::create_dir_all(path.parent().unwrap()).unwrap();
        fs::write(path, content).unwrap();
    }

    fn make_tree(root: &Path) {
        touch(&root.join("a.pdf"), "1234");
        touch(&root.join("b.JPG"), "12");
        touch(&root.join("sub/c.mp4"), "1");
        touch(&root.join(".hidden/secret.txt"), "x");
        touch(&root.join("Android/data/com.app/keep.bin"), "x");
        touch(&root.join("Android/obb/com.app/keep2.bin"), "x");
        touch(&root.join("Android/media/com.app/show.png"), "x");
    }

    fn ids(conn: &rusqlite::Connection) -> Vec<(String, i64)> {
        let mut stmt = conn
            .prepare("SELECT path, id FROM files ORDER BY path")
            .unwrap();
        let rows = stmt.query_map([], |r| Ok((r.get(0)?, r.get(1)?))).unwrap();
        rows.map(|r| r.unwrap()).collect()
    }

    #[test]
    fn scan_counts_prunes_and_updates() {
        let dir = tempfile::tempdir().unwrap();
        let db_path = dir.path().join("test.db");
        let db_str = db_path.to_str().unwrap();
        let storage = dir.path().join("storage");
        make_tree(&storage);

        let listener = Arc::new(TestListener {
            done: AtomicI64::new(-1),
        });
        let total = scan(
            db_str,
            vec![storage.to_str().unwrap().to_string()],
            false,
            listener.as_ref(),
        )
        .unwrap();
        assert_eq!(total, 4);
        assert_eq!(listener.done.load(Ordering::SeqCst), 4);

        let conn = db::open(db_str).unwrap();
        let mut paths: Vec<String> = ids(&conn).into_iter().map(|(p, _)| p).collect();
        paths.sort();
        assert_eq!(paths.len(), 4);
        assert!(paths.iter().any(|p| p.ends_with("a.pdf")));
        assert!(paths.iter().any(|p| p.ends_with("b.JPG")));
        assert!(paths.iter().any(|p| p.ends_with("c.mp4")));
        assert!(paths.iter().any(|p| p.ends_with("show.png")));
        assert!(!paths.iter().any(|p| p.contains(".hidden")));
        assert!(!paths.iter().any(|p| p.contains("Android/data")));
        assert!(!paths.iter().any(|p| p.contains("Android/obb")));
        let ext: String = conn
            .query_row("SELECT ext FROM files WHERE name = 'b.JPG'", [], |r| {
                r.get(0)
            })
            .unwrap();
        assert_eq!(ext, "jpg");
        let first_ids = ids(&conn);

        // Second scan with unchanged tree keeps ids.
        scan(
            db_str,
            vec![storage.to_str().unwrap().to_string()],
            false,
            listener.as_ref(),
        )
        .unwrap();
        let conn = db::open(db_str).unwrap();
        assert_eq!(first_ids, ids(&conn));

        // Hidden folder included when show_hidden is true.
        scan(
            db_str,
            vec![storage.to_str().unwrap().to_string()],
            true,
            listener.as_ref(),
        )
        .unwrap();
        let conn = db::open(db_str).unwrap();
        let n: i64 = conn
            .query_row("SELECT COUNT(*) FROM files", [], |r| r.get(0))
            .unwrap();
        assert_eq!(n, 5);

        // Delete a file, scan again: row disappears.
        fs::remove_file(storage.join("a.pdf")).unwrap();
        let total = scan(
            db_str,
            vec![storage.to_str().unwrap().to_string()],
            true,
            listener.as_ref(),
        )
        .unwrap();
        assert_eq!(total, 4);
        let conn = db::open(db_str).unwrap();
        let gone: i64 = conn
            .query_row("SELECT COUNT(*) FROM files WHERE name = 'a.pdf'", [], |r| {
                r.get(0)
            })
            .unwrap();
        assert_eq!(gone, 0);
        let gen: String = db::get_setting(&conn, "scan_generation").unwrap().unwrap();
        assert_eq!(gen, "4");
    }
}
