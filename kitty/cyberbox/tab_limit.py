"""Limit interactive tab creation in the CyberBox work profile."""
from functools import wraps

LIMIT = 10


def on_load(boss, data):
    from kitty.tabs import TabManager

    # Both new_tab and a double click on the tab bar use this Kitty method.
    original = TabManager.new_tab
    if getattr(original, "cyberbox_limit", False):
        return

    @wraps(original)
    def limited(manager, *args, **kwargs):
        if len(manager.tabs) < LIMIT:
            return original(manager, *args, **kwargs)
        # Launch and move requests require a real empty tab. Abort before
        # the caller can put a window in an existing tab by mistake.
        if kwargs.get("empty_tab") or (len(args) >= 4 and args[3]):
            raise ValueError("CyberBox: maksimum 10 tab per jendela")
        return None

    limited.cyberbox_limit = True
    TabManager.new_tab = limited
