"""An item of the restaurant's menu, which can be saved, deleted and updated."""

from database import get_cursor


class MenuItem:
    def __init__(self, name, price=None):
        self.name = name
        self.price = price          # None: price unknown, the item is found by its name only

    def __repr__(self):
        return f"{self.name}: {self.price}"

    def _condition(self):
        """SQL condition that finds this item. The %s are filled in safely by psycopg2."""
        if self.price is None:
            return "item_name = %s", (self.name,)
        return "item_name = %s AND item_price = %s", (self.name, self.price)

    def save(self):
        """Add the item to the table."""
        with get_cursor() as cursor:
            cursor.execute("INSERT INTO Menu_Items (item_name, item_price) VALUES (%s, %s)",
                           (self.name, self.price or 0))
            return cursor.rowcount > 0

    def delete(self):
        """Delete the item. Return False if it does not exist."""
        condition, values = self._condition()
        with get_cursor() as cursor:
            cursor.execute(f"DELETE FROM Menu_Items WHERE {condition}", values)
            return cursor.rowcount > 0

    def update(self, new_name, new_price):
        """Change the name and the price. Return False if the item does not exist."""
        condition, values = self._condition()
        with get_cursor() as cursor:
            cursor.execute(f"UPDATE Menu_Items SET item_name = %s, item_price = %s WHERE {condition}",
                           (new_name, new_price) + values)
            updated = cursor.rowcount > 0
        if updated:
            self.name, self.price = new_name, new_price
        return updated
