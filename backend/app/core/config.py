"""All settings come from environment variables or the .env file (never hard-coded, never committed)."""
from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_env: str = "dev"
    cors_origins: str = "http://localhost:5173"

    # SQL Server
    db_server: str = "localhost"
    db_name: str = "smart_water"
    db_user: str = ""            # the app's login (swi_app). Empty = your Windows login
    db_password: str = ""

    # The login Alembic uses to change tables (swi_migrate). Empty = use the app login above.
    migrate_db_user: str = ""
    migrate_db_password: str = ""
    db_driver: str = "ODBC Driver 18 for SQL Server"
    db_trust_server_certificate: str = "yes"

    # Login tokens
    jwt_secret: str = "dev-only-secret-change-me-before-any-real-use-0000"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 15
    refresh_token_days: int = 7

    # Login lock-out
    max_failed_logins: int = 5
    lock_minutes: int = 15

    # Devices
    device_keys_file: str = "keys/device_keys.json"
    device_clock_skew_seconds: int = 300

    def cors_origin_list(self) -> list[str]:
        """"http://a,http://b" -> ["http://a", "http://b"]"""
        origins = []
        for origin in self.cors_origins.split(","):
            origin = origin.strip()
            if origin:
                origins.append(origin)
        return origins

    def odbc_connection_string(self, for_migrations: bool = False) -> str:
        """Build the ODBC connection string. Alembic asks for the migration login instead of the app login."""
        user = self.db_user
        password = self.db_password
        if for_migrations and self.migrate_db_user:
            user = self.migrate_db_user
            password = self.migrate_db_password

        parts = [
            f"DRIVER={{{self.db_driver}}}",
            f"SERVER={self.db_server}",
            f"DATABASE={self.db_name}",
            "Encrypt=yes",
            f"TrustServerCertificate={self.db_trust_server_certificate}",
        ]
        if user:
            parts.append(f"UID={user}")
            parts.append(f"PWD={password}")
        else:
            parts.append("Trusted_Connection=yes")
        return ";".join(parts) + ";"


@lru_cache
def get_settings() -> Settings:
    return Settings()
