import os
from dotenv import load_dotenv

load_dotenv(override=True)

def export_vars(request):
    """Export global variables to the frontend."""
    return {
        'captcha_site_key': os.getenv("CAPTCHA_SITE_KEY"),
    }
