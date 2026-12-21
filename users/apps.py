from django.apps import AppConfig


class UsersConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'users'

    def ready(self):
        # Writes failed logins to /var/log/auth-fail/<user>.log for fail2ban
        from . import signals  # noqa: F401
