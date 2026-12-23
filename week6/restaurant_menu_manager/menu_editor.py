"""Menu of the program, for the restaurant manager. Run: python menu_editor.py"""

import psycopg2

from menu_item import MenuItem
from menu_manager import MenuManager


def ask_name(message):
    while True:
        name = input(message).strip()
        if 1 <= len(name) <= 30:
            return name
        print("The name must have between 1 and 30 characters.")


def ask_price(message):
    while True:
        try:
            price = int(input(message))
        except ValueError:
            print("Please enter a whole number.")
            continue
        if 0 <= price <= 32767:         # limit of the SMALLINT type
            return price
        print("The price must be between 0 and 32767.")


def view_item():
    item = MenuManager.get_by_name(ask_name("Name of the item: "))
    print(item if item else "This item is not on the menu.")


def add_item_to_menu():
    item = MenuItem(ask_name("Name of the item: "), ask_price("Price: "))
    if item.save():
        print("item was added successfully")


def remove_item_from_menu():
    item = MenuItem(ask_name("Name of the item to delete: "))
    if item.delete():
        print(f"{item.name} was deleted successfully")
    else:
        print("Error: this item was not found")


def update_item_from_menu():
    item = MenuItem(ask_name("Current name: "), ask_price("Current price: "))
    if item.update(ask_name("New name: "), ask_price("New price: ")):
        print("item was updated successfully")
    else:
        print("Error: no item has this name and this price")


def show_restaurant_menu():
    items = MenuManager.all_items()
    print("\n--- Restaurant Menu ---")
    for item in items:
        print(f"{item.name:<30} {item.price:>6}")
    if not items:
        print("The menu is empty")


ACTIONS = {
    "V": ("View an Item", view_item),
    "A": ("Add an Item", add_item_to_menu),
    "D": ("Delete an Item", remove_item_from_menu),
    "U": ("Update an Item", update_item_from_menu),
    "S": ("Show the Menu", show_restaurant_menu),
}


def show_user_menu():
    while True:
        print("\n=== Menu Manager ===")
        for letter, (label, _) in ACTIONS.items():
            print(f"({letter}) {label}")
        print("(X) Exit")

        choice = input("Your choice: ").strip().upper()
        if choice == "X":
            show_restaurant_menu()
            break
        if choice in ACTIONS:
            ACTIONS[choice][1]()
        else:
            print("Unknown choice.")


if __name__ == "__main__":
    try:
        show_user_menu()
    except psycopg2.OperationalError as error:
        print("Error: the database is not available.", error)
