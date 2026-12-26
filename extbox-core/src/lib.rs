mod db;
mod error;
mod ext;
mod fileops;
mod models;
mod scanner;
mod seed;
mod settings;

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};

use rusqlite::Connection;

pub use error::CoreError;
pub use models::{
    Category, CategoryWithCount, ExtraGroup, FileEntry, ImportMode, ImportSummary, SortDir,
    SortField,
};

use models::CATEGORY_COLUMNS;

uniffi::setup_scaffolding!();

#[uniffi::export]
pub fn hello(name: String) -> String {
    format!("Hello {name} from Rust")
}

#[cfg(target_os = "android")]
#[uniffi::export]
pub fn init_logging() {
    android_logger::init_once(
        android_logger::Config::default()
            .with_max_level(log::LevelFilter::Info)
            .with_tag("ExtBox"),
    );
}

#[cfg(not(target_os = "android"))]
#[uniffi::export]
pub fn init_logging() {}

#[uniffi::export(with_foreign)]
pub trait ScanListener: Send + Sync {
    fn on_progress(&self, files_seen: i64);
    fn on_done(&self, total: i64);
    fn on_error(&self, message: String);
}

struct ScanGuard(Arc<AtomicBool>);

impl Drop for ScanGuard {
    fn drop(&mut self) {
        self.0.store(false, Ordering::SeqCst);
    }
}

#[derive(uniffi::Object)]
pub struct Core {
    db_path: String,
    conn: Mutex<Connection>,
    scanning: Arc<AtomicBool>,
}

fn escape_like(query: &str) -> String {
    let mut out = String::with_capacity(query.len());
    for ch in query.chars() {
        match ch {
            '\\' | '%' | '_' => {
                out.push('\\');
                out.push(ch);
            }
            _ => out.push(ch),
        }
    }
    out
}

#[uniffi::export]
impl Core {
    #[uniffi::constructor]
    pub fn new(db_path: String) -> Result<Arc<Self>, CoreError> {
        let conn = db::open(&db_path)?;
        Ok(Arc::new(Core {
            db_path,
            conn: Mutex::new(conn),
            scanning: Arc::new(AtomicBool::new(false)),
        }))
    }

    pub fn start_scan(
        &self,
        roots: Vec<String>,
        show_hidden: bool,
        listener: Arc<dyn ScanListener>,
    ) {
        if self.scanning.swap(true, Ordering::SeqCst) {
            return;
        }
        let db_path = self.db_path.clone();
        let flag = self.scanning.clone();
        let thread_listener = listener.clone();
        let spawned = std::thread::Builder::new()
            .name("extbox-scan".into())
            .spawn(move || {
                let _guard = ScanGuard(flag);
                if let Err(e) =
                    scanner::scan(&db_path, roots, show_hidden, thread_listener.as_ref())
                {
                    log::error!("ExtBox: scan failed: {e}");
                    thread_listener.on_error(e.to_string());
                }
            });
        if spawned.is_err() {
            self.scanning.store(false, Ordering::SeqCst);
            listener.on_error("Could not start the scan".to_string());
        }
    }

    // home

