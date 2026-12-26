use rusqlite::Connection;

use crate::error::CoreError;

pub struct SeedCategory {
    pub ext: &'static str,
    pub name: &'static str,
    pub icon: &'static str,
    pub color: i64,
}

pub const SEED: &[SeedCategory] = &[
    SeedCategory {
        ext: "pdf",
        name: "PDF",
        icon: "pdf",
        color: 0xFFB0892B,
    },
    SeedCategory {
        ext: "png",
        name: "PNG",
        icon: "image",
        color: 0xFFC0703C,
    },
    SeedCategory {
        ext: "jpg",
        name: "JPG",
        icon: "image",
        color: 0xFFC0703C,
    },
    SeedCategory {
        ext: "csv",
        name: "CSV",
        icon: "table",
        color: 0xFF2F8F85,
    },
    SeedCategory {
        ext: "docx",
        name: "Documents",
        icon: "doc",
        color: 0xFF8A6FC7,
    },
    SeedCategory {
        ext: "xlsx",
        name: "Spreadsheets",
        icon: "sheet",
        color: 0xFF8A6FC7,
    },
    SeedCategory {
        ext: "pptx",
        name: "Slides",
        icon: "slides",
        color: 0xFF8A6FC7,
    },
    SeedCategory {
        ext: "txt",
        name: "Text",
        icon: "text",
        color: 0xFF2F8F85,
    },
    SeedCategory {
        ext: "mp4",
        name: "Videos",
        icon: "video",
        color: 0xFF5C7FD6,
    },
    SeedCategory {
        ext: "mp3",
        name: "Audio",
        icon: "audio",
        color: 0xFF5C7FD6,
    },
    SeedCategory {
        ext: "zip",
        name: "Archives",
        icon: "zip",
        color: 0xFF7B78D1,
    },
    SeedCategory {
        ext: "apk",
        name: "APKs",
        icon: "apk",
        color: 0xFF7B78D1,
    },
];

pub fn seed(conn: &Connection) -> Result<(), CoreError> {
    let count: i64 = conn.query_row("SELECT COUNT(*) FROM categories", [], |r| r.get(0))?;
    if count > 0 {
        return Ok(());
    }
    let tx = conn.unchecked_transaction()?;
    {
        let mut stmt = tx.prepare(
            "INSERT INTO categories(name, ext, icon, color, is_builtin, is_hidden, is_pinned, sort_index)
             VALUES(?1, ?2, ?3, ?4, 1, 0, 0, ?5)",
        )?;
        for (i, c) in SEED.iter().enumerate() {
            stmt.execute(rusqlite::params![c.name, c.ext, c.icon, c.color, i as i32])?;
        }
    }
    tx.commit()?;
    Ok(())
}

pub fn seed_entry(ext: &str) -> Option<&'static SeedCategory> {
    SEED.iter().find(|c| c.ext == ext)
}
