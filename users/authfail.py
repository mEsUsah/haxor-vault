import ipaddress
import logging
import os
import pwd
import threading
import time

LOG_DIR = "/var/log/auth-fail"

# Named after the user the app runs as, such as djangoapp.log
LOG_FILE = f"{LOG_DIR}/{pwd.getpwuid(os.geteuid()).pw_name}.log"

_lock = threading.Lock()


def _get_logger(app: str) -> logging.Logger:
    logger = logging.getLogger(f"authfail.{app}")
    with _lock:
        if not logger.handlers:
            handler = logging.FileHandler(LOG_FILE)
            formatter = logging.Formatter(
                "%(asctime)s AUTH_FAIL %(message)s",
                datefmt="%Y-%m-%d %H:%M:%S",
            )
            formatter.converter = time.gmtime  # Always log in UTC
            handler.setFormatter(formatter)
            logger.addHandler(handler)
            logger.setLevel(logging.INFO)
            logger.propagate = False
    return logger


def log_auth_failure(ip: str | None, app: str) -> None:
    """Write one line per failed login, in the format fail2ban expects."""
    try:
        ip = str(ipaddress.ip_address(ip))
    except (TypeError, ValueError):
        # Never write anything we can't prove is an IP address
        return

    try:
        _get_logger(app).info("ip=%s app=%s", ip, app)
    except OSError as e:
        # A broken log file should never break the login page
        logging.getLogger(__name__).warning("authfail: %s", e)
