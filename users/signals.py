from django.contrib.auth.signals import user_login_failed
from django.dispatch import receiver

from .authfail import log_auth_failure

# With uwsgi_pass, Nginx sets REMOTE_ADDR to the client's IP address.
# Behind proxy_pass, REMOTE_ADDR is Nginx itself: 127.0.0.1, or 0.0.0.0
# when uWSGI serves HTTP on a Unix socket. Then use X-Real-IP instead.
TRUSTED_PROXIES = {"127.0.0.1", "::1", "0.0.0.0", ""}


def client_ip(request):
    remote = request.META.get("REMOTE_ADDR", "")
    if remote in TRUSTED_PROXIES:
        return request.META.get("HTTP_X_REAL_IP")
    return remote


@receiver(user_login_failed)
def on_login_failed(sender, credentials, request=None, **kwargs):
    # request is None when authenticate() is called outside a web request
    if request is None:
        return
    log_auth_failure(client_ip(request), "django")
