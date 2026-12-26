#[derive(Debug, Clone, uniffi::Error, thiserror::Error)]
pub enum CoreError {
    #[error("Database error: {msg}")]
    Db { msg: String },
    #[error("File error: {msg}")]
    Io { msg: String },
    #[error("{msg}")]
    Invalid { msg: String },
    #[error("Not found: {msg}")]
    NotFound { msg: String },
    #[error("{msg}")]
    Conflict { msg: String },
}

impl CoreError {
    pub fn invalid(message: impl Into<String>) -> Self {
        CoreError::Invalid {
            msg: message.into(),
        }
    }

    pub fn not_found(message: impl Into<String>) -> Self {
        CoreError::NotFound {
            msg: message.into(),
        }
    }

    pub fn conflict(message: impl Into<String>) -> Self {
        CoreError::Conflict {
            msg: message.into(),
        }
    }

    pub fn db(message: impl Into<String>) -> Self {
        CoreError::Db {
            msg: message.into(),
        }
    }

    pub fn io(message: impl Into<String>) -> Self {
        CoreError::Io {
            msg: message.into(),
        }
    }
}

impl From<rusqlite::Error> for CoreError {
    fn from(e: rusqlite::Error) -> Self {
        CoreError::db(e.to_string())
    }
}

impl From<std::io::Error> for CoreError {
    fn from(e: std::io::Error) -> Self {
        CoreError::io(e.to_string())
    }
}
