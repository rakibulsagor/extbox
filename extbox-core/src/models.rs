#[derive(Debug, Clone, uniffi::Record)]
pub struct Category {
    pub id: i64,
    pub name: String,
    pub ext: String,
    pub icon: String,
    pub color: i64,
    pub is_builtin: bool,
    pub is_hidden: bool,
    pub is_pinned: bool,
    pub sort_index: i32,
}

#[derive(Debug, Clone, uniffi::Record)]
pub struct CategoryWithCount {
    pub category: Category,
    pub count: i64,
}

#[derive(Debug, Clone, uniffi::Record)]
pub struct FileEntry {
    pub id: i64,
    pub path: String,
    pub name: String,
    pub ext: String,
    pub size_bytes: i64,
    pub modified_at: i64,
}

#[derive(Debug, Clone, uniffi::Record)]
pub struct ExtraGroup {
    pub ext: String,
    pub count: i64,
    pub total_bytes: i64,
}

#[derive(Debug, Clone, uniffi::Enum)]
pub enum SortField {
    Name,
    Date,
    Size,
}

#[derive(Debug, Clone, uniffi::Enum)]
pub enum SortDir {
    Asc,
    Desc,
}

#[derive(Debug, Clone, uniffi::Record)]
pub struct ImportSummary {
    pub custom: i32,
    pub pinned: i32,
    pub hidden: i32,
    pub edits: i32,
}

#[derive(Debug, Clone, uniffi::Enum)]
pub enum ImportMode {
    Merge,
    Replace,
}

impl Category {
    pub fn from_row(row: &rusqlite::Row<'_>) -> rusqlite::Result<Self> {
        Ok(Category {
            id: row.get(0)?,
            name: row.get(1)?,
            ext: row.get(2)?,
            icon: row.get(3)?,
            color: row.get(4)?,
            is_builtin: row.get::<_, i64>(5)? != 0,
            is_hidden: row.get::<_, i64>(6)? != 0,
            is_pinned: row.get::<_, i64>(7)? != 0,
            sort_index: row.get(8)?,
        })
    }
}

pub const CATEGORY_COLUMNS: &str =
    "id, name, ext, icon, color, is_builtin, is_hidden, is_pinned, sort_index";