    pub fn visible_categories(&self) -> Result<Vec<CategoryWithCount>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let mut counts = std::collections::HashMap::<String, i64>::new();
        {
            let mut stmt = conn.prepare("SELECT ext, COUNT(*) FROM files GROUP BY ext")?;
            let rows = stmt.query_map([], |r| Ok((r.get::<_, String>(0)?, r.get::<_, i64>(1)?)))?;
            for row in rows {
                let (ext, count) = row?;
                counts.insert(ext, count);
            }
        }
        let sql = format!(
            "SELECT {CATEGORY_COLUMNS} FROM categories WHERE is_hidden = 0
             ORDER BY is_pinned DESC, sort_index ASC, id ASC"
        );
        let mut stmt = conn.prepare(&sql)?;
        let cats = stmt
            .query_map([], Category::from_row)?
            .collect::<Result<Vec<_>, _>>()?;
        Ok(cats
            .into_iter()
            .map(|category| {
                let count = counts.get(&category.ext).copied().unwrap_or(0);
                CategoryWithCount { category, count }
            })
            .collect())
    }

    pub fn hidden_categories(&self) -> Result<Vec<Category>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let sql = format!(
            "SELECT {CATEGORY_COLUMNS} FROM categories WHERE is_hidden = 1
             ORDER BY sort_index ASC, id ASC"
        );
        let mut stmt = conn.prepare(&sql)?;
        let cats = stmt
            .query_map([], Category::from_row)?
            .collect::<Result<Vec<_>, _>>()?;
        Ok(cats)
    }

    pub fn extras_count(&self) -> Result<i64, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let count: i64 = conn.query_row(
            "SELECT COUNT(*) FROM files WHERE ext NOT IN (SELECT ext FROM categories)",
            [],
            |r| r.get(0),
        )?;
        Ok(count)
    }

    pub fn extra_groups(&self) -> Result<Vec<ExtraGroup>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let mut stmt = conn.prepare(
            "SELECT ext, COUNT(*), SUM(size_bytes) FROM files
             WHERE ext NOT IN (SELECT ext FROM categories)
             GROUP BY ext ORDER BY COUNT(*) DESC, ext ASC",
        )?;
        let groups = stmt
            .query_map([], |r| {
                Ok(ExtraGroup {
                    ext: r.get(0)?,
                    count: r.get(1)?,
                    total_bytes: r.get::<_, Option<i64>>(2)?.unwrap_or(0),
                })
            })?
            .collect::<Result<Vec<_>, _>>()?;
        Ok(groups)
    }

    // files

    pub fn list_files(
        &self,
        ext: String,
        query: String,
        sort: SortField,
        dir: SortDir,
        limit: i64,
        offset: i64,
    ) -> Result<Vec<FileEntry>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let order_col = match sort {
            SortField::Name => "name COLLATE NOCASE",
            SortField::Date => "modified_at",
            SortField::Size => "size_bytes",
        };
        let order_dir = match dir {
            SortDir::Asc => "ASC",
            SortDir::Desc => "DESC",
        };
        let limit = limit.max(0);
        let offset = offset.max(0);
        let ext = ext.trim().trim_start_matches('.').to_ascii_lowercase();
        let q = query.trim();

        let mut rows_out = Vec::new();
        if q.is_empty() {
            let sql = format!(
                "SELECT id, path, name, ext, size_bytes, modified_at FROM files
                 WHERE ext = ?1 ORDER BY {order_col} {order_dir}, id {order_dir}
                 LIMIT ?2 OFFSET ?3"
            );
            let mut stmt = conn.prepare(&sql)?;
            let rows = stmt.query_map(rusqlite::params![ext, limit, offset], |r| {
                Ok(FileEntry {
                    id: r.get(0)?,
                    path: r.get(1)?,
                    name: r.get(2)?,
                    ext: r.get(3)?,
                    size_bytes: r.get(4)?,
                    modified_at: r.get(5)?,
                })
            })?;
            for row in rows {
                rows_out.push(row?);
            }
        } else {
            let pattern = format!("%{}%", escape_like(q));
            let sql = format!(
                "SELECT id, path, name, ext, size_bytes, modified_at FROM files
                 WHERE ext = ?1 AND name LIKE ?2 ESCAPE '\\'
                 ORDER BY {order_col} {order_dir}, id {order_dir}
                 LIMIT ?3 OFFSET ?4"
            );
            let mut stmt = conn.prepare(&sql)?;
            let rows = stmt.query_map(rusqlite::params![ext, pattern, limit, offset], |r| {
                Ok(FileEntry {
                    id: r.get(0)?,
                    path: r.get(1)?,
                    name: r.get(2)?,
                    ext: r.get(3)?,
                    size_bytes: r.get(4)?,
                    modified_at: r.get(5)?,
                })
            })?;
            for row in rows {
                rows_out.push(row?);
            }
        }
        Ok(rows_out)
    }

    pub fn count_files(&self, ext: String, query: String) -> Result<i64, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let ext = ext.trim().trim_start_matches('.').to_ascii_lowercase();
        let q = query.trim();
        let count: i64 = if q.is_empty() {
            conn.query_row("SELECT COUNT(*) FROM files WHERE ext = ?1", [ext], |r| {
                r.get(0)
            })?
        } else {
            let pattern = format!("%{}%", escape_like(q));
            conn.query_row(
                "SELECT COUNT(*) FROM files WHERE ext = ?1 AND name LIKE ?2 ESCAPE '\\'",
                rusqlite::params![ext, pattern],
                |r| r.get(0),
            )?
        };
        Ok(count)
    }

    pub fn rename_file(&self, path: String, new_name: String) -> Result<FileEntry, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        fileops::rename_file(&conn, &path, &new_name)
    }

    pub fn delete_file(&self, path: String) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        fileops::delete_file(&conn, &path)
    }

    pub fn forget_file(&self, path: String) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        fileops::forget_file(&conn, &path)
    }

    pub fn search_files(&self, query: String, limit: i64) -> Result<Vec<FileEntry>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let q = query.trim();
        if q.is_empty() {
            return Ok(Vec::new());
        }
        let pattern = format!("%{}%", escape_like(q));
        let limit = limit.clamp(1, 500);
        let mut stmt = conn.prepare(
            "SELECT id, path, name, ext, size_bytes, modified_at FROM files
             WHERE name LIKE ?1 ESCAPE '\\'
             ORDER BY name COLLATE NOCASE ASC, id ASC LIMIT ?2",
        )?;
        let rows = stmt.query_map(rusqlite::params![pattern, limit], |r| {
            Ok(FileEntry {
                id: r.get(0)?,
                path: r.get(1)?,
                name: r.get(2)?,
                ext: r.get(3)?,
                size_bytes: r.get(4)?,
                modified_at: r.get(5)?,
            })
        })?;
        let mut out = Vec::new();
        for row in rows {
            out.push(row?);
        }
        Ok(out)
    }

    // categories

    pub fn add_category(
        &self,
        name: String,
        ext: String,
        icon: String,
        color: i64,
    ) -> Result<Category, CoreError> {
        let name = name.trim();
        if name.is_empty() {
            return Err(CoreError::invalid("Name is required"));
        }
        if name.chars().count() > 20 {
            return Err(CoreError::invalid("Name is too long (max 20 characters)"));
        }
        let ext = ext::validate_new_ext(&ext)?;
        let icon = if icon.trim().is_empty() {
            "file".to_string()
        } else {
            icon.trim().to_string()
        };
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        if db::category_exists(&conn, &ext)? {
            return Err(CoreError::conflict(format!(
                "A format for .{ext} already exists"
            )));
        }
        let id = db::insert_custom_category(&conn, name, &ext, &icon, color)?;
        let mut stmt = conn.prepare(&format!(
            "SELECT {CATEGORY_COLUMNS} FROM categories WHERE id = ?1"
        ))?;
        let cat = stmt.query_row([id], Category::from_row)?;
        Ok(cat)
    }

    pub fn update_category(
        &self,
        id: i64,
        name: String,
        icon: String,
        color: i64,
    ) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let existing: Option<Category> = {
            let mut stmt = conn.prepare(&format!(
                "SELECT {CATEGORY_COLUMNS} FROM categories WHERE id = ?1"
            ))?;
            let mut rows = stmt.query([id])?;
            match rows.next()? {
                Some(row) => Some(Category::from_row(row)?),
                None => None,
            }
        };
        let Some(existing) = existing else {
            return Err(CoreError::not_found("Category not found"));
        };
        let icon = if icon.trim().is_empty() {
            existing.icon.clone()
        } else {
            icon.trim().to_string()
        };
        if existing.is_builtin {
            conn.execute(
                "UPDATE categories SET icon = ?1, color = ?2 WHERE id = ?3",
                rusqlite::params![icon, color, id],
            )?;
        } else {
            let name = name.trim();
            if name.is_empty() {
                return Err(CoreError::invalid("Name is required"));
            }
            if name.chars().count() > 20 {
                return Err(CoreError::invalid("Name is too long (max 20 characters)"));
            }
            conn.execute(
                "UPDATE categories SET name = ?1, icon = ?2, color = ?3 WHERE id = ?4",
                rusqlite::params![name, icon, color, id],
            )?;
        }
        Ok(())
    }

    pub fn delete_category(&self, id: i64) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let builtin: Option<i64> = {
            let mut stmt = conn.prepare("SELECT is_builtin FROM categories WHERE id = ?1")?;
            let mut rows = stmt.query([id])?;
            match rows.next()? {
                Some(row) => Some(row.get(0)?),
                None => None,
            }
        };
        match builtin {
            None => Err(CoreError::not_found("Category not found")),
            Some(1) => Err(CoreError::invalid("Built-in formats cannot be deleted")),
            Some(_) => {
                conn.execute("DELETE FROM categories WHERE id = ?1", [id])?;
                Ok(())
            }
        }
    }

    pub fn set_pinned(&self, id: i64, pinned: bool) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let n = conn.execute(
            "UPDATE categories SET is_pinned = ?1 WHERE id = ?2",
            rusqlite::params![if pinned { 1 } else { 0 }, id],
        )?;
        if n == 0 {
            return Err(CoreError::not_found("Category not found"));
        }
        Ok(())
    }

    pub fn set_hidden(&self, id: i64, hidden: bool) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let n = conn.execute(
            "UPDATE categories SET is_hidden = ?1 WHERE id = ?2",
            rusqlite::params![if hidden { 1 } else { 0 }, id],
        )?;
        if n == 0 {
            return Err(CoreError::not_found("Category not found"));
        }
        Ok(())
    }

    pub fn save_order(&self, ids_in_order: Vec<i64>) -> Result<(), CoreError> {
        let mut conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let tx = conn.transaction()?;
        {
            let mut stmt = tx.prepare("UPDATE categories SET sort_index = ?1 WHERE id = ?2")?;
            for (pos, id) in ids_in_order.iter().enumerate() {
                let pos =
                    i32::try_from(pos).map_err(|_| CoreError::invalid("Too many categories"))?;
                stmt.execute(rusqlite::params![pos, id])?;
            }
        }
        tx.commit()?;
        Ok(())
    }

    pub fn reset_order(&self) -> Result<(), CoreError> {
        let mut conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        let tx = conn.transaction()?;
        tx.execute("UPDATE categories SET is_pinned = 0, is_hidden = 0", [])?;
        for (i, c) in seed::SEED.iter().enumerate() {
            tx.execute(
                "UPDATE categories SET sort_index = ?1 WHERE ext = ?2 AND is_builtin = 1",
                rusqlite::params![i as i32, c.ext],
            )?;
        }
        let custom: Vec<i64> = {
            let mut stmt = tx.prepare(
                "SELECT id FROM categories WHERE is_builtin = 0 ORDER BY sort_index ASC, id ASC",
            )?;
            let rows = stmt.query_map([], |r| r.get(0))?;
            rows.collect::<Result<Vec<i64>, _>>()?
        };
        let base = seed::SEED.len() as i32;
        for (i, id) in custom.iter().enumerate() {
            tx.execute(
                "UPDATE categories SET sort_index = ?1 WHERE id = ?2",
                rusqlite::params![base + i as i32, id],
            )?;
        }
        tx.commit()?;
        Ok(())
    }

    // settings

    pub fn get_setting(&self, key: String) -> Result<Option<String>, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        db::get_setting(&conn, &key)
    }

    pub fn set_setting(&self, key: String, value: String) -> Result<(), CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        db::set_setting(&conn, &key, &value)
    }

    pub fn export_settings(&self) -> Result<String, CoreError> {
        let conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        settings::export_settings(&conn)
    }

    pub fn preview_import(&self, json: String) -> Result<ImportSummary, CoreError> {
        settings::preview_import(&json)
    }

    pub fn apply_import(&self, json: String, mode: ImportMode) -> Result<(), CoreError> {
        let mut conn = self.conn.lock().map_err(|_| CoreError::db("Lock failed"))?;
        settings::apply_import(&mut conn, &json, mode)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hello_message() {
        assert_eq!(hello("ExtBox".into()), "Hello ExtBox from Rust");
    }

    #[test]
    fn core_queries_and_categories() {
        let dir = tempfile::tempdir().unwrap();
        let db_path = dir.path().join("test.db");
        let core = Core::new(db_path.to_str().unwrap().to_string()).unwrap();
        let visible = core.visible_categories().unwrap();
        assert_eq!(visible.len(), 12);
        assert_eq!(visible[0].category.ext, "pdf");
        assert_eq!(core.extras_count().unwrap(), 0);

        // Add files.
        {
            let conn = core.conn.lock().unwrap();
            for (i, name) in ["b.pdf", "a.pdf", "c.JPG", "noext", "d.log"]
                .iter()
                .enumerate()
            {
                let ext = ext::normalize_ext(name);
                conn.execute(
                    "INSERT INTO files(path, name, ext, size_bytes, modified_at, last_seen)
                     VALUES(?1, ?2, ?3, ?4, ?5, 1)",
                    rusqlite::params![
                        format!("/sdcard/{name}"),
                        name,
                        ext,
                        (i as i64 + 1) * 100,
                        1000 + i as i64
                    ],
                )
                .unwrap();
            }
        }
        let visible = core.visible_categories().unwrap();
        let pdf = visible.iter().find(|c| c.category.ext == "pdf").unwrap();
        assert_eq!(pdf.count, 2);
        let jpg = visible.iter().find(|c| c.category.ext == "jpg").unwrap();
        assert_eq!(jpg.count, 1);
        assert_eq!(core.extras_count().unwrap(), 2);
        let groups = core.extra_groups().unwrap();
        assert_eq!(groups.len(), 2);
        let log = groups.iter().find(|g| g.ext == "log").unwrap();
        assert_eq!(log.count, 1);
        assert_eq!(log.total_bytes, 500);

        let files = core
            .list_files(
                "pdf".into(),
                String::new(),
                SortField::Name,
                SortDir::Asc,
                10,
                0,
            )
            .unwrap();
        assert_eq!(files.len(), 2);
        assert_eq!(files[0].name, "a.pdf");
        assert_eq!(core.count_files("pdf".into(), String::new()).unwrap(), 2);

        let files = core
            .list_files(
                "pdf".into(),
                "b".into(),
                SortField::Date,
                SortDir::Desc,
                10,
                0,
            )
            .unwrap();
        assert_eq!(files.len(), 1);
        assert_eq!(files[0].name, "b.pdf");

        // LIKE wildcards in query are literal.
        assert_eq!(core.count_files("pdf".into(), "%".into()).unwrap(), 0);

        // Global search across formats.
        let found = core.search_files("a.".into(), 10).unwrap();
        assert!(found.iter().any(|f| f.name == "a.pdf"));
        assert_eq!(core.search_files("".into(), 10).unwrap().len(), 0);
        let limited = core.search_files(".".into(), 1).unwrap();
        assert_eq!(limited.len(), 1);
        assert_eq!(core.search_files("%".into(), 10).unwrap().len(), 0);

        // Add category, conflict, alias, invalid.
        let cat = core
            .add_category("Books".into(), ".epub".into(), "book".into(), 123)
            .unwrap();
        assert_eq!(cat.ext, "epub");
        assert_eq!(cat.sort_index, 12);
        assert!(!cat.is_builtin);
        assert!(matches!(
            core.add_category("Books2".into(), "epub".into(), "book".into(), 1)
                .unwrap_err(),
            CoreError::Conflict { .. }
        ));
        assert!(core
            .add_category("Bad".into(), "jpeg".into(), "image".into(), 1)
            .unwrap_err()
            .to_string()
            .contains("Use jpg"));
        assert!(core
            .add_category("".into(), "abc".into(), "file".into(), 1)
            .is_err());

        // Update builtin keeps name.
        let pdf_id = visible[0].category.id;
        core.update_category(pdf_id, "Hacked".into(), "star".into(), 55)
            .unwrap();
        let visible2 = core.visible_categories().unwrap();
        let pdf2 = visible2.iter().find(|c| c.category.id == pdf_id).unwrap();
        assert_eq!(pdf2.category.name, "PDF");
        assert_eq!(pdf2.category.icon, "star");
        assert_eq!(pdf2.category.color, 55);

        // Builtin delete rejected.
        assert!(core.delete_category(pdf_id).is_err());

        // Pin and hide.
        core.set_pinned(cat.id, true).unwrap();
        let visible3 = core.visible_categories().unwrap();
        assert_eq!(visible3[0].category.id, cat.id);
        core.set_hidden(cat.id, true).unwrap();
        assert_eq!(core.visible_categories().unwrap().len(), 12);
        assert_eq!(core.hidden_categories().unwrap().len(), 1);
        core.set_hidden(cat.id, false).unwrap();
        core.set_pinned(cat.id, false).unwrap();

        // Order.
        let ids: Vec<i64> = core
            .visible_categories()
            .unwrap()
            .iter()
            .map(|c| c.category.id)
            .collect();
        let mut reversed = ids.clone();
        reversed.reverse();
        core.save_order(reversed.clone()).unwrap();
        let after: Vec<i64> = core
            .visible_categories()
            .unwrap()
            .iter()
            .map(|c| c.category.id)
            .collect();
        assert_eq!(after, reversed);
        core.reset_order().unwrap();
        let reset: Vec<i64> = core
            .visible_categories()
            .unwrap()
            .iter()
            .map(|c| c.category.id)
            .collect();
        assert_eq!(reset, ids);

        // Custom delete returns files to extras.
        core.set_hidden(cat.id, false).unwrap();
        core.delete_category(cat.id).unwrap();
        assert_eq!(core.visible_categories().unwrap().len(), 12);

        // Settings export/import.
        let json = core.export_settings().unwrap();
        let summary = core.preview_import(json.clone()).unwrap();
        assert_eq!(summary.custom, 0);
        core.apply_import(json, ImportMode::Replace).unwrap();
    }
}
