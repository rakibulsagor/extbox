use crate::error::CoreError;

pub fn map_alias(ext: &str) -> &str {
    match ext {
        "jpeg" | "jpe" => "jpg",
        "tif" => "tiff",
        other => other,
    }
}

pub fn alias_target(ext: &str) -> Option<&'static str> {
    match ext {
        "jpeg" | "jpe" => Some("jpg"),
        "tif" => Some("tiff"),
        _ => None,
    }
}

/// Extension after the last dot, lowercase, aliases applied.
pub fn normalize_ext(file_name: &str) -> String {
    let name = file_name.rsplit(['/', '\\']).next().unwrap_or(file_name);
    let Some(idx) = name.rfind('.') else {
        return String::new();
    };
    if idx == 0 {
        return String::new();
    }
    let raw: String = name[idx + 1..]
        .chars()
        .filter(|c| c.is_ascii())
        .map(|c| c.to_ascii_lowercase())
        .collect();
    map_alias(&raw).to_string()
}

/// Normalize an extension typed by the user. Strips one leading dot.
pub fn clean_user_ext(raw: &str) -> String {
    let t = raw.trim().to_ascii_lowercase();
    let t = t.strip_prefix('.').unwrap_or(&t);
    t.to_string()
}

/// Validate a user supplied extension for a new or edited format.
pub fn validate_new_ext(raw: &str) -> Result<String, CoreError> {
    let ext = clean_user_ext(raw);
    if ext.is_empty() {
        return Err(CoreError::invalid("Extension is required"));
    }
    if ext.chars().count() > 10 {
        return Err(CoreError::invalid("Extension is too long (max 10)"));
    }
    if !ext
        .chars()
        .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit())
    {
        return Err(CoreError::invalid(
            "Extension can only use letters a-z and digits 0-9",
        ));
    }
    if let Some(target) = alias_target(&ext) {
        return Err(CoreError::invalid(format!("Use {target}")));
    }
    Ok(ext)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalize_cases() {
        assert_eq!(normalize_ext("a.PDF"), "pdf");
        assert_eq!(normalize_ext("a.tar.gz"), "gz");
        assert_eq!(normalize_ext(".gitignore"), "");
        assert_eq!(normalize_ext("noext"), "");
        assert_eq!(normalize_ext("x.jpeg"), "jpg");
        assert_eq!(normalize_ext("dir/a.JPEG"), "jpg");
        assert_eq!(normalize_ext("a.tif"), "tiff");
        assert_eq!(normalize_ext("a."), "");
    }

    #[test]
    fn user_ext_validation() {
        assert_eq!(validate_new_ext(" .EPUB ").unwrap(), "epub");
        assert!(validate_new_ext("").is_err());
        assert!(validate_new_ext("jpeg")
            .unwrap_err()
            .to_string()
            .contains("Use jpg"));
        assert!(validate_new_ext("a.b").is_err());
        assert!(validate_new_ext("toolongext12").is_err());
        assert!(validate_new_ext("-x").is_err());
    }
}
