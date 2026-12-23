"""Read the items of the restaurant's menu."""

from database import get_cursor
from menu_item import MenuItem


class MenuManager:
    @classmethod
    def get_by_name(cls, name):
        """Return the item with this name, or None if there is no such item."""
        with get_cursor() as cursor:
            cursor.execute("SELECT item_name, item_price FROM Menu_Items "
                           "WHERE item_name = %s ORDER BY item_id LIMIT 1", (name,))
            row = cursor.fetchone()
        return MenuItem(*row) if row else None

    @classmethod
    def all_items(cls):
        """Return the list of all the items."""
        with get_cursor() as cursor:
            cursor.execute("SELECT item_name, item_price FROM Menu_Items ORDER BY item_id")
            return [MenuItem(*row) for row in cursor.fetchall()]

    all = all_items         # the instructions use both names
